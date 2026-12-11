# v10's OptimizeModel, stan_optimize and read_optimize (StanOptimize), on
# `stan(m, Optimize(...))`. v10 ran `num_chains` (4) optimizations at once and
# read_optimize gave one value per run for each column.

const OPTIMIZE_DEFAULTS = (
    num_threads = 1, num_cpp_chains = 1, num_chains = 4,
    seed = -1, init_bound = 2, refresh = 100,
    algorithm = :lbfgs, init_alpha = 0.001, tol_obj = 9.9999999999999998e-13,
    tol_rel_obj = 10000.0, tol_grad = 1e-8, tol_rel_grad = 10000000.0,
    tol_param = 1e-8, history_size = 5, iter = 2000, save_iterations = false,
)

"""
    OptimizeModel(name, model, tmpdir = mktempdir())

Deprecated v10 API: compile the Stan program `model` and return a mutable
model holding v10's optimizer settings (`algorithm`, `init_alpha`, `tol_obj`,
…, `iter`, `num_chains = 4`). Use `StanModel(name, model; tmpdir)` with
`stan(m, Optimize(...); data)` instead.
"""
mutable struct OptimizeModel <: CmdStanModels
    name::AbstractString
    model::AbstractString
    num_threads::Int64
    num_cpp_chains::Int64

    num_chains::Int64
    seed::Int
    init_bound::Int
    refresh::Int

    algorithm::Symbol

    init_alpha::Float64
    tol_obj::Float64
    tol_rel_obj::Float64
    tol_grad::Float64
    tol_rel_grad::Float64
    tol_param::Float64

    history_size::Int

    iter::Int
    save_iterations::Bool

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
    # per optimization).
    stanmodel::StanModel
    fits::Vector{StanResult}
end

function OptimizeModel(name::AbstractString, model::AbstractString,
        tmpdir = mktempdir())
    Base.depwarn("`OptimizeModel(name, model, tmpdir)` is deprecated; use " *
        "`StanModel(name, model; tmpdir)` and `stan(m, Optimize(); data)`.",
        :OptimizeModel)
    sm = StanModel(name, String(strip(model)); tmpdir, include_paths = [pwd()])
    d = OPTIMIZE_DEFAULTS
    OptimizeModel(name, model, d.num_threads, d.num_cpp_chains,
        d.num_chains, d.seed, d.init_bound, d.refresh,
        d.algorithm, d.init_alpha, d.tol_obj, d.tol_rel_obj, d.tol_grad,
        d.tol_rel_grad, d.tol_param, d.history_size, d.iter, d.save_iterations,
        joinpath(sm.tmpdir, name), sm.tmpdir, sm.exec_path,
        AbstractString[], AbstractString[], Cmd[], String[], String[], String[],
        sm.cmdstan_home, sm, StanResult[])
end

v10_defaults(::OptimizeModel) = OPTIMIZE_DEFAULTS

Base.show(io::IO, m::OptimizeModel) = print(io, "OptimizeModel(\"", m.name, "\")")

function Base.show(io::IO, ::MIME"text/plain", m::OptimizeModel)
    println(io, "OptimizeModel \"", m.name, "\" (v10 API on CmdStan.jl)")
    println(io, "  tmpdir     = ", m.tmpdir)
    println(io, "  num_chains = ", m.num_chains, ", seed = ", m.seed)
    println(io, "  algorithm  = :", m.algorithm, ", iter = ", m.iter)
    print(io, "  last run   = ", isempty(m.fits) ? "none" :
        "$(count(success, m.fits)) of $(length(m.fits)) optimizations ok")
end

"""
    V10Runs

What v10's `stan_optimize` returns here: the CmdStan.jl results of its
optimizations. `success(rc)` is true when all of them succeeded (v10
returned the process, for the same check).
"""
struct V10Runs
    results::Vector{StanResult}
end

Base.success(rc::V10Runs) = all(success, rc.results)
Base.length(rc::V10Runs) = length(rc.results)
Base.getindex(rc::V10Runs, i) = rc.results[i]
Base.iterate(rc::V10Runs, s...) = iterate(rc.results, s...)
Base.show(io::IO, rc::V10Runs) = print(io, "V10Runs(", length(rc), " runs, ",
    success(rc) ? "ok" : "failed", ")")

