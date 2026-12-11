"""
    CmdStanModels

Deprecated v10 API (StanBase): the abstract supertype of v10's models
(`SampleModel`, `OptimizeModel`, `VariationalModel`, `PathfinderModel`,
`DiagnoseModel`), so methods written for `m::CmdStanModels` still apply.
CmdStan.jl has one model type, `StanModel`, and the method is an argument of
`stan`.
"""
abstract type CmdStanModels end
