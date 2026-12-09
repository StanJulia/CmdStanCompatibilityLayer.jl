const BERNOULLI = "
data {
  int<lower=1> N;
  array[N] int<lower=0,upper=1> y;
}
parameters {
  real<lower=0,upper=1> theta;
}
model {
  theta ~ beta(1,1);
  y ~ bernoulli(theta);
}
"
const BERNOULLI_DATA = Dict("N" => 10, "y" => [0, 1, 0, 1, 0, 0, 0, 0, 0, 1])

@testset "SampleModel and stan_sample" begin
    tmpdir = mktempdir()
    sm = SampleModel("bernoulli", BERNOULLI, tmpdir)
    @test sm.name == "bernoulli"
    @test sm.tmpdir == tmpdir
    @test sm.output_base == joinpath(tmpdir, "bernoulli")
    @test sm.num_chains == 4
    @test sm.num_samples == 1000
    @test sm.fit === nothing

    rc = stan_sample(sm; data = BERNOULLI_DATA, num_samples = 200, seed = 1)
    @test success(rc)
    @test rc isa StanResult
    @test sm.fit === rc
    @test length(stan_variable(rc, :theta)) == 4 * 200
    @test length(sm.sample_file) == 4
    @test all(isfile, sm.sample_file)
    @test !isempty(sm.cmds)

    # Settings stay on the model for the next call.
    @test sm.num_samples == 200
    rc = stan_sample(sm; data = BERNOULLI_DATA, num_chains = 2)
    @test sm.num_julia_chains == 2
    @test size(stan_variable(rc, :theta)) == (2 * 200,)

    # v10 keyword names reach CmdStan.
    rc = stan_sample(sm; data = BERNOULLI_DATA, num_warmups = 100, save_warmup = true,
        thin = 2, delta = 0.9)
    @test success(rc)
    cmd = string(rc.cmds[1])
    @test occursin("num_warmup=100", cmd)
    @test occursin("delta=0.9", cmd)
    @test occursin("thin=2", cmd)

    # Unknown keywords are ignored with a warning, as in v10.
    @test_logs (:warn, r"not in model") match_mode = :any stan_sample(sm;
        data = BERNOULLI_DATA, no_such_keyword = 1)
    @test_logs (:warn, r"use_json") match_mode = :any stan_sample(sm;
        data = BERNOULLI_DATA, use_json = false)

    # Per-chain data: equal data sets run, different ones are refused.
    sm.num_chains = 2
    @test success(stan_sample(sm; data = [BERNOULLI_DATA, BERNOULLI_DATA]))
    other = Dict("N" => 10, "y" => ones(Int, 10))
    @test_throws ArgumentError stan_sample(sm; data = [BERNOULLI_DATA, other])
    # Per-chain inits are passed on.
    @test success(stan_sample(sm; data = BERNOULLI_DATA,
        init = [Dict("theta" => 0.2), Dict("theta" => 0.7)]))

    # A copy pointed at another folder runs there (v10's bernoulli2.jl).
    sm2 = deepcopy(sm)
    sm2.tmpdir = mktempdir()
    rc2 = stan_sample(sm2; data = BERNOULLI_DATA)
    @test success(rc2)
    @test all(startswith(sm2.tmpdir), sm2.sample_file)
    @test sm.fit !== sm2.fit

    @test occursin("SampleModel \"bernoulli\"", sprint(show, MIME("text/plain"), sm))
end
