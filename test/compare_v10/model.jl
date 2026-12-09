const SRC = "
data { int N; }
parameters { real mu; vector[2] b; }
model { mu ~ normal(0, 1); b ~ normal(0, 1); }
generated quantities {
  int k = N;
  matrix[2, 3] M = [[1, 2, 3], [4, 5, 6]];
  array[3] real log_lik = {mu, mu, mu};
}
"
const DATA = Dict("N" => 3)
sig(x::AbstractArray) = (typeof(x), size(x))
sig(x::NamedTuple) = [(k, sig(v)) for (k, v) in pairs(x)] |> v -> sort(v; by = first)
sig(x::DataFrame) = (typeof(x), size(x), names(x), [string(eltype(c)) for c in eachcol(x)], x isa DataFrame && nrow(x) > 0 ? [string(typeof(c[1])) for c in eachcol(x)] : nothing)
sig(x::Vector{DataFrame}) = (length(x), sig(x[1]))
sig(x) = (string(typeof(x)), Tables.istable(x) ? (Tables.columnnames(Tables.columns(x)), length(Tables.getcolumn(Tables.columns(x), 1))) : size(x))
function report(rs, sm)
    out = Dict{String,Any}()
    for f in (:array, :table, :tables, :dataframe, :dataframes, :nesteddataframe, :namedtuple, :namedtuples, :permuted_namedtuples, :mcmcchains)
        out[string(f)] = try
            x = rs(sm, f)
            f === :mcmcchains ? (size(x), names(x, :parameters)) :
            f === :tables ? (length(x), sig(x[1])) : sig(x)
        catch e
            "ERROR " * sprint(showerror, e)[1:min(end, 80)]
        end
    end
    out["internals_df"] = sig(rs(sm, :dataframe; include_internals = true))
    out["internals_nts"] = sig(rs(sm, :namedtuples; include_internals = true))
    out
end
