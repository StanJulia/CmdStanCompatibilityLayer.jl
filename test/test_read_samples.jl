using DataFrames, Tables, MCMCChains

const SHAPES = "
data { int N; }
parameters { real mu; vector[2] b; }
model { mu ~ normal(0, 1); b ~ normal(0, 1); }
generated quantities {
  int k = N;
  matrix[2, 3] M = [[1, 2, 3], [4, 5, 6]];
  complex z = to_complex(mu, 1);
  array[3] real log_lik = {mu, mu, mu};
}
"

@testset "read_samples, read_summary, describe" begin
    sm = SampleModel("shapes", SHAPES, mktempdir())
    @test_throws ArgumentError read_samples(sm, :dataframe)     # no run yet
    stan_sample(sm; data = Dict("N" => 3), num_samples = 20, num_chains = 2, seed = 1)

    # :array, internals filtered unless asked for
    a = read_samples(sm, :array)
    @test a isa Array{Float64,3} && size(a) == (20, 15, 2)   # mu b(2) k M(6) z(2) log_lik(3)
    @test size(read_samples(sm, :array; include_internals = true)) == (20, 22, 2)
    a2, pars = read_samples(sm, :array; return_parameters = true)
    @test pars[1:4] == ["mu", "b.1", "b.2", "k"]
    @test size(read_samples(sm, :array; start = 11, chains = [2])) == (10, 15, 1)

    # :table is the default; internals dropped even with include_internals
    t = read_samples(sm)
    @test t isa StanTable && Tables.istable(t)
    @test names(t)[1:3] == [:mu, Symbol("b.1"), Symbol("b.2")]
    @test length(Tables.getcolumn(t, :mu)) == 40
    @test !(:lp__ in names(read_samples(sm, :table; include_internals = true)))
    @test :lp__ in names(read_samples(sm, :table; include_internals = true, return_internals = true))
    ts = read_samples(sm, :tables)
    @test ts isa Vector{<:StanTable} && length(ts) == 2
    @test DataFrame(t).mu == Tables.getcolumn(t, :mu)

    # :dataframe: CSV names, chains appended, complex merged, k stays Float64
    df = read_samples(sm, :dataframe)
    @test df isa DataFrame && nrow(df) == 40
    @test names(df)[1:4] == ["mu", "b.1", "b.2", "k"]
    @test eltype(df.k) == Float64 && all(==(3.0), df.k)
    @test "z" in names(df) && eltype(df.z) == ComplexF64 && !("z.imag" in names(df))
    @test df.z ≈ complex.(df.mu, 1.0) rtol = 1e-5
    @test read_samples(sm; output_format = :dataframe) == df            # keyword form
    dfi = read_samples(sm, :dataframe; include_internals = true)
    @test eltype(dfi.treedepth__) == Int && eltype(dfi.divergent__) == Bool
    dfs = read_samples(sm, :dataframes)
    @test dfs isa Vector{DataFrame} && length(dfs) == 2 && nrow(dfs[1]) == 20
    @test "z.real" in names(dfs[1])          # v10 merged complex only in :dataframe
    # v10's block helper
    @test names(DataFrame(df, :log_lik)) == ["log_lik.1", "log_lik.2", "log_lik.3"]
    @test names(DataFrame(df, :b)) == ["b.1", "b.2"]

    # :nesteddataframe: one column per variable, no chain/draw columns
    nd = read_samples(sm, :nesteddataframe)
    @test names(nd) == ["mu", "b", "k", "M", "z", "log_lik"]
    @test nd.M[1] == [1.0 2 3; 4 5 6] && nd.M[1] isa Matrix{Float64}
    @test nd.b[1] isa Vector{Float64} && length(nd.b[1]) == 2
    @test nd.b[5] == [df[5, "b.1"], df[5, "b.2"]]

    # NamedTuples: dimensions first
    nt = read_samples(sm, :namedtuple)
    @test size(nt.mu) == (40,) && size(nt.b) == (2, 40) && size(nt.M) == (2, 3, 40)
    @test nt.M[:, :, 1] == [1.0 2 3; 4 5 6] && eltype(nt.k) == Float64
    @test nt.b[:, 21] == [df[21, "b.1"], df[21, "b.2"]]   # chain 2 follows chain 1
    @test nt.z isa Vector{ComplexF64} && nt.z == df.z
    nts = read_samples(sm, :namedtuples)
    @test size(nts.mu) == (20, 2) && size(nts.b) == (2, 20, 2) && size(nts.M) == (2, 3, 20, 2)
    pnt = read_samples(sm, :permuted_namedtuples)
    @test size(pnt.mu) == (20, 2) && size(pnt.b) == (20, 2, 2) && size(pnt.M) == (20, 2, 2, 3)
    @test pnt.M[1, 1, :, :] == [1.0 2 3; 4 5 6]
    nti = read_samples(sm, :namedtuples; include_internals = true)
    @test nti.treedepth__ isa Matrix{Int} && nti.divergent__ isa Matrix{Bool}
    @test_throws ArgumentError read_samples(sm, :namedtuple; include_internals = true, chains = [9])

    # :mcmcchains
    ch = read_samples(sm, :mcmcchains; include_internals = true)
    @test ch isa Chains && size(ch) == (20, 22, 2)
    @test :lp__ in names(ch, :internals) && :mu in names(ch, :parameters)

    # Saved warmup draws are included, as in v10; start drops them
    stan_sample(sm; data = Dict("N" => 3), num_samples = 20, num_warmups = 30,
        save_warmup = true, num_chains = 2, seed = 1)
    @test size(read_samples(sm, :array), 1) == 50
    @test size(read_samples(sm, :array; start = 31), 1) == 20
    sm.save_warmup = false
    stan_sample(sm; data = Dict("N" => 3), num_samples = 20, num_warmups = 1000, num_chains = 2, seed = 1)

    # Unsupported and unknown formats name the CmdStan.jl way
    for f in (:particles, :keyedarray, :dimarray, :dimarrays)
        err = try read_samples(sm, f) catch e; e end
        @test err isa ArgumentError && occursin("CmdStan.jl", err.msg)
    end
    @test_throws ArgumentError read_samples(sm, :nonsense)

    # read_summary: v10 column names, mapped by name
    ss = read_summary(sm)
    @test ss isa DataFrame
    @test names(ss)[1:8] == ["parameters", "mean", "mcse", "std", "mad", "5%", "50%", "95%"]
    @test "ess_bulk" in names(ss) && "r_hat" in names(ss)
    @test names(ss)[end] == "ess" && isequal(ss.ess, ss.ess_bulk)   # NaN for constants
    @test eltype(ss.parameters) == Symbol && ss.parameters[1] == :lp__
    @test ss[findfirst(==(Symbol("M[2,1]")), ss.parameters), "mean"] == 4.0
    @test stan_summary(sm) === nothing

    # describe: sampler rows dropped, String parameters, df["param", "stat"]
    d = describe(sm)
    @test eltype(d.parameters) == String && d.parameters[1] == "mu"
    @test nrow(describe(sm; showall = true)) == nrow(d) + 7
    @test d["k", "mean"] == 3.0 && d[:k, :mean] == 3.0
    @test d["M[1,3]", "mean"] == 3.0
    @test (@test_logs (:warn, r"not in") d["nope", "mean"]) === nothing
    @test (@test_logs (:warn, r"not in") d["mu", "nope"]) === nothing
    dp = describe(sm, ["b[2]", "mu"])
    @test dp.parameters == ["b[2]", "mu"]
    @test dp[2, "mean"] == round(d["mu", "mean"]; digits = 2)
    @test (@test_logs (:warn, r"Vector of Strings") match_mode = :any describe(sm, "mu")) === nothing
    # Ordinary DataFrame indexing is unaffected
    @test d[1, "mean"] == d[1, :mean] && d[!, "mean"] == d.mean
end
