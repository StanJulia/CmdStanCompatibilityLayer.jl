# v10's PathfinderModel, stan_pathfinder, read_pathfinder and
# create_pathfinder_profile_df (StanPathfinder), on `stan(m, Pathfinder(...))`.
# v10 ran `num_chains` (1) Pathfinder runs, each with `num_paths` paths.

# v10's defaults. Several differ from CmdStan's (num_draws, num_psis_draws,
# tol_rel_obj, save_cmdstan_config), and v10 passed them all, so the layer
# passes them all too.
const PATHFINDER_DEFAULTS = (
    num_chains = 1, init_alpha = 0.001, tol_obj = 9.99999999e-13,
    tol_rel_obj = 1000.0, tol_grad = 1e-8, tol_rel_grad = 10000000.0,
    tol_param = 1e-8, history_size = 5, num_psis_draws = 2000, num_paths = 4,
    psis_resample = true, calculate_lp = true, save_single_paths = false,
    max_lbfgs_iters = 1000, num_draws = 2000, num_elbo_draws = 25,
    init = 2, refresh = 100, sig_figs = -1, num_threads = 1,
    save_cmdstan_config = true,
)

"""
    PathfinderModel(name, model, tmpdir = mktempdir())

Deprecated v10 API: compile the Stan program `model` and return a mutable
model holding v10's Pathfinder settings (`num_paths = 4`,
`num_draws = 2000`, `num_psis_draws = 2000`, …, `num_chains = 1`). Use
`StanModel(name, model; tmpdir)` with `stan(m, Pathfinder(...); data)` instead.
"""
mutable struct PathfinderModel
    name::AbstractString
    model::AbstractString

    num_chains::Int64
    init_alpha::Float64
    tol_obj::Float64
    tol_rel_obj::Float64
    tol_grad::Float64
    tol_rel_grad::Float64
    tol_param::Float64
    history_size::Int
    num_psis_draws::Int
    num_paths::Int
    psis_resample::Bool
    calculate_lp::Bool
    save_single_paths::Bool
    max_lbfgs_iters::Int
    num_draws::Int
    num_elbo_draws::Int

    init::Int
    seed::Vector{Int}
    refresh::Int
    sig_figs::Int
    num_threads::Int
    save_cmdstan_config::Bool

    output_base::AbstractString
    tmpdir::AbstractString
    exec_path::AbstractString
    data_file::Vector{AbstractString}
    init_file::Vector{AbstractString}
    cmds::Any
    file::Vector{String}
    log_file::Vector{String}
    diagnostic_file::Vector{String}
    profile_file::Vector{String}
    cmdstan_home::AbstractString

    # Not in v10: the CmdstanJ model, and the results of the last run (one
    # per chain).
    stanmodel::StanModel
    fits::Vector{StanResult}
end

# v10 drew seeds from the primes between 10^7 and 2 * 10^7; any seeds do.
random_seeds(n) = rand(10000001:20000001, n)

function PathfinderModel(name::AbstractString, model::AbstractString,
        tmpdir = mktempdir())
    Base.depwarn("`PathfinderModel(name, model, tmpdir)` is deprecated; use " *
        "`StanModel(name, model; tmpdir)` and `stan(m, Pathfinder(); data)`.",
        :PathfinderModel)
    sm = StanModel(name, String(strip(model)); tmpdir)
    d = PATHFINDER_DEFAULTS
    PathfinderModel(name, model,
        d.num_chains, d.init_alpha, d.tol_obj, d.tol_rel_obj, d.tol_grad,
        d.tol_rel_grad, d.tol_param, d.history_size, d.num_psis_draws,
        d.num_paths, d.psis_resample, d.calculate_lp, d.save_single_paths,
        d.max_lbfgs_iters, d.num_draws, d.num_elbo_draws,
        d.init, random_seeds(d.num_chains), d.refresh, d.sig_figs,
        d.num_threads, d.save_cmdstan_config,
        joinpath(sm.tmpdir, name), sm.tmpdir, sm.exec_path,
        AbstractString[], AbstractString[], [], String[], String[], String[],
        String[], sm.cmdstan_home, sm, StanResult[])
end

v10_defaults(::PathfinderModel) = PATHFINDER_DEFAULTS

