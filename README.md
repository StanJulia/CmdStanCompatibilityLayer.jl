# CmdstanJCompatibilityLayer

The StanJulia **v10 API** (StanBase, StanSample, StanOptimize,
StanVariational, StanPathfinder, StanDiagnose, StanQuap), re-implemented on
top of [CmdstanJ](../CmdstanJ), the single package that drives every CmdStan
method.

To move existing code, change

```julia
using StanSample        # or StanOptimize, StanQuap, …
```

to

```julia
using CmdstanJCompatibilityLayer
```

and keep the rest. Each v10 function warns (once) that it is deprecated and
names the CmdstanJ call to use instead. Code can then move to the new API one
call at a time.

This package is meant to be temporary: it will not get new features, and it
is retired once the teaching material has moved to CmdstanJ.

Status: **skeleton**. Nothing is implemented yet; see
[planning_docs/plan.md](planning_docs/plan.md) for the v10 names to cover and
their CmdstanJ equivalents. The unchanged Stan.jl v10 example and test
scripts in [test/v10](test/v10) are the test cases it has to pass.
