using Serialization, DataFrames, Distributions
S = ARGS[2]
a = deserialize(joinpath(S, "v10_quap.jls")); b = deserialize(joinpath(S, "layer_quap.jls"))
norm(x) = replace(string(x), r"StanSample\.|CmdstanJCompatibilityLayer\." => "")
for k in sort(collect(keys(a)))
    sa, sb = norm(a[k]), norm(get(b, k, "MISSING"))
    println(sa == sb ? "SAME  " : "DIFF  ", k)
    sa == sb || (println("   v10:   ", sa); println("   layer: ", sb))
end
