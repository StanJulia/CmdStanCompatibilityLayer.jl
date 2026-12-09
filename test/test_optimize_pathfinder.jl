using DataFrames, Statistics

const BERNOULLI = "
data { int<lower=1> N; array[N] int<lower=0,upper=1> y; }
parameters { real<lower=0,upper=1> theta; }
model { theta ~ beta(1,1); y ~ bernoulli(theta); }
"
const BERNOULLI_DATA = Dict("N" => 10, "y" => [0, 1, 0, 1, 0, 0, 0, 0, 0, 1])

@testset "Optimize trio" begin
    om = OptimizeModel("bern_o", BERNOULLI)
    @test om.num_chains == 4 && om.algorithm == :lbfgs && om.iter == 2000
    rc = stan_optimize(om; data = BERNOULLI_DATA)
    @test success(rc) && length(rc) == 4
    optim, cnames = read_optimize(om)
    @test optim isa Dict{Any,Any} && cnames isa Vector{String}
    @test cnames[1] == "lp__" && "theta" in cnames
    @test optim[:stan_version] isa String
    @test optim["theta"] isa Vector{Float64} && length(optim["theta"]) == 4
    @test all(isapprox.(optim["theta"], 0.3; atol = 1e-3))
    @test length(om.sample_file) == 4 && all(isfile, om.sample_file)

    # Settings stay on the model; seeds differ per optimization.
    rc = stan_optimize(om; data = BERNOULLI_DATA, algorithm = :bfgs, seed = 7, num_chains = 2)
    @test om.algorithm == :bfgs && om.seed == 7 && length(rc) == 2
    @test length(read_optimize(om)[1]["theta"]) == 2
    @test CmdstanJCompatibilityLayer.optimize_method(om).algorithm === :bfgs

    # A failed run throws, as v10's run did.
    @test_throws Exception stan_optimize(OptimizeModel("bern_o2", BERNOULLI); data = Dict("N" => 2))
    @test_throws ArgumentError read_optimize(OptimizeModel("bern_o3", BERNOULLI))
end

@testset "Pathfinder trio" begin
    pm = PathfinderModel("bern_p", BERNOULLI)
    @test pm.num_chains == 1 && length(pm.seed) == 1 && pm.num_draws == 2000
    rc = stan_pathfinder(pm; data = BERNOULLI_DATA, seed = [123])
    @test length(rc) == 1 && all(success.(rc)) && pm.seed == [123]
    a3d, cnames = read_pathfinder(pm)
    @test cnames == ["lp_approx__", "lp__", "path__", "theta"]
    @test a3d isa Array{Float64,3} && size(a3d) == (pm.num_draws, 4, 1)
    theta = a3d[:, 4, 1]
    @test all(0 .< theta .< 1) && abs(mean(theta) - 4 / 12) < 0.03

    profile = create_pathfinder_profile_df(pm)
    @test profile isa Vector{DataFrame} && length(profile) == 1
    df = profile[1]
    @test size(df) == (pm.num_paths, 13)
    @test names(df) == ["initial_density", "best_iter", "elbo", "evaluations", "iter",
        "log_prob", "dx", "grad", "alpha", "alpha0", "evals", "ELBO", "Best_ELBO"]
    @test eltype(df.best_iter) == Int && all(df.best_iter .>= 1)
    @test all(isfinite, df.elbo) && all(df.evaluations .> 0)

    # Two runs, as in StanExampleNotebooks' Pathfinder notebook.
    rc = stan_pathfinder(pm; data = BERNOULLI_DATA, num_chains = 2,
        num_psis_draws = 3000, num_draws = 3000)
    @test length(rc) == 2 && length(pm.seed) == 2 && pm.seed[1] != pm.seed[2]
    dfa = convert_a3d(read_pathfinder(pm)..., Val(:dataframes))
    @test dfa isa Vector{DataFrame} && length(dfa) == 2 && nrow(dfa[1]) == 3000
    df = convert_a3d(read_pathfinder(pm)..., Val(:dataframe))
    @test nrow(df) == 6000 && "theta" in names(df)
    @test length(create_pathfinder_profile_df(pm)) == 2
    @test_throws ArgumentError convert_a3d(read_pathfinder(pm)..., Val(:particles))
end
