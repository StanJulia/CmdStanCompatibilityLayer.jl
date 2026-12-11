"""
    CmdStanCompatibilityLayer

The StanJulia v10 API (StanBase, StanSample, StanOptimize, StanVariational,
StanPathfinder, StanDiagnose, StanQuap) re-implemented on top of CmdStan.jl,
so existing code can move to CmdStan.jl step by step.

Replace `using StanSample` (or any of the other v10 packages) with
`using CmdStanCompatibilityLayer`. Each v10 function warns once that it is
deprecated and names its CmdStan.jl replacement.

Coverage is tracked in `planning_docs/plan.md`.
"""
module CmdStanCompatibilityLayer

using Reexport
@reexport using CmdStan
using DataFrames: DataFrames, DataFrame, select!, rename!, Not
import Tables
import StatsBase
import Statistics
using Distributions: Normal, MvNormal
using LinearAlgebra: Symmetric, diag

include("v10/CmdStanModels.jl")
include("v10/SampleModel.jl")
include("v10/stan_sample.jl")
include("v10/read_samples.jl")
include("v10/summary.jl")
include("v10/stan_quap.jl")
include("v10/OptimizeModel.jl")
include("v10/PathfinderModel.jl")
include("v10/VariationalModel.jl")
include("v10/DiagnoseModel.jl")
include("v10/extras.jl")
include("v10/v10_names.jl")

__init__() = init_cmdstan_home()

export SampleModel, stan_sample, read_samples, read_summary, StanTable, describe,
    stan_quap, sample,
    OptimizeModel, stan_optimize, read_optimize,
    PathfinderModel, stan_pathfinder, read_pathfinder, create_pathfinder_profile_df,
    convert_a3d,
    VariationalModel, stan_variational, read_variational,
    DiagnoseModel, stan_diagnose,
    stan_generate_quantities, available_chains, diagnose, CMDSTAN_HOME,
    CmdStanModels, matrix, make_command, make_string, set_make_string,
    StanBase, StanSample, StanOptimize, StanVariational, StanPathfinder, StanDiagnose, StanQuap

end # module
