# CmdStanCompatibilityLayer: plan

**Goal.** Existing v10 code runs unchanged after replacing
`using StanSample` (or StanOptimize, StanVariational, StanPathfinder,
StanDiagnose, StanQuap, StanBase) with `using CmdStanCompatibilityLayer`.
Every v10 function emits a `Base.depwarn` (shown when deprecation warnings
are on) naming its CmdStan.jl replacement.

Decided 2026-12-08 (see CmdStan.jl's `planning_docs/plan.md`, phase 5): one
separate package for all v10 packages, not part of CmdStan.jl.

## Status

| Step | State |
|---|---|
| Package skeleton, depends on local CmdStan.jl | ✅ done |
| Unchanged v10 scripts copied to `test/v10` (Stan.jl v10.9.0, `c800272`) | ✅ done, run in group 7 |
| Usage scan of the teaching repos | ✅ done (below) |
| Decide scope (below) | ✅ done |
| Settle the open questions | ✅ done |
| Implement, group by group (below) | **in progress** |
| Run `test/v10` and the notebooks against the layer | ✅ done 2026-12-09 (group 7) |

## Implementation groups

| # | Group | State |
|---|---|---|
| 1 | Core sampling: `SampleModel`, `stan_sample`, `success(rc)`, the `test/v10` runner | ✅ done 2026-12-09 |
| 2 | Reading results: `read_samples` (in-scope formats), `read_summary`, `stan_summary`, `describe`, the `getindex` method | ✅ done 2026-12-09 |
| 3 | `stan_quap` (`(qm, sm, om)`, `distr`) | ✅ done 2026-12-09 |
| 4 | Optimize and Pathfinder trios, `convert_a3d`, `create_pathfinder_profile_df` | ✅ done 2026-12-09 |
| 5 | Other Tier 2 names: Variational, Diagnose, `stan_generate_quantities`, `diagnose`, `inferencedata(model)`, `available_chains`, `CMDSTAN_HOME`, `set_cmdstan_home!` | ✅ done 2026-12-09 |
| 6 | Unsupported names, each with an error naming the CmdStan.jl way | ✅ done 2026-12-09 |
| 7 | Acceptance: all of `test/v10` and the original SR2StanPluto notebooks | ✅ done 2026-12-09 |

Group 1 notes:
* `SampleModel` has all of v10's fields (same names and order) plus two of
  its own: `stanmodel` (the CmdStan.jl `StanModel`) and `fit` (the last
  `StanResult`). The constructor compiles, as in v10; `tmpdir` is passed to
  `StanModel`, so `tmpdir`, `output_base`, `exec_path`, `sample_file`,
  `log_file` and `cmds` point to real files.
* `stan_sample` stores each v10 keyword on the model, then passes every
  setting that differs from v10's default to `Sample(...)`,
  `OutputSettings(...)` and `stan`. So settings persist between calls. v10
  itself kept them on the model but only passed the keywords of the current
  call to CmdStan (except chain counts); the layer follows the settled
  fidelity rule instead.
* `stan_sample` returns the `StanResult`: CmdStan.jl already defines
  `success(::StanResult)`, so no wrapper type is needed. A failed run throws.
* If code points `sm.tmpdir` elsewhere (v10's `bernoulli2.jl` does this on a
  `deepcopy`), the next run uses a `StanModel` in that folder.
* Per-chain data (a vector of data sets): equal sets run as one; a length
  that differs from `num_chains` uses the first element (v10's rule);
  different sets throw an `ArgumentError`. Per-chain inits are passed on.
  `test/v10/test/Examples-Test-Cases/MatrixInput/input_array.jl` relies on
  different per-chain data and fails on this until decided otherwise.
* `test/run_v10.jl` runs a v10 script with only its `using`/`import` lines
  rewritten to `CmdStanCompatibilityLayer`.

Group 2 notes:
* `read_samples` builds every format from CmdStan.jl's `draws(fit; warmup)`
  and `column_names(fit)`, the same draws × columns × chains array v10 read
  itself, following v10's converters: `:table`/`:tables` (a `StanTable`
  type, Tables.jl), `:array`, `:dataframe`/`:dataframes`,
  `:nesteddataframe`, `:namedtuple`/`:namedtuples`/`:permuted_namedtuples`,
  `:mcmcchains` (an MCMCChains extension of this layer). `output_format`
  also works as a keyword; `include_internals`, `return_parameters`,
  `chains`, `start` and `:table`'s `return_internals` as in v10. Saved
  warmup draws are included, as in v10.
* `:particles`, `:keyedarray`, `:dimarray(s)` throw an `ArgumentError`
  showing the CmdStan.jl way (group 6's errors, done here for these formats).
* Better than v10, on purpose: complex variables work in the NamedTuple
  formats, and `:namedtuple` works for matrices (v10 threw
  `DimensionMismatch`). Field order follows the CSV (v10's was a `Dict`'s).
* `read_summary(m)`, `stan_summary(m, print)` (a method of CmdStan.jl's
  `stan_summary`, returns `nothing`), `describe(m; showall)`,
  `describe(m, params; digits = 2)` (v10 always rounded to 2, ignoring
  `digits`), `df["param", "stat"]` (also with Symbols), and v10's
  `DataFrame(df, :log_lik)` block helper (used in 3 notebook files; not in
  the name list above). The summary is recomputed from the last run each
  call; v10 cached `<name>_summary.csv` and could show a stale one.
* New dependencies: DataFrames, Tables; MCMCChains as a weak dependency.
* Checked against real v10 (StanSample 7.12) on one model with
  `test/compare_v10/run.sh`: the same container types, sizes, column names
  and element types for every format, internals variants and
  `describe(m, params)`. Differences: the summary's `95%` column (the
  documented exception) and `:namedtuple` on a matrix (v10 errored).
* Found on the way, fixed in CmdStan.jl (`7236a83`): `stan_summary` cut quoted
  matrix names (`"M[1,2]"`) and shifted their values one column.

Group 3 notes:
* `stan_quap(name, model; data, init, kwargs...)` follows v10's recipe, not
  CmdStan.jl's `quap` (Optimize + Laplace): 4 optimizations (async CmdStan.jl
  runs), then `stan_sample` on a `SampleModel` in the same `tmpdir`; `vcov`
  is the covariance of the draws about the first optimum, over the program's
  `parameters` (from `stanc --info`; v10 parsed the source with a regex).
  Notebooks use all three results: `sm` with `read_samples`, `om.optim`
  (a `Dict{Any,Any}` of 4-value vectors, as v10) and `qm`.
