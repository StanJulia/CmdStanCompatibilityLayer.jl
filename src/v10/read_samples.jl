# v10's read_samples (StanSample), built on CmdStan.jl's draws of the last run.
#
# v10 read every format from one array a3d[draws, columns, chains] plus the
# CSV column names ("b.1", "M.1.2"). CmdStan.jl's `draws(fit)` and
# `column_names(fit)` give exactly that, so the converters below follow v10's
# own code to keep its shapes, names and element types.

"Formats `read_samples` supports, as in v10."
const V10_FORMATS = (:table, :tables, :array, :namedtuple, :namedtuples,
    :permuted_namedtuples, :dataframe, :dataframes, :nesteddataframe, :mcmcchains)

"v10 formats that need packages CmdStan.jl left out, with what to use instead."
const UNSUPPORTED_FORMATS = Dict(
    :particles => """
        read_samples(m, :particles) needed MonteCarloMeasurements, which CmdStan.jl does not
        use. Build Particles from CmdStan.jl draws instead, with MonteCarloMeasurements loaded:
            fit = m.fit                                  # or stan(model, Sample(); data)
            Particles(stan_variable(fit, :sigma))        # a scalar
            Particles(stan_variable(fit, :b))            # a vector: one Particles per element""",
    :keyedarray => """
        read_samples(m, :keyedarray) needed AxisKeys, which CmdStan.jl does not use.
        Use draws(m.fit) (draws × columns × chains) with column_names(m.fit),
        or stan_variables(m.fit; by_chain = true).""",
    :dimarray => """
        read_samples(m, :dimarray) needed DimensionalData, which CmdStan.jl does not use.
        Use draws(m.fit) with column_names(m.fit), or stan_variables(m.fit).""",
    :dimarrays => """
        read_samples(m, :dimarrays) needed DimensionalData, which CmdStan.jl does not use.
        Use draws(m.fit) with column_names(m.fit), or stan_variables(m.fit; by_chain = true).""",
)

is_internal(name) = length(name) > 2 && endswith(name, "__")

"""
    read_samples(m::SampleModel, output_format = :table;
                 include_internals = false, return_parameters = false,
                 chains = all, start = 1)

Deprecated v10 API: the draws of the last `stan_sample(m; …)` run in one of
v10's formats. `output_format` may also be given as a keyword
(`read_samples(m; output_format = :dataframe)`).

| Format | Result |
|---|---|
| `:table` (default) | `StanTable`, chains appended |
| `:tables` | `Vector` of `StanTable`, one per chain |
| `:array` | `Array{Float64,3}`: draws × columns × chains |
| `:dataframe` | `DataFrame`, chains appended, columns `"b.1"`, … |
| `:dataframes` | `Vector{DataFrame}`, one per chain |
| `:nesteddataframe` | `DataFrame`, one column per variable (`Vector`, `Matrix` cells) |
| `:namedtuple` | `NamedTuple`, dimensions first, chains appended: `b` is `(2, ndraws)` |
| `:namedtuples` | `NamedTuple`, dimensions first, then draws and chains: `(2, ndraws, nchains)` |
| `:permuted_namedtuples` | as `:namedtuples`, draws and chains first: `(ndraws, nchains, 2)` |
| `:mcmcchains` | `MCMCChains.Chains` (needs `using MCMCChains`) |

Values are `Float64`, also for variables declared `int`; `treedepth__` and
`n_leapfrog__` are `Int` and `divergent__` is `Bool` (with
`include_internals = true`). Saved warmup draws are included, as in v10;
`start` drops the first draws (e.g. `start = 1001` after 1000 warmup draws),
and `chains` selects chains (e.g. `chains = [2, 4]`).

`:particles`, `:keyedarray` and `:dimarray(s)` are not supported; the error
shows the CmdStan.jl way. Use instead: `stan_variables(fit)`, `draws(fit)`,
`DataFrame(fit)`, `Chains(fit)`.
"""
function read_samples(m::SampleModel, format::Symbol = :table;
        output_format::Symbol = format,
        include_internals::Bool = false,
        return_parameters::Bool = false,
        chains = nothing,
        start::Int = 1,
        return_internals::Bool = false,
        kwargs...)
    Base.depwarn("`read_samples(m, format)` is deprecated; use `stan_variables(fit)`, " *
        "`draws(fit)`, `DataFrame(fit)` or `Chains(fit)` on a CmdStan.jl result.", :read_samples)
    haskey(UNSUPPORTED_FORMATS, output_format) &&
        throw(ArgumentError(UNSUPPORTED_FORMATS[output_format]))
    output_format in V10_FORMATS || throw(ArgumentError(
        "unknown output_format :$output_format; supported: " * join(":" .* string.(V10_FORMATS), ", ")))

    a3d, cnames = v10_draws(m; include_internals)
    nch = size(a3d, 3)
    chains = chains === nothing ? (1:nch) : chains
    all(c -> 1 <= c <= nch, chains) || throw(ArgumentError(
        "chains = $chains, but the last run has $nch chain(s)"))
    a3d = a3d[start:end, :, chains]

    res = convert_v10(Val(output_format), a3d, cnames; return_internals)
    return_parameters ? (res, cnames) : res