"""
    stan_optimize(m::OptimizeModel; data, init, kwargs...)

Deprecated v10 API: run `m.num_chains` (4) optimizations, as v10 did. Use
`stan(model, Optimize(algorithm = …); data, init, seed)` instead: one run
gives the optimum.

Keywords are v10's (`algorithm`, `iter`, `init_alpha`, `tol_obj`, …,
`seed`, `num_chains`) and stay on `m` for later calls. With `seed`, the
optimizations use `seed`, `seed + 1`, …. Returns a value for which
`success(rc)` works; a failed optimization throws an error with the end of
CmdStan's output.
"""
function stan_optimize(m::OptimizeModel; kwargs...)
    Base.depwarn("`stan_optimize(m; kwargs...)` is deprecated; use " *
        "`stan(m, Optimize(...); data, init, seed)`.", :stan_optimize)
    data = get(kwargs, :data, nothing)
    init = get(kwargs, :init, nothing)
    store_keywords!(m, kwargs)
    refresh_stanmodel!(m)
    fits = v10_runs(m, optimize_method(m); data, init, init_bound = m.init_bound,
        seeds = m.seed == -1 ? nothing : m.seed .+ (0:m.num_chains-1),
        output = OutputSettings(refresh = setting(m, :refresh)))
    V10Runs(fits)
end

# v10's non-sampling models ran `num_chains` CmdStan processes of a method
# without chains; here they are `num_chains` async `stan` calls. A failed
# run throws (v10's `run` threw too).
function v10_runs(m, method; data, init, init_bound = 2, seeds = nothing,
        output = OutputSettings(), num_threads = nothing)
    n = m.num_chains
    data = chain_input(data, n, "data")
    inits = init === nothing ? fill(init_bound == 2 ? nothing : init_bound, n) :
        chain_input(init, n, "init"; per_chain = true)
    inits isa AbstractVector || (inits = fill(inits, n))
    runs = [stan(m.stanmodel, method; data, init = inits[i],
                seed = seeds === nothing ? nothing : seeds[i],
                output, num_threads, async = true)
            for i in 1:n]
    fits = StanResult[fetch(r) for r in runs]
    record_runs!(m, fits)
    fits
end

# The settings v10 passed for the chosen algorithm (it left out the BFGS
# tolerances for Newton). `iter` and `save_iterations` are passed whenever
# set; v10 passed them for Newton only.
function optimize_method(m::OptimizeModel)
    alg = m.algorithm
    alg in (:lbfgs, :bfgs, :newton) || throw(ArgumentError(
        "algorithm must be :lbfgs, :bfgs or :newton, got :$alg"))
    bfgs = alg in (:lbfgs, :bfgs)
    s(f) = bfgs ? setting(m, f) : nothing
    Optimize(
        algorithm = alg === :lbfgs ? nothing : alg,
        init_alpha = s(:init_alpha), tol_obj = s(:tol_obj),
        tol_rel_obj = s(:tol_rel_obj), tol_grad = s(:tol_grad),
        tol_rel_grad = s(:tol_rel_grad), tol_param = s(:tol_param),
        history_size = alg === :lbfgs ? setting(m, :history_size) : nothing,
        iter = setting(m, :iter),
        save_iterations = setting(m, :save_iterations))
end

# v10's file fields, pointing to the files of the last runs.
function record_runs!(m, fits)
    m.fits = fits
    m.cmds = reduce(vcat, (f.cmds for f in fits); init = Cmd[])
    files = reduce(vcat, (f.output_files for f in fits); init = String[])
    hasfield(typeof(m), :sample_file) ? (m.sample_file = files) : (m.file = files)
    hasfield(typeof(m), :profile_file) &&
        (m.profile_file = reduce(vcat, (f.profile_files for f in fits); init = String[]))
    m.log_file = reduce(vcat, (f.log_files for f in fits); init = String[])
    m.diagnostic_file = reduce(vcat, (f.diagnostic_files for f in fits); init = String[])
    m.data_file = AbstractString[f.data_file for f in fits if f.data_file !== nothing]
    m.init_file = AbstractString[reduce(vcat, (f.init_files for f in fits); init = String[])...]
    m
end

"""
    read_optimize(m::OptimizeModel) -> (optim, cnames)

Deprecated v10 API: the results of the last `stan_optimize(m; …)`.
`optim` is a `Dict` with, for each CSV column (`"lp__"`, `"theta"`,
`"b.1"`, …), a `Vector{Float64}` with one value per optimization (all saved
iterations with `save_iterations = true`), and `:stan_version`. `cnames` are
the column names. Use `stan_variables(opt)` on a CmdStan.jl result instead.
"""
function read_optimize(m::OptimizeModel)
    Base.depwarn("`read_optimize(m)` is deprecated; use `stan_variables(opt)` or " *
        "`draws(opt)` on a CmdStan.jl `Optimize` result.", :read_optimize)
    isempty(m.fits) && throw(ArgumentError(
        "OptimizeModel `$(m.name)` has no results yet: run stan_optimize(m; data) first"))
    cnames = String.(column_names(first(m.fits)))
    optim = Dict{Any,Any}()
    optim[:stan_version] = string(cmdstan_version())
    for (j, c) in enumerate(cnames)
        optim[c] = reduce(vcat, (vec(draws(f)[:, j, 1]) for f in m.fits); init = Float64[])
    end
    (optim, cnames)
end
