using StanVariational, StanDiagnose, StanSample, DataFrames, InferenceObjects, Serialization
include(joinpath(@__DIR__, "g5_model.jl"))
f = (; stan_variational, read_variational, stan_diagnose, read_diagnose, stan_sample,
    available_chains, stan_generate_quantities, diagnose, inferencedata,
    CMDSTAN_HOME = StanBase.CMDSTAN_HOME)
serialize(joinpath(@__DIR__, "v10_g5.jls"), g5_report(VariationalModel, DiagnoseModel, SampleModel, f))
