# Shared by v10_opt_pf.jl and layer_opt_pf.jl: run the Optimize and
# Pathfinder trios and describe the results (types, sizes, names, rounded
# values), so the two can be compared as text.
const BERN = "
data { int<lower=1> N; array[N] int<lower=0,upper=1> y; }
parameters { real<lower=0,upper=1> theta; }
model { theta ~ beta(1,1); y ~ bernoulli(theta); }"
const BDATA = Dict("N" => 10, "y" => [0, 1, 0, 1, 0, 0, 0, 0, 0, 1])
const V10_EXTRA = (:stanmodel, :fits)

shape(x::AbstractArray) = (typeof(x), size(x))
shape(x) = typeof(x)
dfshape(df) = (size(df), names(df), eltype.(eachcol(df)))

function opt_pf_report(OM, PM, stan_optimize, read_optimize, stan_pathfinder,
        read_pathfinder, profile, convert_a3d)
    r = Dict{String,Any}()
    om = OM("bern_o", BERN)
    r["om fields"] = filter(f -> !(f in V10_EXTRA), fieldnames(typeof(om)))
    r["om settings"] = [getfield(om, f) for f in (:num_chains, :seed, :init_bound,
        :refresh, :algorithm, :init_alpha, :tol_obj, :tol_rel_obj, :tol_grad,
        :tol_rel_grad, :tol_param, :history_size, :iter, :save_iterations)]
    rc = stan_optimize(om; data = BDATA)
    r["om success"] = success(rc)
    optim, cnames = read_optimize(om)
    r["om optim type"] = typeof(optim)
    r["om optim keys"] = sort(string.(collect(keys(optim))))
    r["om optim key types"] = sort(string.(unique(typeof.(collect(keys(optim))))))
    r["om optim values"] = Dict(string(k) => shape(v) for (k, v) in optim)
    r["om theta"] = round.(optim["theta"]; digits = 3)
    r["om cnames"] = (typeof(cnames), cnames)
    rc = stan_optimize(om; data = BDATA, algorithm = :newton)
    optim, _ = read_optimize(om)
    r["om newton theta"] = round.(optim["theta"]; digits = 3)

    pm = PM("bern_p", BERN)
    r["pm fields"] = filter(f -> !(f in V10_EXTRA), fieldnames(typeof(pm)))
    r["pm settings"] = [getfield(pm, f) for f in (:num_chains, :init_alpha, :tol_obj,
        :tol_rel_obj, :tol_grad, :tol_rel_grad, :tol_param, :history_size,
        :num_psis_draws, :num_paths, :psis_resample, :calculate_lp,
        :save_single_paths, :max_lbfgs_iters, :num_draws, :num_elbo_draws, :init,
        :refresh, :sig_figs, :num_threads, :save_cmdstan_config)]
    r["pm seed"] = (typeof(pm.seed), length(pm.seed))
    rc = stan_pathfinder(pm; data = BDATA, seed = [123])
    r["pm rc"] = (length(rc), all(success.(rc)))
    a3d, cnames = read_pathfinder(pm)
    r["pm a3d"] = shape(a3d)
    r["pm cnames"] = (typeof(cnames), cnames)
    r["pm theta mean"] = round(sum(a3d[:, end, 1]) / size(a3d, 1); digits = 1)
    p = profile(pm)
    r["pm profile"] = (typeof(p), length(p), dfshape(p[1]))
    r["pm profile paths"] = p[1].best_iter .>= 1

    rc = stan_pathfinder(pm; data = BDATA, num_chains = 2, num_psis_draws = 3000,
        num_draws = 3000)
    r["pm2 rc"] = (length(rc), all(success.(rc)), length(pm.seed))
    dfa = convert_a3d(read_pathfinder(pm)..., Val(:dataframes))
    r["pm2 dataframes"] = (typeof(dfa), length(dfa), dfshape(dfa[1]))
    r["pm2 dataframe"] = dfshape(convert_a3d(read_pathfinder(pm)..., Val(:dataframe)))
    r["pm2 profile"] = length(profile(pm))

    # num_psis_draws < num_draws: v10 sized a3d by num_draws
    rc = stan_pathfinder(pm; data = BDATA, num_chains = 1, num_psis_draws = 500,
        num_draws = 1000)
    all(success.(rc))
    r["pm3 a3d"] = shape(read_pathfinder(pm)[1])
    r
end
