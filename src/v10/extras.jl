# The rest of v10's StanSample and StanBase names: stan_generate_quantities,
# available_chains, diagnose, inferencedata(model) and CMDSTAN_HOME.

"""
    CMDSTAN_HOME

Deprecated v10 API (StanBase): the CmdStan folder, as found when the layer
was loaded (`""` if none was set). Use `cmdstan_home()` instead: it also
follows a later `set_cmdstan_home!(path)`, which this global does not.
"""
CMDSTAN_HOME = ""

function init_cmdstan_home()
    global CMDSTAN_HOME = try
        cmdstan_home()
    catch
        ""
    end
end

"""
    available_chains(m::SampleModel) -> Dict

Deprecated v10 API: `Dict(:chain => [1, 2, …], :suffix => ["1", "2", …])`,
the chains of `m` as `stan_generate_quantities` takes them. Use
`fit.output_files` on a CmdStanJ result instead.
"""
function available_chains(m::SampleModel)
    Base.depwarn("`available_chains(m)` is deprecated; use `fit.output_files`.",
        :available_chains)
    n = m.fit === nothing ? m.num_chains : length(m.fit.output_files)
    Dict(:chain => collect(1:n), :suffix => AbstractString[string(i) for i in 1:n])
end

"""
    stan_generate_quantities(m::SampleModel, id = 1, chain = "1"; kwargs...) -> DataFrame

Deprecated v10 API: run the generated quantities block on the draws of
chain `chain` of the last `stan_sample(m; …)`, and return the generated
quantities as a `DataFrame` (one row per draw; `int` quantities are `Int`).
Each call gives new values. An `id` above `m.num_chains` or an unknown
`chain` returns `nothing` with a message, as in v10.

Use `stan(model, GenerateQuantities(fitted_params = fit); data)` instead,
which runs all chains at once.
"""
function stan_generate_quantities(m::SampleModel, id = 1, chain = "1"; kwargs...)
    Base.depwarn("`stan_generate_quantities(m, id, chain)` is deprecated; use " *
        "`stan(model, GenerateQuantities(fitted_params = fit); data)`.",
        :stan_generate_quantities)
    fit = m.fit
    fit === nothing && throw(ArgumentError(
        "SampleModel `$(m.name)` has no draws yet: run stan_sample(m; data) first"))
    if id > m.num_chains
        @info "Please select an id in $(1:m.num_chains)."
        return nothing
    end
    suffixes = string.(1:length(fit.output_files))
    if !(string(chain) in suffixes)
        @info "Chain $(chain) not in $(suffixes)"
        return nothing
    end
    c = parse(Int, string(chain))
    gq = stan(m.stanmodel, GenerateQuantities(fitted_params = [fit.output_files[c]]);
        data = fit.data_file)
    # v10 read CmdStan's output file, which holds only the generated quantities.
    header = first(l for l in eachline(gq.output_files[1]) if !startswith(l, '#'))
    t = table(gq)
    DataFrame([c => t[Symbol(c)] for c in split(strip(header), ',')])
end

"""
    diagnose(m::SampleModel)

Deprecated v10 API: print CmdStan's `bin/diagnose` report on the draws of
the last `stan_sample(m; …)`; returns `nothing`. Use
`sampler_diagnostics(fit; print = true)` instead, which also returns the
checks as values.
"""
function diagnose(m::SampleModel)
    Base.depwarn("`diagnose(m)` is deprecated; use `sampler_diagnostics(fit; print = true)`.",
        :diagnose)
    m.fit === nothing && throw(ArgumentError(
        "SampleModel `$(m.name)` has no draws yet: run stan_sample(m; data) first"))
    print(CmdStanJ.diagnose_report(m.fit))
    nothing
end

"""
    inferencedata(m::SampleModel; include_warmup = m.save_warmup,
                  log_likelihood_var, posterior_predictive_var, predictions_var,
                  kwargs...)

Deprecated v10 API: an `InferenceData` of the last `stan_sample(m; …)` run
(needs `using InferenceObjects`). Use `inferencedata(fit; …)` on the CmdStanJ
result instead; it takes the same keywords.
"""
function CmdStanJ.inferencedata(m::SampleModel; include_warmup::Bool = m.save_warmup, kwargs...)
    Base.depwarn("`inferencedata(m::SampleModel)` is deprecated; use `inferencedata(fit)`.",
        :inferencedata)
    m.fit === nothing && throw(ArgumentError(
        "SampleModel `$(m.name)` has no draws yet: run stan_sample(m; data) first"))
    Base.get_extension(CmdStanJ, :InferenceObjectsExt) === nothing && throw(ArgumentError(
        "inferencedata needs InferenceObjects: run `using InferenceObjects` first"))
    CmdStanJ.inferencedata(m.fit; include_warmup, kwargs...)
end