Base.show(io::IO, m::PathfinderModel) = print(io, "PathfinderModel(\"", m.name, "\")")

function Base.show(io::IO, ::MIME"text/plain", m::PathfinderModel)
    println(io, "PathfinderModel \"", m.name, "\" (v10 API on CmdstanJ)")
    println(io, "  tmpdir     = ", m.tmpdir)
    println(io, "  num_chains = ", m.num_chains, ", seed = ", m.seed)
    println(io, "  num_paths  = ", m.num_paths, ", num_draws = ", m.num_draws,
        ", num_psis_draws = ", m.num_psis_draws)
    print(io, "  last run   = ", isempty(m.fits) ? "none" :
        "$(count(success, m.fits)) of $(length(m.fits)) runs ok")
end

"""
    stan_pathfinder(m::PathfinderModel; data, init, kwargs...) -> Vector{StanResult}

Deprecated v10 API: run `m.num_chains` (1) Pathfinder runs, each with
`m.num_paths` (4) paths. Use `stan(model, Pathfinder(num_paths = …); data,
seed)` instead.

Keywords are v10's (`num_chains`, `num_paths`, `num_draws`,
`num_psis_draws`, `seed`, …) and stay on `m` for later calls. `seed` is an
`Int` (used for every run) or a vector with one seed per run; a new
`num_chains` draws new random seeds, as in v10.

Returns one CmdstanJ result per run, so v10's `all(success.(rc))` works.
v10 returned the commands and ran them in that `success.(rc)`; here the runs
are done when `stan_pathfinder` returns, and a failed run throws an error
with the end of CmdStan's output.
"""
function stan_pathfinder(m::PathfinderModel; kwargs...)
    Base.depwarn("`stan_pathfinder(m; kwargs...)` is deprecated; use " *
        "`stan(m, Pathfinder(...); data, seed)`.", :stan_pathfinder)
    data = get(kwargs, :data, nothing)
    init = get(kwargs, :init, nothing)
    store_keywords!(m, kwargs; skip = (:data, :init, :seed))
    # v10's seed rules.
    haskey(kwargs, :num_chains) && (m.seed = random_seeds(m.num_chains))
    if haskey(kwargs, :seed)
        s = kwargs[:seed]
        m.seed = s isa Integer ? fill(Int(s), m.num_chains) :
            length(s) == m.num_chains ? collect(Int, s) : random_seeds(m.num_chains)
    end
    length(m.seed) == m.num_chains || (m.seed = random_seeds(m.num_chains))
    m.num_threads > 1 && @info "Currently running StanPathfinder with num_threads>1 can lead to problematic results."
    refresh_stanmodel!(m)

    n = m.num_chains
    data = chain_input(data, n, "data")
    inits = init === nothing ? fill(m.init == 2 ? nothing : m.init, n) :
        chain_input(init, n, "init"; per_chain = true)
    inits isa AbstractVector || (inits = fill(inits, n))

    method = pathfinder_method(m)
    output = OutputSettings(
        refresh = m.refresh,
        sig_figs = m.sig_figs == -1 ? nothing : m.sig_figs,
        save_cmdstan_config = m.save_cmdstan_config)
    runs = [stan(m.stanmodel, method; data, init = inits[i], seed = m.seed[i],
                num_threads = m.num_threads == 1 ? nothing : m.num_threads,
                output, async = true)
            for i in 1:n]
    fits = StanResult[fetch(r) for r in runs]
    record_runs!(m, fits)
    fits
end

pathfinder_method(m::PathfinderModel) = Pathfinder(
    init_alpha = m.init_alpha, tol_obj = m.tol_obj, tol_rel_obj = m.tol_rel_obj,
    tol_grad = m.tol_grad, tol_rel_grad = m.tol_rel_grad, tol_param = m.tol_param,
    history_size = m.history_size, num_psis_draws = m.num_psis_draws,
    num_paths = m.num_paths, save_single_paths = m.save_single_paths,
    psis_resample = m.psis_resample, calculate_lp = m.calculate_lp,
    max_lbfgs_iters = m.max_lbfgs_iters, num_draws = m.num_draws,
    num_elbo_draws = m.num_elbo_draws)

