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

include("v10/SampleModel.jl")
include("v10/stan_sample.jl")

export SampleModel, stan_sample

end # module
