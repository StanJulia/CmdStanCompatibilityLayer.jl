using CmdStanJCompatibilityLayer, Distributions, DataFrames, Serialization
include(joinpath(@__DIR__, "quap_model.jl"))
serialize(joinpath(@__DIR__, "layer_quap.jls"), quap_report(stan_quap, sample, read_samples))
