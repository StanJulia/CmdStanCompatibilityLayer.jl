# v10's stansummary functions (StanSample): read_summary, stan_summary,
# describe, and the `df["param", "stat"]` lookup.

"""
    read_summary(m::SampleModel, printsummary = false) -> DataFrame

Deprecated v10 API: CmdStan's `stansummary` of the last run as a `DataFrame`,
with v10's column names: `parameters` (Symbols), `mean`, `mcse`, `std`,
`mad`, `5%`, `50%`, `95%`, `ess_bulk`, `ess_tail`, `ess_bulk/s`, `r_hat`,
and `ess` (the same as `ess_bulk`, for code written for older CmdStan).
`printsummary = true` also prints `stansummary`'s report. Use
`stan_summary(fit)` instead.

Columns are mapped by name. v10 renamed them by position, which on
CmdStan ≥ 2.36 labeled the 95% column `ess`; that is not reproduced: `ess`
is the effective sample size, as its name says, in the last column.
"""
function read_summary(m::SampleModel, printsummary::Bool = false)
    Base.depwarn("`read_summary(m)` is deprecated; use `stan_summary(fit)`.", :read_summary)
    v10_summary(m; print = printsummary)
end

function v10_summary(m::SampleModel; print::Bool = false)
    m.fit === nothing && throw(ArgumentError(
        "SampleModel `$(m.name)` has no draws yet: run stan_sample(m; data) first"))
    s = stan_summary(m.fit; print)
    df = DataFrame(s)
    rename!(df, [n == "name" ? "parameters" : n == "StdDev" ? "std" : lowercase(n) for n in names(df)])
    df[!, :parameters] = Symbol.(df[!, :parameters])
    # Scripts written for CmdStan < 2.36 read `ess`, the effective sample
    # size. v10 put that name on the 95% column (stansummary's columns
    # changed); here `ess` is added at the end as the bulk ESS, so column
    # positions stay v10's.
    "ess_bulk" in names(df) && !("ess" in names(df)) && (df[!, :ess] = df[!, :ess_bulk])
    df
end

"""
    stan_summary(m::SampleModel, printsummary = false)

Deprecated v10 API: run `stansummary` on the last run, printing its report
when `printsummary = true`. Returns `nothing`, as in v10; `read_summary(m)`
gives the table. Use `stan_summary(fit; print = true)` instead.
"""
function CmdstanJ.stan_summary(m::SampleModel, printsummary::Bool = false)
    Base.depwarn("`stan_summary(m)` is deprecated; use `stan_summary(fit; print = true)`.",
        :stan_summary)
    v10_summary(m; print = printsummary)
    nothing
end

"""
    describe(m::SampleModel; showall = false) -> DataFrame
    describe(m::SampleModel, params; round_estimates = true, digits = 2) -> DataFrame

Deprecated v10 API: the `stansummary` table of the last run, with
`parameters` as Strings. Without `params` the sampler rows (`lp__`,
`accept_stat__`, …) are left out unless `showall = true`. With `params` (a
`Vector` of Strings or Symbols), only those rows, in that order, rounded to
`digits`. Use `stan_summary(fit)` instead.

v10 rounded to 2 digits whatever `digits` said; here `digits` is used, with 2
as its default.
"""
function DataFrames.describe(m::SampleModel; showall::Bool = false)
    Base.depwarn("`describe(m)` is deprecated; use `stan_summary(fit)`.", :describe)
    sdf = v10_summary(m)
    sdf.parameters = String.(sdf.parameters)
    showall ? sdf : sdf[.!is_internal.(sdf.parameters), :]
end

function DataFrames.describe(m::SampleModel, params; round_estimates::Bool = true, digits::Int = 2)
    Base.depwarn("`describe(m, params)` is deprecated; use `stan_summary(fit)`.", :describe)
    if !(params isa Union{Vector{String},Vector{Symbol}})
        @warn "Parameter vector is not a Vector of Strings or Symbols."
        return nothing
    end
    sdf = v10_summary(m)
    sdf.parameters = String.(sdf.parameters)
    dfnew = reduce(vcat, [sdf[sdf.parameters .== p, :] for p in String.(params)])
    if round_estimates
        for col in names(dfnew)
            col == "parameters" || (dfnew[!, col] = round.(dfnew[:, col]; digits))
        end
    end
    dfnew
end

"""
    df[param, stat]

v10 helper for summary tables: the value of statistic `stat` (e.g. `"mean"`)
for the row whose `parameters` is `param` (e.g. `"sigma[1]"`), as in
`describe(m)["sigma", "mean"]`. Warns and returns `nothing` when either is
missing.
"""
function Base.getindex(df::DataFrame, r::Union{Symbol,String}, c::Union{Symbol,String})
    colstrings = names(df)
    if !("parameters" in colstrings)
        @warn "DataFrame `df` does not have a column named `parameters`."
        return nothing
    end
    rs, cs = String(r), String(c)
    params = String.(df.parameters)
    if !(rs in params)
        @warn "Parameter `$(r)` is not in $(df.parameters)."
        return nothing
    end
    if !(cs in colstrings)
        @warn "Statistic `$(c)` is not in $(colstrings)."
        return nothing
    end
    df[findfirst(==(rs), params), cs]
end
