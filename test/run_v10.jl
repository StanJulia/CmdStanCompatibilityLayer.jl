# Run an unchanged Stan.jl v10 script against the layer: `using StanSample`
# (and the other v10 package names) become `using CmdstanJCompatibilityLayer`,
# nothing else changes.

const V10_PACKAGES = r"\b(StanSample|StanOptimize|StanVariational|StanPathfinder|StanDiagnose|StanQuap|StanBase)\b"

function v10_source(path)
    lines = map(eachline(path; keep = true)) do line
        occursin(r"^\s*(using|import)\b", line) ?
            replace(line, V10_PACKAGES => "CmdstanJCompatibilityLayer") : line
    end
    join(lines)
end

"""
    run_v10(path; context = :(using DataFrames, Test))

Include the v10 script at `path` in a fresh module, as `include` would, after
evaluating `context` there (what v10's runtests.jl had loaded).
"""
function run_v10(path; context = :(using DataFrames, Test))
    path = abspath(path)
    # Not the script's own name: inside a module that name is the module, so
    # `diagnose(sm)` in diagnose.jl would call the module.
    mod = Module(Symbol("v10script_", splitext(basename(path))[1]))
    Core.eval(mod, :(include(p) = Base.include($mod, p)))
    # v10's runtests.jl included every script in Main after
    # `using DataFrames, Test`, and some scripts rely on that.
    context === nothing || Core.eval(mod, context)
    cd(dirname(path)) do
        include_string(mod, v10_source(path), path)
    end
    mod
end