"""
    read_pathfinder(m::PathfinderModel) -> (a3d, cnames)

Deprecated v10 API: the draws of the last `stan_pathfinder(m; …)` as
`a3d[draws, columns, runs]` (`Float64`) and the column names
(`"lp_approx__"`, `"lp__"`, `"path__"`, then the variables). Use `draws(pf)`
and `column_names(pf)` on a CmdstanJ result instead.

Pass the result to `convert_a3d(a3d, cnames, Val(:dataframe))` for other
formats, as in v10.
"""
function read_pathfinder(m::PathfinderModel)
    Base.depwarn("`read_pathfinder(m)` is deprecated; use `draws(pf)` and " *
        "`column_names(pf)` on a CmdstanJ `Pathfinder` result.", :read_pathfinder)
    isempty(m.fits) && throw(ArgumentError(
        "PathfinderModel `$(m.name)` has no results yet: run stan_pathfinder(m; data) first"))
    a3d = cat((draws(f) for f in m.fits)...; dims = 3)
    (a3d, String.(column_names(first(m.fits))))
end

"""
    create_pathfinder_profile_df(m::PathfinderModel) -> Vector{DataFrame}

Deprecated v10 API: for each run of the last `stan_pathfinder(m; …)`, a
`DataFrame` with one row per path, read from CmdStan's log: the columns
`initial_density`, `best_iter`, `elbo`, `evaluations` and the last
iteration's `iter`, `log_prob`, `dx`, `grad`, `alpha`, `alpha0`, `evals`,
`ELBO`, `Best_ELBO`. CmdstanJ has no replacement; the log is
`pf.log_files[1]`.
"""
function create_pathfinder_profile_df(m::PathfinderModel)
    Base.depwarn("`create_pathfinder_profile_df(m)` is deprecated; CmdstanJ keeps " *
        "CmdStan's log in `pf.log_files`.", :create_pathfinder_profile_df)
    isempty(m.fits) && throw(ArgumentError(
        "PathfinderModel `$(m.name)` has no results yet: run stan_pathfinder(m; data) first"))
    [pathfinder_profile(read(f.log_files[1], String), m.num_paths) for f in m.fits]
end

const NUM = raw"([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?|[-+]?inf|nan)"

parse_num(s) = parse(Float64, s)

# Parse CmdStan's Pathfinder log (one block per path), as v10 did.
function pathfinder_profile(log::AbstractString, num_paths::Int)
    lines = split(log, '\n')
    labels = Int[]
    for l in lines
        mm = match(r"^Path \[(\d+)\]", l)
        mm === nothing || push!(labels, parse(Int, mm[1]))
    end
    first_label = isempty(labels) ? 1 : minimum(labels)
    z() = zeros(num_paths)
    zi() = zeros(Int, num_paths)
    initial_density, elbo, log_prob, dx, grad = z(), z(), z(), z(), z()
    alpha, alpha0, ELBO, Best_ELBO = z(), z(), z(), z()
    best_iter, evaluations, iter, evals = zi(), zi(), zi(), zi()
    for (i, l) in enumerate(lines)
        mm = match(r"^Path \[(\d+)\]\s*:(.*)$", l)
        mm === nothing && continue
        j = parse(Int, mm[1]) - first_label + 1
        1 <= j <= num_paths || continue
        rest = mm[2]
        if (x = match(Regex("Initial log joint density = " * NUM), rest)) !== nothing
            initial_density[j] = parse_num(x[1])
        elseif (x = match(Regex(raw"Best Iter: \[(\d+)\] ELBO \(" * NUM *
                raw"\) evaluations: \((\d+)\)"), rest)) !== nothing
            best_iter[j] = parse(Int, x[1])
            elbo[j] = parse_num(x[2])
            evaluations[j] = parse(Int, x[3])
        elseif occursin("||dx||", rest) && i < length(lines)
            f = split(strip(lines[i + 1]))
            length(f) >= 9 || continue
            iter[j] = parse(Int, f[1])
            log_prob[j], dx[j], grad[j], alpha[j], alpha0[j] = parse_num.(f[2:6])
            evals[j] = parse(Int, f[7])
            ELBO[j], Best_ELBO[j] = parse_num.(f[8:9])
        end
    end
    DataFrame(; initial_density, best_iter, elbo, evaluations, iter, log_prob,
        dx, grad, alpha, alpha0, evals, ELBO, Best_ELBO)
end