end

# a3d[draws, columns, chains] and its column names, as v10's read_csv_files.
function v10_draws(m::SampleModel; include_internals = false)
    fit = m.fit
    fit === nothing && throw(ArgumentError(
        "SampleModel `$(m.name)` has no draws yet: run stan_sample(m; data) first"))
    warmup = fit.method.save_warmup === true      # v10 kept saved warmup draws
    a3d = draws(fit; warmup)
    cnames = String.(column_names(fit))
    include_internals && return (a3d, cnames)
    keep = findall(!is_internal, cnames)
    a3d[:, keep, :], cnames[keep]
end

"""
    convert_a3d(a3d, cnames, Val(format); start = 1)

Deprecated v10 API (StanSample): convert an array `a3d[draws, columns,
chains]` with column names `cnames`, e.g. from `read_pathfinder(m)`, to one
of `read_samples`'s formats: `convert_a3d(read_pathfinder(m)...,
Val(:dataframe))`. `start` drops the first draws. Use CmdStan.jl's
`DataFrame(fit)`, `stan_variables(fit)` or `Chains(fit)` on a result instead.
"""
function convert_a3d(a3d, cnames, ::Val{F}; start::Int = 1, return_internals::Bool = false,
        kwargs...) where {F}
    Base.depwarn("`convert_a3d(a3d, cnames, Val(format))` is deprecated; use " *
        "`DataFrame(fit)`, `stan_variables(fit)` or `Chains(fit)` on a CmdStan.jl result.",
        :convert_a3d)
    F isa Symbol && haskey(UNSUPPORTED_FORMATS, F) &&
        throw(ArgumentError(UNSUPPORTED_FORMATS[F]))
    F in V10_FORMATS || throw(ArgumentError(
        "unknown format $(repr(F)); supported: " * join(":" .* string.(V10_FORMATS), ", ")))
    convert_v10(Val(F), a3d[start:end, :, :], String.(cnames); return_internals)
end

# --- :array -----------------------------------------------------------------------------

convert_v10(::Val{:array}, a3d, cnames; kw...) = a3d

# --- :table, :tables --------------------------------------------------------------------

"""
    StanTable

v10's table type (`read_samples(m, :table)`): a Tables.jl column table of the
draws, with chains appended. `names(t)` gives the column names, and
`Tables.getcolumn(t, :theta)` (or `DataFrame(t)`) a column.
"""
struct StanTable{T<:AbstractMatrix} <: Tables.AbstractColumns
    names::Vector{Symbol}
    lookup::Dict{Symbol,Int}
    matrix::T
end

Tables.istable(::Type{<:StanTable}) = true
Base.names(t::StanTable) = getfield(t, :names)
table_matrix(t::StanTable) = getfield(t, :matrix)
table_lookup(t::StanTable) = getfield(t, :lookup)
Tables.schema(t::StanTable{T}) where {T} =
    Tables.Schema(names(t), fill(eltype(T), size(table_matrix(t), 2)))