* `qm` is a private `V10QuapResult <: StatsBase.StatisticalModel` with v10's
  fields `coef`, `vcov`, `converged`, `distr` (`Normal`/`MvNormal`),
  `params`. `sample(qm; nsamples = 4000)` and `sample(qm, count)` are methods
  of `StatsBase.sample`, exported as v10 did.
* Differences from v10, on purpose and documented:
  * `converged` compares each optimum with the first (rtol 0.001, atol 1e-8);
    v10's check called an optimum of exactly 0 not converged.
  * `sample(qm)` draws with `rand(qm.distr, n)`; v10 used
    MonteCarloMeasurements' systematic `Particles`.
  * `sample(qm, count)` uses standard deviations; v10 passed variances (and
    iterated the whole `Diagonal`).
  * Failures still return v10's `nothing`s, but with a warning saying why;
    CmdStan.jl's data check (an `ArgumentError` before CmdStan starts) counts as
    an optimization failure. With `seed`, the optimizations use `seed + i - 1`.
* New dependencies: Distributions, StatsBase, Statistics, LinearAlgebra.
* Checked against real v10 (StanQuap) with `test/compare_v10/run.sh` on a
  one-parameter and a four-parameter model: the same result types, fields,
  coef names and values, `distr` types and means, `params`, `optim` keys and
  `cnames`, `sample(qm)` shape and `sm` draws. Differences: `converged` on
  the model with an exactly-0 optimum (the fix above) and `vcov`
  off-diagonals at MCMC noise level.

Group 4 notes:
* `OptimizeModel` and `PathfinderModel` have v10's fields (names, order,
  defaults) plus `stanmodel` and `fits` (the CmdStan.jl results of the last
  run). Keywords are stored on the model as for `SampleModel` (shared
  `store_keywords!`).
