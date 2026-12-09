# Group 7 acceptance: run every unchanged v10 script in ../v10 against the
# layer, each in its own Julia process (only `using StanSample` and the like
# are rewritten, by ../run_v10.jl). Writes one log per script to logs/ and a
# summary to results.md.
#
#   julia --project=test/acceptance test/acceptance/run_v10_scripts.jl [pattern]
#
# Run `julia --project=test/acceptance -e 'using Pkg; Pkg.instantiate()'` first.

const HERE = @__DIR__
const V10 = normpath(joinpath(HERE, "..", "v10"))
const RUNNER = normpath(joinpath(HERE, "..", "run_v10.jl"))
const LOGS = joinpath(HERE, "logs")
const PARALLEL = 4
const TIMEOUT = 900   # seconds per script

# Packages these scripts load that the acceptance environment leaves out:
# a script that needs one is reported as such, not as a layer failure.
const NOT_INSTALLED = ["GLMakie", "CompatHelperLocal"]

scripts = sort([relpath(joinpath(r, f), V10) for (r, _, fs) in walkdir(V10)
                for f in fs if endswith(f, ".jl") && f != "runtests.jl"])
isempty(ARGS) || filter!(s -> occursin(ARGS[1], s), scripts)
mkpath(LOGS)

logname(s) = joinpath(LOGS, replace(s, r"[/\\ ]" => "__") * ".log")

# Scripts left out, with the reason.
const SKIP = Dict(
    "Examples/RedCardsStudy/redcardstudy.jl" => "needs RedCardData.csv (32 MB), not copied to test/v10",
    "Examples/RedCardsStudy/timings.jl" => "a timing benchmark on RedCardData.csv (32 MB), not copied",
    "Examples/RedCardsStudy/timings_plot.jl" => "plots the results of timings.jl",
)

function run_script(s)
    haskey(SKIP, s) && return (:skipped, SKIP[s], 0.0)
    src = read(joinpath(V10, s), String)
    for p in NOT_INSTALLED
        occursin(Regex("^\\s*(using|import)[^\\n]*\\b$p\\b", "m"), src) &&
            return (:skipped, "needs $p (not in the acceptance environment)", 0.0)
    end
    code = "include($(repr(RUNNER))); run_v10($(repr(joinpath(V10, s))))"
    cmd = `$(Base.julia_cmd()) --project=$HERE --startup-file=no -e $code`
    t0 = time()
    log = logname(s)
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
    status = success(p) ? :pass : :fail
    m = match(r"(?m)^ERROR: (?:LoadError: )?(.*)$", out)
    tf = match(r"(?m)^(Test Failed at .*)$", out)
    msg = m !== nothing ? m[1] : tf !== nothing ? tf[1] : ""
    tf !== nothing && status == :pass && (status = :fail)
    (status, first(msg, 200), time() - t0)
end

results = Vector{Any}(undef, length(scripts))
asyncmap(eachindex(scripts); ntasks = PARALLEL) do i
    results[i] = run_script(scripts[i])
    println(rpad(string(results[i][1]), 8), scripts[i], "  ", results[i][2])
    flush(stdout)
end

open(joinpath(HERE, "results.md"), "w") do io
    counts = Dict(k => count(r -> r[1] == k, results) for k in (:pass, :fail, :timeout, :skipped))
    println(io, "# v10 scripts against the layer\n")
    println(io, "pass $(counts[:pass]), fail $(counts[:fail]), timeout $(counts[:timeout]), ",
        "skipped $(counts[:skipped]) of $(length(scripts))\n")
    println(io, "| Script | Result | Seconds | First error |\n|---|---|---|---|")
    for (s, (st, msg, t)) in zip(scripts, results)
        println(io, "| `", s, "` | ", st, " | ", round(Int, t), " | ", replace(msg, "|" => "\\|"), " |")
    end
end
println("\nSummary in ", joinpath(HERE, "results.md"))
