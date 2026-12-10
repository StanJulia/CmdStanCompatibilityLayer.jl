#!/bin/sh
# Compare read_samples/read_summary/describe (StanSample) and stan_quap
# (StanQuap) of real v10 with the
# layer, on the same model. Needs ~/.julia/dev/StanSample and StanBase.
# Not part of Pkg.test. Usage: sh test/compare_v10/run.sh
set -e
D=$(cd "$(dirname "$0")" && pwd)
DEV=$(cd "$D/../../.." && pwd)
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); Pkg.develop(path=\"$DEV/StanSample\"); Pkg.develop(path=\"$DEV/StanBase\"); Pkg.add([\"DataFrames\",\"Tables\",\"MCMCChains\"]); include(\"$D/v10.jl\")"
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); Pkg.develop(path=\"$DEV/CmdStanJCompatibilityLayer\"); Pkg.develop(path=\"$DEV/CmdStanJ\"); Pkg.add([\"DataFrames\",\"Tables\",\"MCMCChains\"]); include(\"$D/layer.jl\")"
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); Pkg.develop(path=\"$DEV/StanSample\"); Pkg.develop(path=\"$DEV/StanBase\"); Pkg.develop(path=\"$DEV/CmdStanJCompatibilityLayer\"); Pkg.develop(path=\"$DEV/CmdStanJ\"); Pkg.add([\"DataFrames\",\"Tables\",\"MCMCChains\"]); import StanSample, CmdStanJCompatibilityLayer; include(\"$D/compare.jl\")" "$D/compare.jl" "$D" 2>&1 | grep -E "^(SAME|DIFF|   )"

# stan_quap against StanQuap (needs StanQuap, StanOptimize, StanSample, StanBase)
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); for p in (\"StanQuap\",\"StanSample\",\"StanOptimize\",\"StanBase\"); Pkg.develop(path=\"$DEV/\$p\"); end; Pkg.add([\"DataFrames\",\"Distributions\"]); include(\"$D/v10_quap.jl\")"
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); Pkg.develop(path=\"$DEV/CmdStanJCompatibilityLayer\"); Pkg.develop(path=\"$DEV/CmdStanJ\"); Pkg.add([\"DataFrames\",\"Distributions\"]); include(\"$D/layer_quap.jl\")"
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); Pkg.add([\"DataFrames\",\"Distributions\"]); include(\"$D/compare_report.jl\")" "$D/compare_report.jl" "$D" quap 2>&1 | grep -E "^(SAME|DIFF|   )"

# Optimize and Pathfinder trios against StanOptimize and StanPathfinder
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); for p in (\"StanOptimize\",\"StanPathfinder\",\"StanSample\",\"StanBase\"); Pkg.develop(path=\"$DEV/\$p\"); end; Pkg.add(\"DataFrames\"); include(\"$D/v10_opt_pf.jl\")"
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); Pkg.develop(path=\"$DEV/CmdStanJCompatibilityLayer\"); Pkg.develop(path=\"$DEV/CmdStanJ\"); Pkg.add(\"DataFrames\"); include(\"$D/layer_opt_pf.jl\")"
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); Pkg.add([\"DataFrames\",\"Distributions\"]); include(\"$D/compare_report.jl\")" "$D/compare_report.jl" "$D" opt_pf 2>&1 | grep -E "^(SAME|DIFF|   )"

# Group 5 against StanVariational, StanDiagnose and StanSample
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); for p in (\"StanVariational\",\"StanDiagnose\",\"StanSample\",\"StanBase\"); Pkg.develop(path=\"$DEV/\$p\"); end; Pkg.add([\"DataFrames\",\"InferenceObjects\"]); include(\"$D/v10_g5.jl\")"
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); Pkg.develop(path=\"$DEV/CmdStanJCompatibilityLayer\"); Pkg.develop(path=\"$DEV/CmdStanJ\"); Pkg.add([\"DataFrames\",\"InferenceObjects\"]); include(\"$D/layer_g5.jl\")"
julia --startup-file=no -e "using Pkg; Pkg.activate(temp=true); Pkg.add([\"DataFrames\",\"Distributions\",\"InferenceObjects\"]); include(\"$D/compare_report.jl\")" "$D/compare_report.jl" "$D" g5 2>&1 | grep -E "^(SAME|DIFF|   )"
