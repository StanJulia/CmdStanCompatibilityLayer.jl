# Shared by v10_g5.jl and layer_g5.jl: Variational and Diagnose trios,
# stan_generate_quantities, available_chains, diagnose, inferencedata(model)
# and CMDSTAN_HOME, described as text.
const BERN = "
data { int<lower=1> N; array[N] int<lower=0,upper=1> y; }
parameters { real<lower=0,upper=1> theta; }
model { theta ~ beta(1,1); y ~ bernoulli(theta); }
generated quantities { int y_rep = bernoulli_rng(theta); real t2 = 2 * theta;
  vector[N] log_lik; for (n in 1:N) log_lik[n] = bernoulli_lpmf(y[n] | theta); }"
const BDATA = Dict("N" => 10, "y" => [0, 1, 0, 1, 0, 0, 0, 0, 0, 1])
const EXTRA = (:stanmodel, :fits, :fit)

shape(x::AbstractArray) = (typeof(x), size(x))
shape(x) = typeof(x)

function g5_report(VM, DM, SM, f)
    r = Dict{String,Any}()
    vm = VM("bern_v", BERN)
    r["vm fields"] = filter(x -> !(x in EXTRA), fieldnames(typeof(vm)))
    r["vm settings"] = [getfield(vm, x) for x in (:num_chains, :num_threads, :seed,
        :refresh, :init_bound, :algorithm, :iter, :grad_samples, :elbo_samples, :eta,
        :engaged, :adapt_iter, :tol_rel_obj, :eval_elbo, :output_samples)]
    rc = f.stan_variational(vm; data = BDATA)
    r["vm success"] = success(rc)
    a3d, cnames = f.read_variational(vm)
    r["vm a3d"] = shape(a3d)
    r["vm cnames"] = (typeof(cnames), cnames)
    r["vm row1 lp__"] = a3d[1, 1, 1]
    r["vm theta mean"] = round(sum(a3d[2:end, 4, :]) / length(a3d[2:end, 4, :]); digits = 1)

    dm = DM("bern_d", BERN)
    r["dm fields"] = filter(x -> !(x in EXTRA), fieldnames(typeof(dm)))
    r["dm settings"] = [getfield(dm, x) for x in (:num_chains, :num_threads, :seed,
        :refresh, :init_bound, :test, :epsilon, :error)]
    rc = f.stan_diagnose(dm; data = BDATA)
    r["dm success"] = success(rc)
    d = f.read_diagnose(dm)
    r["dm type"] = typeof(d)
    r["dm keys"] = sort(string.(collect(keys(d))))
    r["dm values"] = Dict(string(k) => shape(v) for (k, v) in d)
    r["dm small error"] = all(abs.(d[:error]) .< 1e-6)

    sm = SM("bern_s", BERN)
    rc = f.stan_sample(sm; data = BDATA)
    r["ac"] = f.available_chains(sm)
    r["ac types"] = Dict(k => typeof(v) for (k, v) in f.available_chains(sm))
    gq = f.stan_generate_quantities(sm, 1, "2")
    r["gq"] = (typeof(gq), size(gq), names(gq), eltype.(eachcol(gq)))
    r["gq bad id"] = f.stan_generate_quantities(sm, 5)
    r["gq bad chain"] = f.stan_generate_quantities(sm, 1, "9")
    out = mktemp() do path, io
        redirect_stdout(io) do
            r["diagnose returns"] = f.diagnose(sm)
        end
        close(io)
        read(path, String)
    end
    r["diagnose output starts"] = first(split(strip(out), '\n'), 1)
    r["diagnose output mentions"] = [occursin(s, out) for s in
        ("Checking sampler transitions", "Divergences", "E-BFMI", "R-hat")]
    idata = f.inferencedata(sm; log_likelihood_var = :log_lik)
    r["idata type"] = typeof(idata)
    r["idata groups"] = sort(collect(propertynames(idata)))
    r["idata posterior"] = sort([(string(k), size(v)) for (k, v) in pairs(idata.posterior)])
    r["idata log_lik"] = sort([(string(k), size(v)) for (k, v) in pairs(idata.log_likelihood)])
    r["idata stats"] = sort([string(k) for k in keys(idata.sample_stats)])
    r["CMDSTAN_HOME"] = (typeof(f.CMDSTAN_HOME), isdir(f.CMDSTAN_HOME))
    Dict(k => string(v) for (k, v) in r)     # text only: the compare step loads neither side
end
