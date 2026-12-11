# Stan.jl v10 scripts, unchanged

Copied from Stan.jl v10.9.0 (commit `c800272`): `Examples/`,
`Examples-Stan-Methods/`, `Examples-Test-Cases/`, `data/` and the example
scripts under `test/` (with Stan.jl's `test/runtests.jl`, which lists them).
Only sources and data were copied: no `tmp/` output, timing results or graphs,
and not the 32 MB `RedCardData.csv`.

These are the compatibility layer's test cases: once the layer is in place,
each script should run with `using StanSample` (and the other v10 package
names) resolved to `CmdStanCompatibilityLayer`. They are not run yet.

The same examples, rewritten for the CmdStan.jl API, are in the
CmdStanExamples package.
