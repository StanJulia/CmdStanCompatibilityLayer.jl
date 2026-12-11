# CmdStanCompatibilityLayer

The StanJulia **v10 API** (StanBase, StanSample, StanOptimize,
StanVariational, StanPathfinder, StanDiagnose, StanQuap), re-implemented on
top of [CmdStan.jl](../CmdStan), the single package that drives every CmdStan
method.

To move existing code, change

```julia
using StanSample        # or StanOptimize, StanQuap, …
```

to

```julia
using CmdStanCompatibilityLayer
```

and keep the rest. Each v10 function warns (once) that it is deprecated and
names the CmdStan.jl call to use instead. Code can then move to the new API one
call at a time.

This package is meant to be temporary: it will not get new features, and it
is retired once the teaching material has moved to CmdStan.jl.

Status: **in progress**. `SampleModel`, `stan_sample`, `read_samples`
(all v10 formats except `:particles`, `:keyedarray` and `:dimarray(s)`),
`read_summary`, `stan_summary`, `describe`, `stan_quap` (with `sample(qm)`),
the Optimize, Pathfinder, Variational and Diagnose trios,
`create_pathfinder_profile_df`, `convert_a3d`, `stan_generate_quantities`,
`available_chains`, `diagnose`, `inferencedata(model)`, `CMDSTAN_HOME`,
`CmdStanModels`, `matrix` (for tables) and `make_command` work, as do
qualified calls such as `StanSample.convert_a3d` (the v10 package names are
aliases of the layer). `make_string`/`set_make_string` and the `:particles`,
`:keyedarray` and `:dimarray(s)` formats give an error naming the CmdStan.jl way.
Acceptance (see `test/acceptance`): 44 of the 59 v10 scripts pass (the
others fail under v10 too, use `:particles`, per-chain data, or need data
not in the repo) and 16 of 23 SR2StanPluto notebooks (5 need
`plot_model_coef` for the layer's `SampleModel` in the teaching libraries). See [planning_docs/plan.md](planning_docs/plan.md) for the
v10 names to cover, their CmdStan.jl equivalents and the implementation groups. The unchanged Stan.jl v10 example and test
scripts in [test/v10](test/v10) are the test cases it has to pass.

## Installation

The layer is not registered (and is not meant to be), so install it from
GitHub. CmdStan.jl comes first, as long as its version 7 is not registered: Pkg
looks up the layer's dependencies in the registry.

```julia
using Pkg
Pkg.add(url = "https://github.com/StanJulia/CmdStan.jl")
Pkg.add(url = "https://github.com/StanJulia/CmdStanCompatibilityLayer.jl")
```

Then change `using StanSample` (or any other v10 package) to
`using CmdStanCompatibilityLayer`.

## License

MIT, see [LICENSE.md](LICENSE.md).
