# v10's stan_sample (StanSample), mapped onto `stan(m, Sample(...))`.

# SampleModel fields a keyword may not set (as in v10's handle_keywords!).
const EXCLUDED_KEYWORDS = (:name, :model, :data, :init, :output_base, :tmpdir,
    :exec_path, :data_file, :init_file, :cmds, :sample_file, :log_file,
    :diagnostic_file, :cmdstan_home, :stanmodel, :fit, :fits, :file, :profile_file)

"""
    stan_sample(m::SampleModel; data, init, kwargs...) -> StanResult

Deprecated v10 API: run CmdStan's sampler. Use
`stan(model, Sample(num_samples = …, delta = …); data, init, seed, num_chains)`
instead.

Keywords are v10's (`num_samples`, `num_warmups`, `save_warmup`, `thin`,
`seed`, `delta`, `max_depth`, `num_chains`, …). Each one is stored on `m`
and kept for later calls. `use_cpp_chains`, `num_cpp_chains`,
`num_julia_chains` and `check_num_chains` are accepted, but the chains run
CmdStan.jl's way (in parallel). `use_json = false` is ignored with a warning.

Returns the CmdStan.jl `StanResult`, so v10's `success(rc)` works. A failed run
throws an error, with the end of CmdStan's output.
"""
function stan_sample(m::SampleModel; kwargs...)
    Base.depwarn("`stan_sample(m; kwargs...)` is deprecated; use " *
        "`stan(m, Sample(...); data, init, seed, num_chains)`.", :stan_sample)
    data = get(kwargs, :data, nothing)
    init = get(kwargs, :init, nothing)
    handle_keywords!(m, kwargs)
    refresh_stanmodel!(m)

    fit = stan(m.stanmodel, sample_method(m);
        data = chain_input(data, m.num_chains, "data"),
        init = init === nothing ? (m.init_bound == 2 ? nothing : m.init_bound) :
            chain_input(init, m.num_chains, "init"; per_chain = true),
        seed = m.seed == -1 ? nothing : m.seed,
        num_chains = m.num_chains,
        num_threads = setting(m, :num_threads),
        output = OutputSettings(
            refresh = setting(m, :refresh),
            sig_figs = setting(m, :sig_figs),
            save_cmdstan_config = setting(m, :save_cmdstan_config),
            diagnostic_file = m.save_diagnostics),
        show_logging = m.show_logging)

    m.fit = fit
    m.cmds = fit.cmds
    m.sample_file = fit.output_files
    m.log_file = fit.log_files
    m.diagnostic_file = fit.diagnostic_files
    m.data_file = fit.data_file === nothing ? AbstractString[] : AbstractString[fit.data_file]
    m.init_file = AbstractString[fit.init_files...]
    fit
end

# Store v10 keywords on the model; unknown ones are ignored with a warning.
function handle_keywords!(m::SampleModel, kwargs)
    m.show_logging = false      # v10 resets this on every call
    store_keywords!(m, kwargs)
    # v10's chain bookkeeping, kept so the fields read as in v10.
    if m.check_num_chains
        if m.use_cpp_chains
            m.num_cpp_chains, m.num_julia_chains = m.num_chains, 1
        else
            m.num_julia_chains, m.num_cpp_chains = m.num_chains, 1
        end
    elseif m.use_cpp_chains
        m.num_chains = m.num_cpp_chains * m.num_julia_chains
    end
    m
end

# v10 code sometimes points `m.tmpdir` somewhere else (e.g. a copy made with
# `deepcopy`); then use a CmdStan.jl model in that folder (from the build cache).
function refresh_stanmodel!(m)
    tmpdir = abspath(m.tmpdir)
    if tmpdir != m.stanmodel.tmpdir
        m.stanmodel = StanModel(m.name, String(strip(m.model)); tmpdir, include_paths = [pwd()])
        m.exec_path = m.stanmodel.exec_path
    end
    m
end

# Store v10 keywords on any v10 model, as v10's handle_keywords! did: a
# keyword naming a field sets it; others are ignored with a warning.
function store_keywords!(m, kwargs; skip = (:data, :init))
    T = typeof(m)
    for (k, v) in pairs(kwargs)
        k in skip && continue
        if k === :diagnostics && hasfield(T, :save_diagnostics)
            m.save_diagnostics = v
        elseif k === :use_json
            v || @warn "use_json = false is ignored: CmdStan.jl always writes JSON input files."
        elseif k in EXCLUDED_KEYWORDS
            @warn "Keyword \"$k\" not allowed. Ignored."
        elseif hasfield(T, k)
            k === :seed && v isa AbstractVector && fieldtype(T, k) <: Integer && (v = first(v))
            setfield!(m, k, convert(fieldtype(T, k), v))
        else
            @warn "Keyword \"$k\" not in model. Ignored."
        end
    end
    m
end

v10_defaults(::SampleModel) = SAMPLE_DEFAULTS

# A setting, or `nothing` when it has v10's default (left to CmdStan).
function setting(m, f::Symbol)
    v = getfield(m, f)
    v == v10_defaults(m)[f] ? nothing : v
end

function sample_method(m::SampleModel)
    Sample(
        num_samples = setting(m, :num_samples),
        num_warmup = setting(m, :num_warmups),
        save_warmup = setting(m, :save_warmup),
        thin = setting(m, :thin),
        adapt_engaged = setting(m, :engaged),
        gamma = setting(m, :gamma),
        delta = setting(m, :delta),
        kappa = setting(m, :kappa),
        t0 = setting(m, :t0),
        init_buffer = setting(m, :init_buffer),
        term_buffer = setting(m, :term_buffer),
        window = setting(m, :window),
        save_metric = setting(m, :save_metric),
        algorithm = setting(m, :algorithm),
        engine = setting(m, :engine),
        max_depth = m.engine === :nuts ? setting(m, :max_depth) : nothing,
        int_time = m.engine === :static ? setting(m, :int_time) : nothing,
        metric = setting(m, :metric),
        metric_file = setting(m, :metric_file),
        stepsize = setting(m, :stepsize),
        stepsize_jitter = setting(m, :stepsize_jitter))
end

is_input(x) = x isa Union{AbstractDict,NamedTuple}

# v10 took a vector of data sets (or inits), one per chain. CmdStan.jl takes
# one data set for all chains, and a vector of inits.
function chain_input(x, num_chains, what; per_chain = false)
    x isa AbstractVector && !isempty(x) && all(is_input, x) || return x
    if length(x) != num_chains
        @info "$what vector length does not match number of chains, only the first element is used."
        return first(x)
    end
    (per_chain || all(==(first(x)), x)) && return per_chain ? x : first(x)
    throw(ArgumentError(
        "per-chain data (a different data set for each chain) is not supported: " *
        "CmdStan.jl pools all chains as one posterior. Run one `stan` call per data set."))
end
