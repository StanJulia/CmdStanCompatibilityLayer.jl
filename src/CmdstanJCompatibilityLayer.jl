"""
    CmdstanJCompatibilityLayer

The StanJulia v10 API (StanBase, StanSample, StanOptimize, StanVariational,
StanPathfinder, StanDiagnose, StanQuap) re-implemented on top of CmdstanJ,
so existing code can move to CmdstanJ step by step.

Replace `using StanSample` (or any of the other v10 packages) with
`using CmdstanJCompatibilityLayer`. Each v10 function warns once that it is
deprecated and names its CmdstanJ replacement.

Coverage is tracked in `planning_docs/plan.md`.
"""
module CmdstanJCompatibilityLayer

using Reexport
@reexport using CmdstanJ
using DataFrames: DataFrames, DataFrame, select!, rename!, Not
import Tables
import StatsBase
import Statistics
using Distributions: Normal, MvNormal
using LinearAlgebra: Symmetric, diag

include("v10/SampleModel.jl")
include("v10/stan_sample.jl")
include("v10/read_samples.jl")
include("v10/summary.jl")
include("v10/stan_quap.jl")
include("v10/OptimizeModel.jl")
include("v10/PathfinderModel.jl")

export SampleModel, stan_sample, read_samples, read_summary, StanTable, describe,
    stan_quap, sample,
    OptimizeModel, stan_optimize, read_optimize,
    PathfinderModel, stan_pathfinder, read_pathfinder, create_pathfinder_profile_df,
    convert_a3d

end # module
