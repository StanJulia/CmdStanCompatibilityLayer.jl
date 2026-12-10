using CmdStanJCompatibilityLayer, Test

@testset "CmdStanJCompatibilityLayer" begin
    @test isdefined(CmdStanJCompatibilityLayer, :CmdStanJ)
    @test isdefined(CmdStanJCompatibilityLayer, :stan)    # CmdStanJ is re-exported
    include("test_sample_model.jl")
    include("test_read_samples.jl")
    include("test_stan_quap.jl")
    include("test_optimize_pathfinder.jl")
    include("test_group5.jl")
    include("test_v10_names.jl")
end
