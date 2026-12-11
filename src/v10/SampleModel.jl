# v10's SampleModel (StanSample): a mutable model that holds the sampler
# settings and remembers its last run. Here it wraps a CmdStan.jl `StanModel`.

# v10's defaults for the settings `stan_sample` passes to CmdStan. A setting
# equal to its default is left out of the command, so CmdStan's own default
# (the same value) applies.
const SAMPLE_DEFAULTS = (
    num_threads = 4,
    num_samples = 1000, num_warmups = 1000, save_warmup = false, thin = 1,
    seed = -1, refresh = 100, init_bound = 2,
    engaged = true, save_metric = false, gamma = 0.05, delta = 0.8,
    kappa = 0.75, t0 = 10, init_buffer = 75, term_buffer = 50, window = 25,
    algorithm = :hmc, engine = :nuts, max_depth = 10, int_time = 2pi,
    metric = :diag_e, metric_file = "", stepsize = 1.0, stepsize_jitter = 0.0,
    save_cmdstan_config = false, sig_figs = 6,
)

"""
    SampleModel(name, model, tmpdir = mktempdir())

Deprecated v10 API: compile the Stan program `model` and return a mutable
model holding v10's sampler settings. Use
`StanModel(name, model; tmpdir)` with `stan(m, Sample(...); data)` instead.

The fields are v10's (`name`, `model`, `tmpdir`, `output_base`,
`num_chains`, `num_samples`, `num_warmups`, `delta`, …); settings set with
`stan_sample` keywords stay on the model for later calls.
`#include file.stan` lines find their file in the current folder, as in v10
(which pasted the file in itself).
"""
mutable struct SampleModel <: CmdStanModels
    name::AbstractString
    model::AbstractString
    num_threads::Int64

    check_num_chains::Bool
    use_cpp_chains::Bool
    num_cpp_chains::Int64
    num_julia_chains::Int64
    num_chains::Int64

    num_samples::Int
    num_warmups::Int
    save_warmup::Bool
    thin::Int
    seed::Int
    refresh::Int
    init_bound::Int

    engaged::Bool
    save_metric::Bool
    gamma::Float64
    delta::Float64
    kappa::Float64
    t0::Int
    init_buffer::Int
    term_buffer::Int
    window::Int

    algorithm::Symbol
    engine::Symbol
    max_depth::Int
    int_time::Float64

    metric::Symbol
    metric_file::AbstractString
    stepsize::Float64
    stepsize_jitter::Float64

    output_base::AbstractString
    tmpdir::AbstractString
    exec_path::AbstractString
    bridge_path::AbstractString

    use_json::Bool

    data_file::Vector{AbstractString}
    init_file::Vector{AbstractString}
    cmds::Vector{Cmd}
    sample_file::Vector{String}
    log_file::Vector{String}
    diagnostic_file::Vector{String}

    save_cmdstan_config::Bool
    sig_figs::Int

    summary::Bool
    print_summary::Bool

    cmdstan_home::AbstractString

    show_logging::Bool
    save_diagnostics::Bool

    # Not in v10: the CmdStan.jl model, and the result of the last run.
    stanmodel::StanModel
    fit::Union{Nothing,StanResult}
end

function SampleModel(name::AbstractString, model::AbstractString,
        tmpdir = mktempdir())
    Base.depwarn("`SampleModel(name, model, tmpdir)` is deprecated; use " *
        "`StanModel(name, model; tmpdir)` and `stan(m, Sample(); data)`.",
        :SampleModel)
    sm = StanModel(name, String(strip(model)); tmpdir, include_paths = [pwd()])
    d = SAMPLE_DEFAULTS
    SampleModel(name, model, d.num_threads,
        true, false, 1, 4, 4,
        d.num_samples, d.num_warmups, d.save_warmup, d.thin,
        d.seed, d.refresh, d.init_bound,
        d.engaged, d.save_metric, d.gamma, d.delta, d.kappa, d.t0,
        d.init_buffer, d.term_buffer, d.window,
        d.algorithm, d.engine, d.max_depth, d.int_time,
        d.metric, d.metric_file, d.stepsize, d.stepsize_jitter,
        joinpath(sm.tmpdir, name), sm.tmpdir, sm.exec_path, "",
        true,
        AbstractString[], AbstractString[], Cmd[], String[], String[], String[],
        d.save_cmdstan_config, d.sig_figs,
        true, false,
        sm.cmdstan_home,
        false, false,
        sm, nothing)
end

function Base.show(io::IO, m::SampleModel)
    print(io, "SampleModel(\"", m.name, "\")")
end

function Base.show(io::IO, ::MIME"text/plain", m::SampleModel)
    println(io, "SampleModel \"", m.name, "\" (v10 API on CmdStan.jl)")
    println(io, "  tmpdir      = ", m.tmpdir)
    println(io, "  num_chains  = ", m.num_chains)
    println(io, "  num_samples = ", m.num_samples, ", num_warmups = ", m.num_warmups,
        ", save_warmup = ", m.save_warmup, ", thin = ", m.thin)
    println(io, "  delta       = ", m.delta, ", max_depth = ", m.max_depth,
        ", metric = :", m.metric, ", seed = ", m.seed)
    print(io, "  last run    = ", m.fit === nothing ? "none" : m.fit)
end
