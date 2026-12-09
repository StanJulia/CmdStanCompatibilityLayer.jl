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

"Include the v10 script at `path` in a fresh module, as `include` would."
function run_v10(path)
    path = abspath(path)
    mod = Module(Symbol(splitext(basename(path))[1]))
    Core.eval(mod, :(include(p) = Base.include($mod, p)))
    cd(dirname(path)) do
        include_string(mod, v10_source(path), path)
    end
    mod
end
