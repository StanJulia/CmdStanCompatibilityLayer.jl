using CmdstanJCompatibilityLayer, DataFrames, Serialization
include(joinpath(@__DIR__, "opt_pf_model.jl"))
serialize(joinpath(@__DIR__, "layer_opt_pf.jls"), opt_pf_report(OptimizeModel, PathfinderModel,
    stan_optimize, read_optimize, stan_pathfinder, read_pathfinder,
    create_pathfinder_profile_df, convert_a3d))
