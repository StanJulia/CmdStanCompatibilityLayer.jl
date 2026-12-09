using Serialization, DataFrames, MCMCChains, Tables
S = ARGS[2]
a = deserialize(joinpath(S, "v10.jls")); b = deserialize(joinpath(S, "layer.jls"))
norm(x) = replace(string(x), r"StanSample\.|CmdstanJCompatibilityLayer\." => "")
for k in sort(collect(keys(a)))
    sa, sb = norm(a[k]), norm(get(b, k, "MISSING"))
    println(sa == sb ? "SAME  " : "DIFF  ", k)
    sa == sb || (println("   v10:   ", sa); println("   layer: ", sb))
end