Tables.columnaccess(::Type{<:StanTable}) = true
Tables.columns(t::StanTable) = t
Tables.getcolumn(t::StanTable, ::Type{T}, col::Int, nm::Symbol) where {T} = table_matrix(t)[:, col]
Tables.getcolumn(t::StanTable, nm::Symbol) = table_matrix(t)[:, table_lookup(t)[nm]]
Tables.getcolumn(t::StanTable, i::Int) = table_matrix(t)[:, i]
Tables.columnnames(t::StanTable) = names(t)

# v10's :table also drops `__` columns, even with include_internals = true,
# unless return_internals = true.
function stan_table(mat, cnames, return_internals)
    keep = return_internals ? collect(eachindex(cnames)) : findall(!is_internal, cnames)
    p = Symbol.(cnames[keep])
    StanTable(p, Dict(n => i for (i, n) in enumerate(p)), mat[:, keep])
end

convert_v10(::Val{:table}, a3d, cnames; return_internals = false, kw...) =
    stan_table(reduce(vcat, [a3d[:, :, c] for c in axes(a3d, 3)]), cnames, return_internals)
convert_v10(::Val{:tables}, a3d, cnames; return_internals = false, kw...) =
    [stan_table(a3d[:, :, c], cnames, return_internals) for c in axes(a3d, 3)]

# --- :dataframe, :dataframes, :nesteddataframe ------------------------------------------

function v10_internal_types!(df)
    for name in names(df)
        if name in ("treedepth__", "n_leapfrog__")
            df[!, name] = Int.(df[:, name])
        elseif name == "divergent__"
            df[!, name] = Bool.(df[:, name])
        end
    end
    df
end

function convert_v10(::Val{:dataframe}, a3d, cnames; kw...)
    df = reduce(vcat, [DataFrame(a3d[:, :, c], Symbol.(cnames)) for c in axes(a3d, 3)])
    # Complex values: "z.real" and "z.imag" become one Complex column "z".
    for re in [n for n in names(df) if endswith(n, ".real")]
        im = re[1:end-5] * ".imag"
        im in names(df) || continue
        df[!, re] = complex.(df[:, re], df[:, im])
        select!(df, Not(im))
        rename!(df, re => re[1:end-5])
    end
    v10_internal_types!(df)
end

convert_v10(::Val{:dataframes}, a3d, cnames; kw...) =
    [v10_internal_types!(DataFrame(a3d[:, :, c], Symbol.(cnames))) for c in axes(a3d, 3)]

# One column per variable; a cell holds one draw's value shaped as declared.
function convert_v10(::Val{:nesteddataframe}, a3d, cnames; kw...)
    flat = convert_v10(Val(:dataframe), a3d, cnames)
    res = DataFrame()
    cols = names(flat)
    for base in unique(base_name.(cols))
        group = [c for c in cols if base_name(c) == base]
        if length(group) == 1 && group[1] == base
            res[!, base] = flat[:, base]
        else
            dims = Tuple(index_parts(last(group)))
            mat = Matrix(flat[:, group])
            res[!, base] = [reshape(mat[i, :], dims...) for i in axes(mat, 1)]
        end
    end
    res
end

base_name(col::AbstractString) = String(split(col, ('.', ':'); limit = 2)[1])

# "M.2.3" -> [2, 3]. Tuples (":" in the name) have no such indices.
function index_parts(col::AbstractString)
    parts = split(col, '.')[2:end]
    idx = tryparse.(Int, parts)
    any(isnothing, idx) && throw(ArgumentError(
        "column $col: unexpected index; tuple variables are not supported in this " *
        "format, use stan_variables(m.fit) for them"))
    Int.(idx)
end

strip_complex(col) = endswith(col, ".real") || endswith(col, ".imag") ? col[1:end-5] : col

# --- :namedtuple, :namedtuples, :permuted_namedtuples -----------------------------------

