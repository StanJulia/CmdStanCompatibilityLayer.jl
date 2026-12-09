using CmdstanJCompatibilityLayer, Test

@testset "CmdstanJCompatibilityLayer" begin
    @test isdefined(CmdstanJCompatibilityLayer, :CmdstanJ)
    @test isdefined(CmdstanJCompatibilityLayer, :stan)    # CmdstanJ is re-exported
    include("test_sample_model.jl")
    include("test_read_samples.jl")
end