* `stan_optimize` runs `num_chains` (4) optimizations, async, as v10 ran 4
  processes; with `seed` they use `seed + i - 1` (v10: one seed, chain `id`
  1–4). It passes the settings v10 passed for the algorithm (no BFGS
  tolerances for Newton), plus `iter`/`save_iterations` when set (v10 passed
  them for Newton only). It returns a private `V10Runs`, so `success(rc)`
  works; a failed run throws (v10's `run` threw too).
* `read_optimize` gives v10's `(Dict{Any,Any}, cnames)`: one value per
  optimization for each column (all rows with `save_iterations`), plus
  `:stan_version`. Keys are `String`s (v10: `SubString`s; lookups are the
  same). CmdStan ≥ 2.40 adds a `converged__` column; v10 gets it too.
* `stan_pathfinder` runs `num_chains` (1) Pathfinder runs and passes all of
  v10's settings, as v10 did: several differ from CmdStan's defaults
  (`num_draws` and `num_psis_draws` 2000, `tol_rel_obj` 1000,
  `save_cmdstan_config`). v10's seed rules are kept (an `Int` for all runs,
  a vector per run, new random seeds when `num_chains` changes). It returns
  a `Vector{StanResult}`, so `all(success.(rc))` works; v10 returned the
  commands, which only ran inside that `success.(rc)`.
* `read_pathfinder` gives `(a3d, cnames)`; `create_pathfinder_profile_df`
  parses each run's CmdStan log with regular expressions (v10 used fixed
  character offsets) into v10's 13-column `DataFrame` per run.
* `convert_a3d(a3d, cnames, Val(format); start)` uses `read_samples`'s
  converters, so all its formats (and its errors for the unsupported ones)
  apply. The notebooks call it as `StanSample.convert_a3d`; see group 7.
* Checked against real v10 (StanOptimize 4.6.1, StanPathfinder 1.1.2) with
  `test/compare_v10/run.sh`: the same fields, default settings, result
  types, `optim` keys and value shapes, optimum, `cnames`, `a3d` shape,
  profile `DataFrame`s and `convert_a3d` results. Differences:
  * with `num_psis_draws < num_draws`, v10 sized `a3d` by `num_draws`
    (zero rows at the end); the layer returns the draws CmdStan wrote;
  * the `optim` key types above.
* v10 bug found on the way, not reproduced: a second `stan_pathfinder` call
  on the same model with more chains wrote chain 2 over chain 1's file
  (`m.file` was appended to on every call), so `read_pathfinder` gave zeros
  for chain 2.
* CmdStan 2.40's Newton optimizer fails on a bounded parameter (theta = 0.5,
  `lp__` = -1e100) with return code 0, in v10 and CmdStan.jl alike. Not a layer
  issue; worth reporting upstream.
* Notebooks also qualify names with the v10 module
  (`StanSample.convert_a3d`, `StanSample.read_summary`): settled in group 6.

Group 5 notes:
* `VariationalModel` and `DiagnoseModel` follow group 4's pattern: v10's
  fields and defaults plus `stanmodel` and `fits`; `num_chains` (4) async
  runs through a shared `v10_runs` (also used by Optimize and Pathfinder now);
  `seed + i - 1` per run; `success(rc)` works; a failed run throws.
* `read_variational` gives `(a3d, cnames)` with the `output_samples` draws.
  v10's first row was CmdStan's mean row and it dropped the last draw; the
  mean is `variational_params(fit)`. `engaged = false` now turns adaptation
  off (v10 then left out the `adapt` group, so CmdStan's default `true`
  applied).
* `read_diagnose(m::DiagnoseModel)` is a method of CmdStan.jl's
  `read_diagnose(file)`. It gives v10's `Dict` (`:stan_version`, `:lp`,
  `:var_id`, `:value`, `:model`, `:finite_dif`, `:error`), with one entry
  per run and parameter; v10 kept only each run's first parameter (the same
  for one-parameter models). `stan_diagnose` passes `init` (v10 wrote it to
  a file but never used it).
* `stan_generate_quantities(m, id, chain)` runs `GenerateQuantities` on that
  chain's CSV only and returns v10's `DataFrame` of the generated quantities
  (`int` ones as `Int`, as CSV.jl inferred in v10). `available_chains(m)`
  gives v10's `Dict(:chain, :suffix)`.
* `diagnose(m)` prints `bin/diagnose`'s report (CmdStan.jl's
  `diagnose_report`) and returns `nothing`.
