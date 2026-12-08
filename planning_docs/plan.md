# CmdstanJCompatibilityLayer: plan

**Goal.** Existing v10 code runs unchanged after replacing
`using StanSample` (or StanOptimize, StanVariational, StanPathfinder,
StanDiagnose, StanQuap, StanBase) with `using CmdstanJCompatibilityLayer`.
Every v10 function warns once (`Base.depwarn`) and names its CmdstanJ
replacement.

Decided 2026-12-08 (see CmdstanJ's `planning_docs/plan.md`, phase 5): one
separate package for all v10 packages, not part of CmdstanJ.

## Status

| Step | State |
|---|---|
| Package skeleton, depends on local CmdstanJ | ✅ done |
| Unchanged v10 scripts copied to `test/v10` (Stan.jl v10.9.0, `c800272`) | ✅ done, not run yet |
| Decide scope and approach (below) | **next** |
| Implement, group by group | open |
| Run `test/v10` and the notebooks against the layer | open |

## The v10 API to cover (37 names)

| v10 package | Name | CmdstanJ equivalent | Notes |
|---|---|---|---|
| StanBase | `CMDSTAN_HOME` | `cmdstan_home()` | a global in v10 |
| StanBase | `set_cmdstan_home!` | `set_cmdstan_home!` | same name; re-export |
| StanBase | `make_command` | (internal `make_command`) | |
| StanBase | `CmdStanModels` | — | v10 abstract model type |
| StanBase | `StanModelError` | `StanModelError` | re-export |
| StanSample | `SampleModel` | `StanModel` + `Sample(...)` | ~54 mutable fields; settings live on the model |
| StanSample | `stan_sample` | `stan(m, Sample(...); data, init, num_chains, …)` | must remember the result on the model |
| StanSample | `read_samples` | `draws`, `namedtuple`, `DataFrame`, `Chains`, … | 14 output formats, see below |
| StanSample | `read_summary`, `stan_summary` | `stan_summary` | v10 writes `<name>_summary.csv` |
| StanSample | `stan_generate_quantities` | `stan(m, GenerateQuantities(fitted_params = fit); data)` | v10 runs one chain per call |
| StanSample | `available_chains` | `fit.output_files` | |
| StanSample | `diagnose` | `sampler_diagnostics(fit; print = true)` | v10 printed `bin/diagnose`'s report |
| StanSample | `make_string`, `set_make_string` | `cpp_options` | |
| StanSample | `inferencedata` | `inferencedata` | same name; v10 takes a model |
| StanSample | `matrix` | — | KeyedArray helper (AxisKeys) |
| StanSample | `convert_a3d` | (format converters) | |
| StanOptimize | `OptimizeModel`, `stan_optimize`, `read_optimize` | `Optimize(...)`, `stan_variables(opt)` | |
| StanVariational | `VariationalModel`, `stan_variational`, `read_variational` | `Variational(...)`, `draws`, `variational_params` | |
| StanPathfinder | `PathfinderModel`, `stan_pathfinder`, `read_pathfinder` | `Pathfinder(...)`, `draws` | |
| StanPathfinder | `create_pathfinder_profile_df` | — | |
| StanDiagnose | `DiagnoseModel`, `stan_diagnose`, `read_diagnose` | `Diagnose(...)`, `table(d)` | |
| StanQuap | `stan_quap`, `QuapResult`, `sample` | `quap`, `QuapResult` | v10 returns `(qm, sm, optim)`; `QuapResult` has different fields (`distr` needs Distributions) |

### `read_samples` output formats (StanSample)

`:array`, `:dataframe`, `:dataframes`, `:nesteddataframe`, `:namedtuple`,
`:namedtuples`, `:permuted_namedtuples`, `:table`, `:tables`, `:mcmcchains`,
`:keyedarray`, `:dimarray`, `:dimarrays`, `:particles`.

CmdstanJ covers the first ten through its readers and extensions. Layouts
differ: CmdstanJ puts draws first (settled), v10's `:namedtuple` put
dimensions first, so the layer permutes (`permutedims(x, (2:ndims(x)..., 1))`)
to return v10's layout. `:keyedarray` (AxisKeys),
`:dimarray`/`:dimarrays` (DimensionalData) and `:particles`
(MonteCarloMeasurements) are not in CmdstanJ; here they would be package
extensions of this package.

## Open questions (to settle step by step)

1. **Scope.** All 37 names, or only what the teaching material actually uses?
   A scan of SR2StanPluto, ROSStanPluto, StatisticalRethinking and
   StanExampleNotebooks would show which names and formats matter.
2. **Fidelity.** Exact v10 behaviour (file names in `tmpdir`, result layouts,
   mutable model state), or "same calls, close enough results"? One known
   difference: CmdstanJ returns `Int` for variables declared `int`, v10
   returned `Float64`.
3. **Formats needing dropped packages** (`:keyedarray`, `:dimarray(s)`,
   `:particles`): extensions here, or unsupported with a clear error.
4. **`stan_quap`'s `distr`**: add a Distributions extension, or leave it out.
5. **Name clashes** with CmdstanJ when both are loaded (`stan_summary`,
   `inferencedata`, `QuapResult`, `set_cmdstan_home!`): extend CmdstanJ's
   functions with v10-style methods, or keep the v10 ones unexported.
6. **Registration and naming**: CmdstanJ will be registered as a new package
   (decided; Stan.jl stays at v10). Register this layer next to it, or keep
   it local?
