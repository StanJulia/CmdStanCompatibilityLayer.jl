# The remaining v10 names: small helpers that are kept, the names that are
# not supported (each with an error showing the CmdStan.jl way), and aliases
# for v10's module names (`StanSample.convert_a3d(…)`).

# --- kept ------------------------------------------------------------------------------

"""
    matrix(t::StanTable[, var])

Deprecated v10 API (StanSample): the draws of a `read_samples(m)` table as a
`Matrix`; with `var` (`:a`), only the columns of that variable (`"a.1"`,
`"a.2"`, …). Use `stan_variable(fit, :a)` instead.

v10's `matrix` methods for `KeyedArray` and `DimArray` are not supported,
like those formats.
"""
function matrix(t::StanTable)
    Base.depwarn("`matrix(table)` is deprecated; use `draws(fit)`.", :matrix)
    Matrix(table_matrix(t))
end

function matrix(t::StanTable, var::Union{Symbol,AbstractString})
    Base.depwarn("`matrix(table, var)` is deprecated; use `stan_variable(fit, var)`.", :matrix)
    n = string.(names(t))
    v = string(var)
    sel = [i for (i, s) in enumerate(n)
           if length(s) > length(v) && startswith(s, v) && s[length(v)+1] in ('[', '.')]
    isempty(sel) && error("$v not in $n")
    table_matrix(t)[:, sel]
end

matrix(x, args...) = throw(ArgumentError(
    "matrix(::$(typeof(x)), …) is not supported: v10's matrix worked on StanTable, " *
    "KeyedArray and DimArray results. Use stan_variable(fit, :name) on a CmdStan.jl result."))

"""
    make_command()

Deprecated v10 API (StanBase): the `make` program used to build models
(`"make"`, `"mingw32-make"` on Windows). CmdStan.jl builds models itself, in
`StanModel`.
"""
function make_command()
    Base.depwarn("`make_command()` is deprecated; CmdStan.jl builds models in `StanModel`.",
        :make_command)
    CmdStan.make_command()
end

"""
    par(cmds)

Deprecated v10 API (StanBase, internal): join commands so that `run` starts
them together. Kept for v10 code that reruns `m.cmds` itself:
`run(pipeline(par(sm.cmds), stdout = sm.log_file[1]))`. Use `stan` instead.
"""
par(cmds::AbstractVector{<:Base.AbstractCmd}) =
    length(cmds) == 1 ? cmds[1] : reduce(Base.AndCmds, cmds)
par(cmd::Base.AbstractCmd) = cmd

"""
    update_json_files(m, input, num_chains, part = "data")

Deprecated v10 API (StanBase, internal): write `input` (a `Dict` or
`NamedTuple`, or a vector with one per chain) to
`<output_base>_<part>_<i>.json` for each chain, as CmdStan reads it, and add
the files to `m.data_file` (or `m.init_file`). CmdStan.jl writes input files
itself in `stan`.
"""
function update_json_files(m, input, num_chains, part = "data")
    files = part == "data" ? m.data_file : m.init_file
    for i in 1:num_chains
        x = input isa AbstractVector ? input[min(i, length(input))] : input
        push!(files, CmdStan.write_input(x, m.output_base * "_$(part)_$i.json"))
    end
    files
end

"""
    extract(a3d, cnames; permute_dims = false) -> NamedTuple

Deprecated v10 API (StanSample, internal): group the columns of
`a3d[draws, columns, chains]` by variable, as `read_samples(m, :namedtuples)`.
Use `stan_variables(fit; by_chain = true)` instead.
"""
extract(a3d::AbstractArray{<:Real,3}, cnames::AbstractVector{<:AbstractString};
        permute_dims = false) = v10_extract(a3d, String.(cnames); permute_dims)

"""
    find_nested_columns(df::DataFrame) -> Vector{String}

Deprecated v10 API (StanSample, internal): the variables of a
`read_samples(m, :dataframe)` result with more than one column (`"b"` for
`"b.1"`, `"b.2"`).
"""
find_nested_columns(df::DataFrame) =
    unique([String(split(s, ['.', ':'])[1]) for s in names(df) if occursin(r"[.:]", s)])

"""
    select_nested_column(df::DataFrame, var) -> DataFrame

Deprecated v10 API (StanSample, internal): the columns of variable `var`
(`"b.1"`, `"b.2"`, …) of a `read_samples(m, :dataframe)` result.
"""
function select_nested_column(df::DataFrame, var::Union{Symbol,AbstractString})
    v = string(var)
    sel = [s for s in names(df) if (i = findfirst(c -> c in ('.', ':'), s)) !== nothing &&
           s[1:i-1] == v]
    isempty(sel) && @warn "$v not in $(names(df))"
    df[:, sel]
end

# --- not supported -----------------------------------------------------------------

"""
    make_string, set_make_string

v10 exported these names (StanSample) but never defined them. Build options
are `StanModel(name, code; cpp_options = Dict("STAN_THREADS" => true))` in
CmdStan.jl.
"""
function make_string(args...; kwargs...)
    throw(ArgumentError("make_string is not supported (v10 exported it but never defined it). " *
        "Set build options with StanModel(name, code; cpp_options = Dict(...))."))
end

@doc (@doc make_string)
function set_make_string(args...; kwargs...)
    throw(ArgumentError("set_make_string is not supported (v10 exported it but never defined it). " *
        "Set build options with StanModel(name, code; cpp_options = Dict(...))."))
end

# --- v10 module names ------------------------------------------------------------------

# v10 code also qualifies names with its package (`StanSample.convert_a3d`,
# `StanSample.read_summary`, `StanBase.update_json_files`). Each v10 package
# name is this module, so those calls work after replacing `using StanSample`.
const StanBase = @__MODULE__
const StanSample = @__MODULE__
const StanOptimize = @__MODULE__
const StanVariational = @__MODULE__
const StanPathfinder = @__MODULE__
const StanDiagnose = @__MODULE__
const StanQuap = @__MODULE__