* `inferencedata(m::SampleModel; include_warmup = m.save_warmup, …)` is a
  method of CmdStan.jl's `inferencedata`, on the last run; it needs
  `using InferenceObjects` (a clear error otherwise). The same groups,
  variables and sizes as v10; variables come in CSV order and `int`
  variables stay `Int` (v10: `Dict` order, `Float64`).
* `CMDSTAN_HOME` is a global set when the layer loads (`""` if CmdStan is
  not found), as in v10. It does not follow a later `set_cmdstan_home!`
  (CmdStan.jl's, re-exported); use `cmdstan_home()`. No repo reads it.
* Checked against real v10 (StanVariational 4.5.5, StanDiagnose 4.6.2,
  StanSample) with `test/compare_v10/run.sh`: all items the same except the
  `InferenceData` type parameters above.
* ADVI sometimes fails at a random seed (CmdStan returns 1); the tests pin
  seeds.

Group 6 notes:
* Fewer names ended up unsupported than question 1 planned, because the
  scan of how they are used showed cheap ways to keep them:
  * `matrix(table[, var])` is kept for `StanTable` (SR2StanPluto 06.3 uses
    `matrix(read_samples(m), :a)`); other arguments (v10's `KeyedArray` and
    `DimArray` methods) throw an `ArgumentError` naming `stan_variable`.
  * `CmdStanModels` is again the abstract supertype of the five v10 models.
  * `make_command()` returns CmdStan.jl's `make` program.
* Not supported: `make_string` and `set_make_string` throw an
  `ArgumentError` naming `StanModel(…; cpp_options)`. v10 exported both but
  never defined them, so they never worked.
* `StanModelError`, `set_cmdstan_home!`: CmdStan.jl's, re-exported.
  `QuapResult` is CmdStan.jl's type (fields `coef`, `vcov`, …, no `distr`);
  v10 code never names it (scan), and `stan_quap` returns the private
  `V10QuapResult` with v10's fields.
* v10 package names: the layer exports `StanBase`, `StanSample`,
  `StanOptimize`, `StanVariational`, `StanPathfinder`, `StanDiagnose` and
  `StanQuap` as aliases of itself, so qualified calls (`StanSample.convert_a3d`
  in 2 notebooks, `StanSample.read_summary` in a v10 test) work with only the
  `using` line changed. The cost: these names cannot also be loaded as the
  real v10 packages in the same session, which the layer replaces anyway.
* v10's internal helpers reached that way are kept, unexported:
  `StanSample.par` (rerunning `sm.cmds`, a v10 test), `StanBase.update_json_files`
  (Cholesky notebook), `StanSample.extract` (2 test notebooks),
  `StanSample.find_nested_columns` and `select_nested_column` (Nested-DataFrame
  notebook).
* Checked in a fresh environment with DataFrames, MCMCChains, InferenceObjects,
  Distributions, StatsBase and Tables loaded: no export clashes.

Group 7 notes (acceptance, 2026-12-09):
* `test/acceptance/run_v10_scripts.jl` runs each of the 59 scripts in
  `test/v10` in its own process (environment `test/acceptance`), with only
  its `using` lines rewritten; `results.md` lists the outcome per script.
  `test/acceptance/run_notebooks.jl` does the same for a teaching repo's
  Pluto notebooks, in a copy of that repo's environment with the v10
  packages swapped for the layer (`results_SR2StanPluto.md`). Each script
  runs with `using DataFrames, Test` loaded, as in v10's `runtests.jl`
  (`waffle_divorce.jl` relies on it).
* **v10 scripts: 44 pass, 11 fail, 4 skipped.** Every failure was rerun
  unchanged under real v10 (StanSample 7.12 etc., same CmdStan 2.40):
  * fail under v10 too (8): old Stan array syntax (`int y[N]`, rejected by
    current stanc) in both `variational.jl`, `walkthrough1.jl` and
    `chimpanzees_keyedarray.jl`; a model bug in `sr2_m14.6.jl`
    (`array[2] vector[500]`); `test_LKJ.jl` calls `array(nd, :Omega)`,
    which v10 never defined; `matrixinput_nt.jl` transposes its matrices
    itself (an old workaround; current v10 writes them correctly);
    `waffle_divorce.jl`'s `:particles` call errors in v10 as well;
  * by design (3): `chimpanzees.jl` and `walkthrough2.jl` read `:particles`
    (question 1), `input_array.jl` passes a different data set per chain
    (group 1);
  * skipped (4): the RedCardsStudy scripts need a 32 MB data file not copied
    to `test/v10` (one is a long timing benchmark); `walkthrough3.jl` needs
    GLMakie.
* **SR2StanPluto notebooks: 16 of 23 pass.** Failures:
  * `plot_model_coef(::Vector{SampleModel}, …)` (5 notebooks: 05.1, 05.3,
    06.1, 06.2, 06.4): RegressionAndOtherStories and SR2StanPlutoSupport
    define it for StanSample's `SampleModel`, attached only when the real
    StanSample is loaded (Requires glue / a package extension). Same
    situation as StatisticalRethinking's `precis`, `compare`, `waic`,
    `psisloo` (question 5 scan). Decided 2026-12-09: the layer's
    `SampleModel` is the one to accept, but RegressionAndOtherStories,
    SR2StanPlutoSupport and StatisticalRethinking are not changed for it, so
    these 5 notebooks stay failing under the layer. If that changes: the
    layer is unregistered, so the two registered libraries would hook it
    through Requires (both already use it) rather than a weak dependency.
  * 04.3 uses `:particles` (by design).
  * 05.2 calls `describe(rc, …)` on `stan_sample`'s return value: fails under
    v10 too (v10 returned a process); the notebook means `describe(m5_5_drafts, …)`.
* Layer fixes found by these runs:
  * `#include file.stan` in model code: v10 pasted the file in from the
    current folder; v10 models now pass `include_paths = [pwd()]` to
    `StanModel` (both `parse.jl` scripts).
  * `read_summary` gets an `ess` column (= `ess_bulk`) at the end, for code
    written for CmdStan < 2.36 (`bernoulli.jl` reads `df[…, :ess]`). The 95%
    column keeps its name and v10's column positions are unchanged.
  * Runner fixes: scripts ran in a module named after the file, so in
    `diagnose.jl` the name `diagnose` was the module (also `dyes`,
    `timings`, `inferencedata`); and stdout/stderr overwrote each other in
    the logs.
* Not run: ROSStanPluto, StanExampleNotebooks and StatisticalRethinking's
  notebooks (the runner takes any repo: `julia run_notebooks.jl <repo>
  <notebook folder>`).

## The v10 API to cover (37 names)

| v10 package | Name | CmdStan.jl equivalent | Notes |
|---|---|---|---|
| StanBase | `CMDSTAN_HOME` | `cmdstan_home()` | a global in v10 |
| StanBase | `set_cmdstan_home!` | `set_cmdstan_home!` | same name; re-export |
| StanBase | `make_command` | (internal `make_command`) | |
| StanBase | `CmdStanModels` | — | v10 abstract model type |
| StanBase | `StanModelError` | `StanModelError` | re-export |
| StanSample | `SampleModel` | `StanModel` + `Sample(...)` | ~54 mutable fields; settings live on the model |
| StanSample | `stan_sample` | `stan(m, Sample(...); data, init, num_chains, …)` | must remember the result on the model |
| StanSample | `read_samples` | `draws`, `stan_variables`, `DataFrame`, `Chains`, … | 14 output formats, see below |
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

CmdStan.jl covers the first ten through its readers and extensions. Layouts
differ: CmdStan.jl puts draws first (settled), v10's `:namedtuple` put
dimensions first, so the layer permutes (`permutedims(x, (2:ndims(x)..., 1))`)
to return v10's layout. `:keyedarray` (AxisKeys),
`:dimarray`/`:dimarrays` (DimensionalData) and `:particles`
(MonteCarloMeasurements) are not in CmdStan.jl; here they would be package
extensions of this package.

## Usage scan (2026-12-08)

Read-only scan of `~/.julia/dev`: SR2StanPluto, SR2StanPlutoSupport,
ROSStanPluto, StatisticalRethinking and StanExampleNotebooks (`.jl`, `.ipynb`,
`.qmd`; 108 files load a v10 package), plus the 78 v10 scripts in `test/v10`.
Files using each name, per repo (SR2 / SR2Support / ROS / StatRethinking / Examples):

| Name | Files | Note |
|---|---|---|
| `SampleModel`, `stan_sample`, `read_samples` | 20 / 1–2 / 30 / 4–9 / 26–28 | the core |
| `describe(model)` | 17 / 0 / 22 / 0 / 13 | **missing from the list above**: StanSample's `describe(sm)` = `read_summary` without the first 7 rows, plus a `getindex(df, "param", "stat")` method on `DataFrame` (type piracy) |
| `read_summary` | 2 / 0 / 5 / 0 / 5 | |
| `stan_quap` | 5 / 0 / 0 / 0 / 3 | `.distr` used (`pdf.(qm.distr, x)`, `Particles(n, qm.distr)`), also `.coef`, `.vcov`, `.params`, `.converged` |
| `inferencedata` | 0 / 0 / 0 / 0 / 6 | |
| Optimize trio | 0 / 0 / 2 / 0 / 2 | |
| Pathfinder trio, `create_pathfinder_profile_df`, `convert_a3d` | 1 / 0 / 0 / 0–1 / 1 | two Pathfinder notebooks |
| `available_chains` | 0 / 0 / 0 / 0 / 1 | |
| Variational, Diagnose trios, `stan_generate_quantities`, `diagnose`, `make_string`, `set_make_string`, `CMDSTAN_HOME`, `set_cmdstan_home!`, `QuapResult` | 0 everywhere | |

`read_samples` formats (occurrences): `:dataframe` 154, `:nesteddataframe` 38,
`:particles` 18 (9 files in 4 repos), `:namedtuple` 4, `:mcmcchains` 4,
`:array` 2, `:dimarray(s)` 3 (one demo notebook), `:keyedarray` 3; 7 calls
use the default (`:table`). StatisticalRethinking also calls
`read_samples(sm; output_format = :dataframe)`.

`stan_sample` keywords: `data` 57, `save_warmup` 4, `num_chains` 3,
`num_samples` 2, `use_cpp_chains` 1, `show_logging` 1.

Fields read on a `SampleModel`: `.name` 4, `.output_base` 2, `.tmpdir` 1,
`.num_chains` 1.

**StatisticalRethinking is a library on top of v10**, not only notebooks:
`precis`, `psisloo`, `waic` and `compare` dispatch on `SampleModel`, and
`stan_axiskeys.jl` uses `read_samples(model, :keyedarray)`. It needs either
this layer's `SampleModel` or a port to CmdStan.jl results.

Fidelity note: v10's `read_summary` renames stansummary's columns by
position (`cnames[8] = "ess"`), which on CmdStan ≥ 2.36 labels the 95%
column `ess`. The layer should map names (`mean`, `mcse`, `std`, `mad`, `5%`,
`50%`, `95%`, `ess_bulk`, `ess_tail`, `r_hat`), not copy the bug.

## Questions (all settled)

1. **Scope.** Settled 2026-12-08, from the scan:
   * Tier 1, done carefully: `SampleModel` (mutable, remembers its last run;
     fields `name`, `tmpdir`, `output_base`, `num_chains`), `stan_sample`
     (v10 keyword names), `read_samples` (positional or `output_format =`;
     `:table` default, `:dataframe`, `:nesteddataframe`, `:mcmcchains`,
     `:namedtuple(s)`, `:permuted_namedtuples`, `:array`), `read_summary`,
     `describe(model[, params])` with the `getindex` helper, `success(rc)`.
   * Tier 2, thin wrappers: `stan_quap` (with `distr`, see 4), Optimize
     and Pathfinder trios, `inferencedata(model)`, `available_chains`,
     `convert_a3d` for Pathfinder output, `create_pathfinder_profile_df`;
     also the unused Variational/Diagnose trios, `stan_generate_quantities`,
     `diagnose`, `set_cmdstan_home!`, as they cost little.
   * Not supported, with a clear error naming the CmdStan.jl way:
     * `:particles`: the error shows building them from CmdStan.jl draws, e.g.
       `Particles(stan_variable(fit, :b))` with MonteCarloMeasurements loaded
       by the user; the notebooks that use it (9 files) switch over.
     * `:keyedarray`: StatisticalRethinking's `stan_axiskeys.jl` is ported to
       CmdStan.jl results instead.
     * `:dimarray(s)` (one demo notebook), `matrix`,
       `make_string`/`set_make_string`, `CmdStanModels`.
   * `use_json` is accepted and ignored with a warning.
   * So the layer has one extra dependency, Distributions (for `distr`), and
     no AxisKeys, DimensionalData or MonteCarloMeasurements.
2. **Fidelity.** Settled 2026-12-08: same calls, same shapes and types; not
   the same files or draws.
   * Promised: every in-scope v10 call is accepted (positional arguments,
     v10 keyword names such as `num_warmups`, `use_cpp_chains`,
     `output_format = …`); results have v10's container types, column
     names (`"b.1"`), nesting, dimension order (`:namedtuple` dims first),
     chain order and element types (`Float64` also for `int` variables);
     `success(rc)` works; `SampleModel` is mutable, keeps its settings
     between `stan_sample` calls, and has `name`, `tmpdir`, `output_base`,
     `num_chains`; `read_summary`/`describe` keep v10's column names
     (`parameters` as Symbols, `mean`, `std`, …), with `describe` dropping
     the 7 sampler rows and `ss["sigma[1]", "mean"]` working.
   * One documented exception: summary columns are mapped by name, so v10's
     positional rename that labels the 95% column `ess` (CmdStan ≥ 2.36) is
     not reproduced.
   * Not promised: v10 file names in `tmpdir` (`tmpdir`/`output_base` point to
     real places), identical draws for a seed, chain execution strategy, log
     output, exact summary statistics (these change with CmdStan).
   * Deprecations: `Base.depwarn`, quiet unless deprecation warnings are on
     (as in `Pkg.test`), so notebooks stay clean; the README and migration
     guide point to the CmdStan.jl API.
   * Acceptance: the `test/v10` scripts pass with only their `using` line
     changed, and the teaching notebooks run.
3. **Formats needing dropped packages** (`:keyedarray`, `:dimarray(s)`,
   `:particles`): settled with 1, unsupported with a clear error.
4. **`stan_quap`'s `distr`**: used by SR2StanPluto chapter 2 and by
   StatisticalRethinking (`Particles(n, qm.distr)`), so needed: a Distributions
   extension (or dependency) of this layer.
5. **Name clashes.** Settled 2026-12-08:
   * The layer re-exports CmdStan.jl, so one `using` gives both APIs and code
     can migrate call by call.
   * Shared names are one function each: v10 forms are extra methods of
     CmdStan.jl's functions, chosen by argument type
     (`CmdStan.stan_summary(m::SampleModel)`,
     `CmdStan.inferencedata(m::SampleModel)`,
     `CmdStan.read_diagnose(m::DiagnoseModel)`); `set_cmdstan_home!` and
     `StanModelError` are CmdStan.jl's own.
   * v10's quap result is a private type of the layer (no code names
     `QuapResult`; CmdStan.jl's `QuapResult` is the exported one).
   * `describe(sm)` is a method of `DataFrames.describe` for the layer's
     `SampleModel`; the `getindex(df::DataFrame, "param", "stat")` method is
     kept (type piracy, required by fidelity, only in this layer).
   * CmdStan.jl's own clashes were fixed there: `namedtuple` (NamedTupleTools)
     folded into `stan_variables`; `Laplace` (Distributions) documented;
     `quap` vs StatisticalRethinking's `quap(df)` fixed in StatisticalRethinking.
6. **Registration.** Settled 2026-12-09: keep the layer unregistered, on
   GitHub. CmdStan.jl itself is registered, as version 7 (Stan.jl stays at v10).
   * Why: the SR2StanPluto port (StatisticalRethinkingPluto, 31 notebooks)
     went straight to CmdStan.jl, with about ten call mappings and four helpers
     in StatisticalRethinkingPlutoSupport; it never needed the layer. The
     other teaching repos can be ported the same way, and v10 users can stay
     on Stan.jl v10. A registered package is a permanent public promise
     to keep v10's shapes working with every CmdStan.jl release; an unregistered
     one can still be registered later if real users ask for it.
   * Users install it by URL (`Pkg.add(url = …)`) or a Git `[sources]` entry
     (Julia ≥ 1.11).
   * The migration guide (CmdStan.jl's Documenter site) is the main migration
     path, built from the port's mapping table; the layer is the fallback.
