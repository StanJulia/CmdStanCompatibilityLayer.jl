using Serialization, DataFrames, Distributions
# Usage: julia compare_report.jl <dir> <name>, comparing v10_<name>.jls and layer_<name>.jls
S = ARGS[2]
a = deserialize(joinpath(S, "v10_$(ARGS[3]).jls")); b = deserialize(joinpath(S, "layer_$(ARGS[3]).jls"))
norm(x) = replace(string(x), r"StanSample\.|CmdStanJCompatibilityLayer\." => "")
for k in sort(collect(keys(a)))
    sa, sb = norm(a[k]), norm(get(b, k, "MISSING"))
    println(sa == sb ? "SAME  " : "DIFF  ", k)
    sa == sb || (println("   v10:   ", sa); println("   layer: ", sb))
end
