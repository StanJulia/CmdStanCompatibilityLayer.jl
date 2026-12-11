# v10's DiagnoseModel, stan_diagnose and read_diagnose (StanDiagnose), on
# `stan(m, Diagnose(...))`. v10 ran `num_chains` (4) gradient checks at once,
# each at its own random inits.

const DIAGNOSE_DEFAULTS = (
    num_chains = 4, num_threads = 4, seed = -1, refresh = 100, init_bound = 2,
    test = :gradient, epsilon = 1e-6, error = 1e-6,
)

"""
    DiagnoseModel(name, model, tmpdir = mktempdir())

Deprecated v10 API: compile the Stan program `model` and return a mutable
model holding v10's gradient-test settings (`epsilon`, `error`,
`num_chains = 4`). Use `StanModel(name, model; tmpdir)` with
`stan(m, Diagnose(...); data, init)` instead.
"""
mutable struct DiagnoseModel <: CmdStanModels
    name::AbstractString
    model::AbstractString

    num_chains::Int64
    num_threads::Int64

    seed::Int
    refresh::Int
    init_bound::Int

    test::Symbol
    epsilon::Float64
    error::Float64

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

function DiagnoseModel(name::AbstractString, model::AbstractString,
        tmpdir = mktempdir())
    Base.depwarn("`DiagnoseModel(name, model, tmpdir)` is deprecated; use " *
        "`StanModel(name, model; tmpdir)` and `stan(m, Diagnose(); data)`.",
        :DiagnoseModel)
    sm = StanModel(name, String(strip(model)); tmpdir, include_paths = [pwd()])
    d = DIAGNOSE_DEFAULTS
    DiagnoseModel(name, model, d.num_chains, d.num_threads, d.seed, d.refresh,
        d.init_bound, d.test, d.epsilon, d.error,
        joinpath(sm.tmpdir, name), sm.tmpdir, sm.exec_path,
        AbstractString[], AbstractString[], Cmd[], String[], String[], String[],
        sm.cmdstan_home, sm, StanResult[])
end

v10_defaults(::DiagnoseModel) = DIAGNOSE_DEFAULTS

Base.show(io::IO, m::DiagnoseModel) = print(io, "DiagnoseModel(\"", m.name, "\")")

function Base.show(io::IO, ::MIME"text/plain", m::DiagnoseModel)
    println(io, "DiagnoseModel \"", m.name, "\" (v10 API on CmdStan.jl)")
    println(io, "  tmpdir     = ", m.tmpdir)
    println(io, "  num_chains = ", m.num_chains, ", seed = ", m.seed)
    println(io, "  epsilon    = ", m.epsilon, ", error = ", m.error)
    print(io, "  last run   = ", isempty(m.fits) ? "none" :
        "$(count(success, m.fits)) of $(length(m.fits)) runs ok")
end

"""
    stan_diagnose(m::DiagnoseModel; data, init, kwargs...)

Deprecated v10 API: run `m.num_chains` (4) gradient checks. Use
`stan(model, Diagnose(epsilon = …, error = …); data, init)` and `table(d)`
instead.

Keywords are v10's (`epsilon`, `error`, `seed`, `num_chains`, …) and stay
on `m` for later calls. `init` is passed on (v10 wrote it to a file but did
not use it). Returns a value for which `success(rc)` works.
"""
function stan_diagnose(m::DiagnoseModel; kwargs...)
    Base.depwarn("`stan_diagnose(m; kwargs...)` is deprecated; use " *
        "`stan(m, Diagnose(...); data, init)` and `table(d)`.", :stan_diagnose)
    data = get(kwargs, :data, nothing)
    init = get(kwargs, :init, nothing)
    store_keywords!(m, kwargs)
    refresh_stanmodel!(m)
    m.test === :gradient || throw(ArgumentError("test must be :gradient, got :$(m.test)"))
    method = Diagnose(epsilon = setting(m, :epsilon), error = setting(m, :error))
    V10Runs(v10_runs(m, method; data, init, init_bound = m.init_bound,
        seeds = m.seed == -1 ? nothing : m.seed .+ (0:m.num_chains-1),
        output = OutputSettings(refresh = setting(m, :refresh))))
end

"""
    read_diagnose(m::DiagnoseModel) -> Dict

Deprecated v10 API: the gradient checks of the last `stan_diagnose(m; …)`,
as v10's `Dict` with `:stan_version` and the vectors `:lp`, `:var_id`,
`:value`, `:model`, `:finite_dif` and `:error`: one entry per run and
parameter (v10 kept only the first parameter of each run), `:lp` repeated
for each parameter. Use `table(d)` on a CmdStan.jl `Diagnose` result instead.
"""
function CmdStan.read_diagnose(m::DiagnoseModel)
    Base.depwarn("`read_diagnose(m)` is deprecated; use `table(d)` on a CmdStan.jl " *
        "`Diagnose` result.", :read_diagnose)
    isempty(m.fits) && throw(ArgumentError(
        "DiagnoseModel `$(m.name)` has no results yet: run stan_diagnose(m; data) first"))
    tdict = Dict{Any,Any}(:stan_version => string(cmdstan_version()),
        :lp => Float64[], :var_id => Int[], :value => Float64[], :model => Float64[],
        :finite_dif => Float64[], :error => Float64[])
    for f in m.fits
        d = read_diagnose(f.output_files[1])
        g = d.gradients
        append!(tdict[:lp], fill(d.log_prob, length(g.param_idx)))
        append!(tdict[:var_id], g.param_idx)
        append!(tdict[:value], g.value)
        append!(tdict[:model], g.model)
        append!(tdict[:finite_dif], g.finite_diff)
        append!(tdict[:error], g.error)
    end
    tdict
end
