using DataFrames, Statistics

const BERN_GQ = "
data { int<lower=1> N; array[N] int<lower=0,upper=1> y; }
parameters { real<lower=0,upper=1> theta; }
model { theta ~ beta(1,1); y ~ bernoulli(theta); }
generated quantities { int y_rep = bernoulli_rng(theta); real t2 = 2 * theta; }
"
const BERN_GQ_DATA = Dict("N" => 10, "y" => [0, 1, 0, 1, 0, 0, 0, 0, 0, 1])

@testset "Variational trio" begin
    vm = VariationalModel("bern_v", BERN_GQ)
    @test vm.num_chains == 4 && vm.algorithm == :meanfield && vm.output_samples == 1000
    rc = stan_variational(vm; data = BERN_GQ_DATA, seed = 3)
    @test success(rc) && length(rc) == 4
    a3d, cnames = read_variational(vm)
    @test cnames == ["lp__", "log_p__", "log_g__", "theta", "y_rep", "t2"]
    @test a3d isa Array{Float64,3} && size(a3d) == (1000, 6, 4)
    @test abs(mean(a3d[:, 4, :]) - 4 / 12) < 0.05
    rc = stan_variational(vm; data = BERN_GQ_DATA, algorithm = :fullrank,
        output_samples = 200, num_chains = 2, engaged = false, seed = 5)
    @test size(read_variational(vm)[1]) == (200, 6, 2)
    @test vm.fits[1].method.adapt_engaged === false
end

@testset "Diagnose trio" begin
    dm = DiagnoseModel("bern_d", BERN_GQ)
    @test dm.num_chains == 4 && dm.test == :gradient && dm.epsilon == 1e-6
    rc = stan_diagnose(dm; data = BERN_GQ_DATA)
    @test success(rc) && length(rc) == 4
    d = read_diagnose(dm)
    @test d isa Dict{Any,Any}
    @test Set(keys(d)) == Set([:stan_version, :lp, :var_id, :value, :model, :finite_dif, :error])
    @test length(d[:lp]) == 4 && d[:var_id] == [0, 0, 0, 0]
    @test all(abs.(d[:error]) .< 1e-6)
    @test read_diagnose(dm.fits[1].output_files[1]).gradients isa NamedTuple   # CmdStan.jl's method
    rc = stan_diagnose(dm; data = BERN_GQ_DATA, init = (theta = 0.3,), num_chains = 1)
    @test read_diagnose(dm)[:value] ≈ [log(0.3 / 0.7)] atol = 1e-5
end

@testset "StanSample extras" begin
    sm = SampleModel("bern_s", BERN_GQ)
    stan_sample(sm; data = BERN_GQ_DATA)
    ac = available_chains(sm)
    @test ac[:chain] == [1, 2, 3, 4] && ac[:suffix] == ["1", "2", "3", "4"]
    gq = stan_generate_quantities(sm, 1, "2")
    @test gq isa DataFrame && names(gq) == ["y_rep", "t2"] && nrow(gq) == 1000
    @test eltype(gq.y_rep) == Int && eltype(gq.t2) == Float64
    theta2 = read_samples(sm, :dataframes)[2].theta
    @test gq.t2 ≈ 2 .* theta2 rtol = 1e-5
    @test (@test_logs (:info,) match_mode = :any stan_generate_quantities(sm, 5)) === nothing
    @test (@test_logs (:info,) match_mode = :any stan_generate_quantities(sm, 1, "9")) === nothing

    out = mktemp() do path, io
        redirect_stdout(io) do
            @test diagnose(sm) === nothing
        end
        close(io)
        read(path, String)
    end
    @test occursin("Checking", out) || occursin("diagnos", lowercase(out))

    @test CMDSTAN_HOME == cmdstan_home()
    @test_throws ArgumentError inferencedata(sm)      # InferenceObjects not loaded
end
