# v10's stan_quap (StanQuap): quadratic approximation from 4 optimizations
# and an MCMC sample, returned as (qm, sm, (optim = …, cnames = …)).

"""
v10's quap result (StanQuap's `QuapResult`; private here, as CmdStan.jl exports
its own `QuapResult`).

* `coef`: MAP estimates of the parameters, a `NamedTuple` (`a`, `Symbol("b.1")`, …)
* `vcov`: covariance matrix of the MCMC draws about the MAP
* `converged`: whether the 4 optimizations agree
* `distr`: `Normal` (one parameter) or `MvNormal`
* `params`: parameter names, `Vector{Symbol}`
"""
struct V10QuapResult{N<:NamedTuple} <: StatsBase.StatisticalModel
    coef::N
    vcov::Matrix{Float64}
    converged::Bool
    distr::Union{Normal,MvNormal}
    params::Vector{Symbol}
end

function Base.show(io::IO, ::MIME"text/plain", q::V10QuapResult)
    println(io, "QuapResult (v10, CmdStanCompatibilityLayer)")
    println(io, "  coef = ", q.coef)
    println(io, "  converged = ", q.converged)
    print(io, "  distr = ", q.distr)
end

"Optimizations v10's `stan_quap` ran (one per Julia chain of its `OptimizeModel`)."
const QUAP_OPTIMIZATIONS = 4

"""
    stan_quap(name, model; data, init, kwargs...) -> (qm, sm, (optim, cnames))

Deprecated v10 API: quadratic approximation of the posterior. Use
`quap(StanModel(name, model); data, init)` instead (Optimize + Laplace).

As in v10:
1. 4 optimizations (`optim[Symbol("b.1")]` holds the 4 results; `cnames` the
   CSV columns). `qm.converged` says whether they agree.
2. An MCMC run with the same keywords, as a `SampleModel` `sm`
   (`read_samples(sm, :dataframe)` works).
3. `qm.coef` is the first optimum, `qm.vcov` the covariance of the draws
   about it, and `qm.distr` a `Normal` or `MvNormal` with that mean and
   covariance, over the model's `parameters` only.

Returns `(nothing, nothing, nothing)` if the optimization fails, and
`(nothing, sm, nothing)` if the sampling fails, as in v10, with a warning
saying why (v10 was silent). `qm.converged` compares each optimum with the
first (relative tolerance 0.001, absolute 1e-8); v10's check reported a
parameter whose optimum is exactly 0 as not converged. In general `init` gives
better behavior. With `seed`, the optimizations use `seed`, `seed + 1`, …
(v10 varied the chain `id` instead).
"""
function stan_quap(name::AbstractString, model::AbstractString; kwargs...)
    Base.depwarn("`stan_quap(name, model; data, init)` is deprecated; use " *
        "`quap(StanModel(name, model); data, init)`.", :stan_quap)
    data = get(kwargs, :data, nothing)
    init = get(kwargs, :init, nothing)
    seed = get(kwargs, :seed, -1)
    stanmodel = StanModel(name, String(strip(model)))

    results = try
        fetch.([stan(stanmodel, Optimize(); data, init,
                     seed = seed == -1 ? nothing : seed + i - 1,
                     async = true, throw_on_error = false)
                for i in 1:QUAP_OPTIMIZATIONS])
    catch e
        e isa ArgumentError || rethrow()     # e.g. data not matching the program
        @warn "stan_quap: optimization not started: $(e.msg)"
        return (nothing, nothing, nothing)
    end
    if !all(success, results)
        @warn "stan_quap: optimization failed:\n" * sprint(showerror, CmdStan.run_error(first(filter(!success, results))))
        return (nothing, nothing, nothing)
    end

    # v10's read_optimize: every CSV column, one value per optimization.
    cnames = String.(column_names(results[1]))
    optim = Dict()                       # v10's type: Dict{Any,Any}
    for (j, c) in enumerate(cnames)
        c == "lp__" && continue
        optim[Symbol(c)] = [draws(r)[end, j, 1] for r in results]
    end

    sm = SampleModel(name, model, stanmodel.tmpdir)
    try
        stan_sample(sm; kwargs...)
    catch e
        e isa Union{StanRunError,ArgumentError} || rethrow()
        @warn "stan_quap: sampling failed:\n" * sprint(showerror, e)
        return (nothing, sm, nothing)
    end

    (v10_quap(sm, stanmodel, optim), sm, (optim = optim, cnames = cnames))
end

function v10_quap(sm::SampleModel, stanmodel::StanModel, optim)
    samples = read_samples(sm, :dataframe)
    pnames = Set(keys(model_info(stanmodel)["parameters"]))
    n = [Symbol(c) for c in names(samples) if base_name(c) in pnames]
    c = [optim[k][1] for k in n]
    v = Statistics.covm(Matrix{Float64}(samples[:, n]), reshape(c, 1, length(n)))
    distr = length(n) == 1 ? Normal(c[1], sqrt(v[1])) : MvNormal(c, Symmetric(v))
    # v10 tested abs(sum(o) - 4o[1]) < 0.001abs(o[1]), which fails for an
    # optimum of exactly 0; compare each run to the first instead.
    converged = all(k -> all(x -> isapprox(x, optim[k][1]; rtol = 0.001, atol = 1e-8), optim[k]), n)
    V10QuapResult((; zip(n, c)...), v, converged, distr, n)
end

"""
    sample(qm; nsamples = 4000) -> DataFrame
    sample(qm, count::Int) -> DataFrame

Deprecated v10 API: draws from a v10 quap result's `distr`, one column per
parameter. v10 used MonteCarloMeasurements' `Particles` (systematic
sampling); here they are random draws (`rand(qm.distr, nsamples)`).
`sample(qm, count)` draws each parameter independently from a `Normal` with
the standard deviation from `diag(qm.vcov)` (v10 passed the variance instead).
"""
function StatsBase.sample(qm::V10QuapResult; nsamples::Int = 4000)
    Base.depwarn("`sample(qm)` is deprecated; use `stan_variables(q.laplace)` of " *
        "CmdStan.jl's `quap`.", :sample)
    x = rand(qm.distr, nsamples)
    DataFrame([p => (x isa AbstractVector ? x : x[i, :]) for (i, p) in enumerate(qm.params)])
end

function StatsBase.sample(qm::V10QuapResult, count::Int)
    Base.depwarn("`sample(qm, count)` is deprecated; use `stan_variables(q.laplace)` of " *
        "CmdStan.jl's `quap`.", :sample)
    sds = sqrt.(diag(qm.vcov))
    DataFrame([p => rand(Normal(m, s), count) for (p, m, s) in zip(qm.params, values(qm.coef), sds)])
end
