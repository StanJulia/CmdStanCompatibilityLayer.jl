# v10's VariationalModel, stan_variational and read_variational
# (StanVariational), on `stan(m, Variational(...))`. v10 ran `num_chains` (4)
# ADVI runs at once.

const VARIATIONAL_DEFAULTS = (
    num_chains = 4, num_threads = 4, seed = -1, refresh = 100, init_bound = 2,
    algorithm = :meanfield, iter = 10000, grad_samples = 1, elbo_samples = 100,
    eta = 1.0, engaged = true, adapt_iter = 50, tol_rel_obj = 0.01,
    eval_elbo = 100, output_samples = 1000,
)

"""
    VariationalModel(name, model, tmpdir = mktempdir())

Deprecated v10 API: compile the Stan program `model` and return a mutable
model holding v10's ADVI settings (`algorithm = :meanfield`, `iter`,
`output_samples = 1000`, …, `num_chains = 4`). Use
`StanModel(name, model; tmpdir)` with `stan(m, Variational(...); data)` instead.
"""
mutable struct VariationalModel <: CmdStanModels
    name::AbstractString
    model::AbstractString

    num_chains::Int64
    num_threads::Int64

    seed::Int
    refresh::Int
    init_bound::Int

    algorithm::Symbol
    iter::Int
    grad_samples::Int
    elbo_samples::Int
    eta::Float64

    engaged::Bool
    adapt_iter::Int

    tol_rel_obj::Float64
    eval_elbo::Int
    output_samples::Int

    output_base::AbstractString
    tmpdir::AbstractString
    exec_path::AbstractString
    data_file::Vector{AbstractString}
    init_file::Vector{AbstractString}
    cmds::Vector{Cmd}
    sample_file::Vector{String}
    log_file::Vector{String}
    diagnostic_file::Vector{String}
    cmdstan_home::AbstractString

    # Not in v10: the CmdStan.jl model, and the results of the last run (one
    # per chain).
    stanmodel::StanModel
    fits::Vector{StanResult}
end

function VariationalModel(name::AbstractString, model::AbstractString,
        tmpdir = mktempdir())
    Base.depwarn("`VariationalModel(name, model, tmpdir)` is deprecated; use " *
        "`StanModel(name, model; tmpdir)` and `stan(m, Variational(); data)`.",
        :VariationalModel)
    sm = StanModel(name, String(strip(model)); tmpdir, include_paths = [pwd()])
    d = VARIATIONAL_DEFAULTS
    VariationalModel(name, model, d.num_chains, d.num_threads, d.seed, d.refresh,
        d.init_bound, d.algorithm, d.iter, d.grad_samples, d.elbo_samples, d.eta,
        d.engaged, d.adapt_iter, d.tol_rel_obj, d.eval_elbo, d.output_samples,
        joinpath(sm.tmpdir, name), sm.tmpdir, sm.exec_path,
        AbstractString[], AbstractString[], Cmd[], String[], String[], String[],
        sm.cmdstan_home, sm, StanResult[])
end

v10_defaults(::VariationalModel) = VARIATIONAL_DEFAULTS

Base.show(io::IO, m::VariationalModel) = print(io, "VariationalModel(\"", m.name, "\")")

function Base.show(io::IO, ::MIME"text/plain", m::VariationalModel)
    println(io, "VariationalModel \"", m.name, "\" (v10 API on CmdStan.jl)")
    println(io, "  tmpdir     = ", m.tmpdir)
    println(io, "  num_chains = ", m.num_chains, ", seed = ", m.seed)
    println(io, "  algorithm  = :", m.algorithm, ", iter = ", m.iter,
        ", output_samples = ", m.output_samples)
    print(io, "  last run   = ", isempty(m.fits) ? "none" :
        "$(count(success, m.fits)) of $(length(m.fits)) runs ok")
end

"""
    stan_variational(m::VariationalModel; data, init, kwargs...)

Deprecated v10 API: run `m.num_chains` (4) ADVI runs. Use
`stan(model, Variational(algorithm = …); data, seed)` instead.

Keywords are v10's (`algorithm`, `iter`, `output_samples`, `eta`,
`engaged`, `adapt_iter`, `seed`, `num_chains`, …) and stay on `m` for later
calls. With `seed`, the runs use `seed`, `seed + 1`, …. Returns a value for
which `success(rc)` works; a failed run throws an error with the end of
CmdStan's output.
"""
function stan_variational(m::VariationalModel; kwargs...)
    Base.depwarn("`stan_variational(m; kwargs...)` is deprecated; use " *
        "`stan(m, Variational(...); data, seed)`.", :stan_variational)
    data = get(kwargs, :data, nothing)
    init = get(kwargs, :init, nothing)
    store_keywords!(m, kwargs)
    refresh_stanmodel!(m)
    m.algorithm in (:meanfield, :fullrank) || throw(ArgumentError(
        "algorithm must be :meanfield or :fullrank, got :$(m.algorithm)"))
    method = Variational(
        algorithm = setting(m, :algorithm), iter = setting(m, :iter),
        grad_samples = setting(m, :grad_samples), elbo_samples = setting(m, :elbo_samples),
        eta = setting(m, :eta), adapt_engaged = setting(m, :engaged),
        adapt_iter = setting(m, :adapt_iter), tol_rel_obj = setting(m, :tol_rel_obj),
        eval_elbo = setting(m, :eval_elbo), output_samples = setting(m, :output_samples))
    V10Runs(v10_runs(m, method; data, init, init_bound = m.init_bound,
        seeds = m.seed == -1 ? nothing : m.seed .+ (0:m.num_chains-1),
        output = OutputSettings(refresh = setting(m, :refresh))))
end

"""
    read_variational(m::VariationalModel) -> (a3d, cnames)

Deprecated v10 API: the draws of the last `stan_variational(m; …)` as
`a3d[draws, columns, runs]` (`Float64`) and the column names (`"lp__"`,
`"log_p__"`, `"log_g__"`, then the variables). Use `draws(vi)` and
`variational_params(vi)` on a CmdStan.jl result instead.

The rows are the `output_samples` draws. v10's first row was the mean of the
approximation (CmdStan's first output row) and it left out the last draw;
the mean is `variational_params(m.fits[1])` here.
"""
function read_variational(m::VariationalModel)
    Base.depwarn("`read_variational(m)` is deprecated; use `draws(vi)` and " *
        "`variational_params(vi)` on a CmdStan.jl `Variational` result.", :read_variational)
    isempty(m.fits) && throw(ArgumentError(
        "VariationalModel `$(m.name)` has no results yet: run stan_variational(m; data) first"))
    a3d = cat((draws(f) for f in m.fits)...; dims = 3)
    (a3d, String.(column_names(first(m.fits))))
end
