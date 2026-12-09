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
const H = [151.8, 139.7, 136.5, 156.8, 145.4, 163.8, 149.2, 168.9, 148.0, 165.0]
function quap_report(stan_quap, sample, read_samples)
    out = Dict{String,Any}()
    cases = ("m2_1" => (M2_1, (data = (W = 6, L = 3), init = (p = 0.5,))),
             "m4_1" => (M4_1, (data = (N = length(H), h = H), init = (mu = 150.0, sigma = 10.0, b = [0.0, 0.0]))))
    for (name, (src, kw)) in cases
        qm, sm, om = stan_quap(name, src; kw...)
        out[name * " tuple"] = (nameof(typeof(sm)), nameof(typeof(om)) , fieldnames(typeof(qm)))
        out[name * " coef"] = (keys(qm.coef), round.(collect(values(qm.coef)); digits = 1))
        out[name * " vcov"] = (typeof(qm.vcov), size(qm.vcov), round.(qm.vcov; sigdigits = 1))
        out[name * " distr"] = (nameof(typeof(qm.distr)), round.(mean(qm.distr); digits = 1))
        out[name * " params"] = (typeof(qm.params), qm.params)
        out[name * " converged"] = qm.converged
        out[name * " optim"] = (keys(om), sort(collect(keys(om.optim))), [length(v) for v in values(om.optim)] |> unique, om.cnames)
        d = sample(qm)
        out[name * " sample"] = (nameof(typeof(d)), names(d), size(d), eltype(d[!, 1]))
        out[name * " sm"] = size(read_samples(sm, :dataframe))
    end
    out
end