# v10's extract: one array per variable, dimensions first, then draws and
# chains: scalars (draws, chains), `b.1…b.K` (K, draws, chains).
function v10_extract(a3d, cnames; permute_dims = false)
    ndraw, _, nch = size(a3d)
    groups = Dict{String,Vector{Int}}()
    order = String[]
    for (i, c) in enumerate(cnames)
        b = base_name(c)
        haskey(groups, b) || (groups[b] = Int[]; push!(order, b))
        push!(groups[b], i)
    end
    out = Pair{Symbol,Array}[]
    for b in order
        idx = groups[b]
        first_col = cnames[idx[1]]
        x = if length(idx) == 1 && first_col == b
            a3d[:, idx[1], :]
        elseif endswith(first_col, ".real")
            # Complex values: "z.real", "z.imag" (or "zv.1.real", …) pairs,
            # one Complex array (v10 failed on these).
            re = idx[1:2:end]
            ii = [index_parts(strip_complex(cnames[j])) for j in re]
            vals = [complex.(a3d[:, j, :], a3d[:, j + 1, :]) for j in re]
            if isempty(ii[1])
                vals[1]
            else
                dims = Tuple(maximum(reduce(hcat, ii); dims = 2))
                y = Array{ComplexF64}(undef, dims..., ndraw, nch)
                for (k, v) in enumerate(vals)
                    y[ii[k]..., :, :] = v
                end
                y
            end
        elseif occursin(':', first_col)
            # v10 flattened tuples into a (1, n, draws, chains) array.
            y = similar(a3d, 1, length(idx), ndraw, nch)
            for (k, j) in enumerate(idx)
                y[1, k, :, :] = a3d[:, j, :]
            end
            y
        else
            ii = [index_parts(cnames[j]) for j in idx]
            dims = Tuple(maximum(reduce(hcat, ii); dims = 2))
            y = similar(a3d, dims..., ndraw, nch)
            for (k, j) in enumerate(idx)
                y[ii[k]..., :, :] = a3d[:, j, :]
            end
            y
        end
        if permute_dims && ndims(x) > 2
            n = ndims(x)
            x = permutedims(x, (n - 1, n, 1:n-2...))
        end
        if b in ("treedepth__", "n_leapfrog__")
            x = Int.(x)
        elseif b == "divergent__"
            x = Bool.(x)
        end
        push!(out, Symbol(b) => x)
    end
    (; out...)
end

convert_v10(::Val{:namedtuples}, a3d, cnames; kw...) = v10_extract(a3d, cnames)
convert_v10(::Val{:permuted_namedtuples}, a3d, cnames; kw...) =
    v10_extract(a3d, cnames; permute_dims = true)

# Chains appended: (draws, chains) -> draws * chains; (dims..., draws, chains)
# -> (dims..., draws * chains).
function convert_v10(::Val{:namedtuple}, a3d, cnames; kw...)
    nt = v10_extract(a3d, cnames)
    map(nt) do x
        s = size(x)
        reshape(x, s[1:end-2]..., s[end-1] * s[end])
    end
end

# --- :mcmcchains (MCMCChainsExt) --------------------------------------------------------

function convert_v10(::Val{:mcmcchains}, a3d, cnames; kw...)
    Base.get_extension(@__MODULE__, :MCMCChainsExt) === nothing && throw(ArgumentError(
        "read_samples(m, :mcmcchains) needs MCMCChains: run `using MCMCChains` first"))
    v10_chains(a3d, cnames)
end

"Implemented by the MCMCChains extension (an extension may not overwrite a fallback)."
function v10_chains end

# --- v10's DataFrame helpers --------------------------------------------------------------

"""
    DataFrame(df::DataFrame, name::Union{Symbol,String})

v10 helper: the columns of `df` that belong to variable `name`
(`"log_lik.1"`, `"log_lik.2"`, …), e.g. `DataFrame(df, :log_lik)`.
"""
function DataFrames.DataFrame(df::DataFrame, sym::Union{Symbol,String})
    n = names(df)
    s = string(sym)
    sel = [c for c in n if length(c) > length(s) && startswith(c, s) && c[length(s)+1] in ('[', '.', '_')]
    isempty(sel) && error("$s not in $n")
    df[:, sel]
end
