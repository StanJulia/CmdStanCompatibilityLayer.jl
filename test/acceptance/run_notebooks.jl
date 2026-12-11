# Group 7 acceptance: run the Pluto notebooks of a teaching repo (e.g.
# SR2StanPluto) against the layer, each as a script in its own process.
#
#   julia run_notebooks.jl ~/.julia/dev/SR2StanPluto notebooks/SR2 [pattern]
#
# The environment is the repo's own Project.toml and Manifest.toml (copied to
# envs/<repo>), with the v10 packages removed and the layer and CmdStan.jl
# added. In each notebook only the `using`/`import` lines of v10 packages are
# rewritten (by ../run_v10.jl), and the notebook's own `Pkg.activate(...)` /
# `Pkg.instantiate()` are dropped so it runs in that environment.
# Logs go to logs/<repo>/, a summary to results_<repo>.md.

using Pkg

const HERE = @__DIR__
const RUNNER = normpath(joinpath(HERE, "..", "run_v10.jl"))
const LAYER = normpath(joinpath(HERE, "..", ".."))
const CMDSTAN_JL = normpath(joinpath(LAYER, "..", "CmdStan"))
const V10_PKGS = ["StanSample", "StanQuap", "StanOptimize", "StanPathfinder",
    "StanVariational", "StanDiagnose", "StanBase"]
const PARALLEL = 3
const TIMEOUT = 1800

repo = abspath(expanduser(ARGS[1]))
nbdir = joinpath(repo, ARGS[2])
pattern = length(ARGS) > 2 ? ARGS[3] : ""
name = basename(rstrip(repo, '/'))
env = joinpath(HERE, "envs", name)
logs = joinpath(HERE, "logs", name)
mkpath(env); mkpath(logs)

if !isfile(joinpath(env, "Project.toml"))
    for f in ("Project.toml", "Manifest.toml")
        isfile(joinpath(repo, f)) && cp(joinpath(repo, f), joinpath(env, f); force = true)
    end
    Pkg.activate(env)
    present = filter(p -> haskey(Pkg.project().dependencies, p), V10_PKGS)
    isempty(present) || Pkg.rm(present)
    Pkg.develop([PackageSpec(path = CMDSTAN_JL), PackageSpec(path = LAYER)])
    Pkg.instantiate()
    Pkg.precompile()
end

notebooks = sort(filter(f -> endswith(f, ".jl") && occursin(pattern, f), readdir(nbdir)))

const DRIVER = """
include($(repr(RUNNER)))
# Drop the notebook's own environment handling; keep everything else.
const PKG_LINE = r"^\\s*Pkg\\.(activate|instantiate)\\(.*\\)\\s*\$"
function notebook_source(path)
    src = v10_source(path)
    join([occursin(PKG_LINE, l) ? "# (acceptance) " * l : l
          for l in split(src, '\\n')], '\\n')
end
function run_notebook(path)
    mod = Module(:Notebook)
    Core.eval(mod, :(include(p) = Base.include(\$mod, p)))
    cd(dirname(path)) do
        include_string(mod, notebook_source(path), path)
    end
end
"""

function run_one(nb)
    path = joinpath(nbdir, nb)
    log = joinpath(logs, replace(nb, " " => "_") * ".log")
    code = DRIVER * "\nrun_notebook($(repr(path)))\nprintln(\"NOTEBOOK DONE\")"
    cmd = `$(Base.julia_cmd()) --project=$env --startup-file=no -e $code`
    t0 = time()
    io = open(log, "w")      # one handle for stdout and stderr, so neither overwrites the other
    p = run(pipeline(ignorestatus(cmd); stdout = io, stderr = io); wait = false)
    while process_running(p) && time() - t0 < TIMEOUT
        sleep(1)
    end
    timed_out = process_running(p)
    timed_out && (kill(p); wait(p))
    close(io)
    timed_out && return (:timeout, "over $(TIMEOUT)s", time() - t0)
    out = read(log, String)
    m = match(r"(?m)^ERROR: (?:LoadError: )?(.*)$", out)
    ok = success(p) && occursin("NOTEBOOK DONE", out)
    (ok ? :pass : :fail, m === nothing ? "" : first(m[1], 200), time() - t0)
end

results = Vector{Any}(undef, length(notebooks))
asyncmap(eachindex(notebooks); ntasks = PARALLEL) do i
    results[i] = run_one(notebooks[i])
    println(rpad(string(results[i][1]), 8), notebooks[i], "  ", results[i][2]); flush(stdout)
end

open(joinpath(HERE, "results_$name.md"), "w") do io
    np = count(r -> r[1] == :pass, results)
    println(io, "# $name notebooks against the layer\n\npass $np of $(length(results))\n")
    println(io, "| Notebook | Result | Seconds | First error |\n|---|---|---|---|")
    for (nb, (st, msg, t)) in zip(notebooks, results)
        println(io, "| `", nb, "` | ", st, " | ", round(Int, t), " | ", replace(msg, "|" => "\\|"), " |")
    end
end
