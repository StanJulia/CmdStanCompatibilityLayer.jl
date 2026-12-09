using Distributions, DataFrames

const M2_1 = "
data { int W; int L; }
parameters { real<lower=0, upper=1> p; }
model { p ~ uniform(0, 1); W ~ binomial(W + L, p); }
"
const M4_1 = "
data { int N; vector[N] h; }
parameters { real mu; real<lower=0> sigma; vector[2] b; }
model { mu ~ normal(178, 20); sigma ~ uniform(0, 50); b ~ normal(0, 1); h ~ normal(mu, sigma); }
generated quantities { real twice = 2 * mu; }
"

@testset "stan_quap" begin
    # One parameter: Normal, as in SR2StanPluto chapter 2
    qm, sm, om = stan_quap("m2_1s", M2_1; data = (W = 6, L = 3), init = (p = 0.5,))
    @test qm isa CmdstanJCompatibilityLayer.V10QuapResult && sm isa SampleModel
    @test keys(qm.coef) == (:p,) && qm.params == [:p]
    @test qm.coef.p ≈ 6 / 9 atol = 1e-3
    @test qm.converged
    @test qm.distr isa Normal && mean(qm.distr) == qm.coef.p
    @test size(qm.vcov) == (1, 1) && std(qm.distr) ≈ sqrt(qm.vcov[1]) && 0.1 < std(qm.distr) < 0.2
    @test pdf.(qm.distr, 0.1:0.1:1) isa Vector{Float64}
    @test om.optim isa Dict{Any,Any} && om.optim[:p] isa Vector{Float64}
    @test length(om.optim[:p]) == 4 && om.cnames[1] == "lp__" && !haskey(om.optim, :lp__)
    @test nrow(read_samples(sm, :dataframe)) == 4000
    d = sample(qm)
    @test d isa DataFrame && names(d) == ["p"] && nrow(d) == 4000
    @test abs(mean(d.p) - qm.coef.p) < 0.01

    # Several parameters, vector parameter, generated quantity left out: MvNormal
    h = [151.8, 139.7, 136.5, 156.8, 145.4, 163.8, 149.2, 168.9, 148.0, 165.0]
    q4, m4, o4 = stan_quap("m4_1s", M4_1; data = (N = length(h), h),
        init = (mu = 150.0, sigma = 10.0, b = [0.0, 0.0]), seed = 3)
    @test qm isa CmdstanJCompatibilityLayer.V10QuapResult
    @test q4.params == [:mu, :sigma, Symbol("b.1"), Symbol("b.2")]
    @test keys(q4.coef) == Tuple(q4.params)
    @test q4.distr isa MvNormal && length(q4.distr) == 4 && mean(q4.distr) == collect(values(q4.coef))
    @test size(q4.vcov) == (4, 4) && q4.vcov ≈ q4.vcov'
    @test q4.converged          # b's optimum is exactly 0: v10 said false
    @test haskey(o4.optim, :twice) && haskey(o4.optim, Symbol("b.1"))
    @test mean(o4.optim[:mu]) ≈ q4.coef.mu rtol = 1e-3
    d4 = sample(q4)
    @test names(d4) == ["mu", "sigma", "b.1", "b.2"] && nrow(d4) == 4000
    d4b = sample(q4, 100)
    @test names(d4b) == ["mu", "sigma", "b.1", "b.2"] && nrow(d4b) == 100
    @test abs(std(sample(q4, 20_000).sigma) - sqrt(q4.vcov[2, 2])) < 0.1 * sqrt(q4.vcov[2, 2])
    @test nrow(read_samples(m4, :nesteddataframe)) == 4000

    # Failures return v10's nothings, with a warning saying why
    r = @test_logs (:warn, r"optimization not started") match_mode = :any stan_quap("bad", M2_1; data = (W = 6,))
    @test r === (nothing, nothing, nothing)
end
