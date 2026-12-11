# v10 scripts against the layer

pass 44, fail 11, timeout 0, skipped 4 of 59

| Script | Result | Seconds | First error |
|---|---|---|---|
| `Examples-Stan-Methods/Diagnose/diagnose.jl` | pass | 5 |  |
| `Examples-Stan-Methods/Generate_Quantities/generate_quantities.jl` | pass | 7 |  |
| `Examples-Stan-Methods/Optimize/optimize.jl` | pass | 6 |  |
| `Examples-Stan-Methods/Parse_and_Interpolate/parse.jl` | pass | 6 |  |
| `Examples-Stan-Methods/StanQuap/howell1.jl` | pass | 6 |  |
| `Examples-Stan-Methods/Variational/variational.jl` | fail | 2 | StanModelError: compiling model `bernoulli` failed: |
| `Examples-Test-Cases/Diagnostics/diagnostics.jl` | pass | 6 |  |
| `Examples-Test-Cases/InitThetaDict/init_theta.jl` | pass | 6 |  |
| `Examples-Test-Cases/InitThetaDictArray/init_dict_array.jl` | pass | 7 |  |
| `Examples-Test-Cases/InitThetaFile/init_file.jl` | pass | 6 |  |
| `Examples-Test-Cases/NamedArray/namedarray.jl` | pass | 6 |  |
| `Examples-Test-Cases/ScalarObs/scalar.jl` | pass | 6 |  |
| `Examples-Test-Cases/ZeroLengthArray/zerolengtharray.jl` | pass | 7 |  |
| `Examples/ARM/Ch03/Kid/kidscore.jl` | pass | 8 |  |
| `Examples/Bernoulli/bernoulli.jl` | pass | 7 |  |
| `Examples/Bernoulli/bernoulli2.jl` | pass | 6 |  |
| `Examples/Binomial/binomial.jl` | pass | 7 |  |
| `Examples/Binormal/binormal.jl` | pass | 7 |  |
| `Examples/Chimpanzees/chimpanzees.jl` | fail | 15 | ArgumentError: read_samples(m, :particles) needed MonteCarloMeasurements, which CmdStan.jl does not |
| `Examples/Chimpanzees/chimpanzees_keyedarray.jl` | fail | 3 | StanModelError: compiling model `m10.4s` failed: |
| `Examples/Diagnose/diagnose.jl` | pass | 8 |  |
| `Examples/Dyes/dyes.jl` | pass | 11 |  |
| `Examples/Dyes/dyes_2.jl` | pass | 11 |  |
| `Examples/EightSchools/schools8.jl` | pass | 8 |  |
| `Examples/LKJ/sr2_m14.6.jl` | fail | 11 | StanRunError: method=sample on model `m14_6s` (run 1) failed. |
| `Examples/LKJ/test_LKJ.jl` | fail | 22 | Some tests did not pass: 1 passed, 0 failed, 10 errored, 0 broken. |
| `Examples/RedCardsStudy/redcardstudy.jl` | skipped | 0 | needs RedCardData.csv (32 MB), not copied to test/v10 |
| `Examples/RedCardsStudy/timings.jl` | skipped | 0 | a timing benchmark on RedCardData.csv (32 MB), not copied |
| `Examples/RedCardsStudy/timings_plot.jl` | skipped | 0 | plots the results of timings.jl |
| `Examples/WaffleDivorce/waffle_divorce.jl` | fail | 7 | ArgumentError: read_samples(m, :particles) needed MonteCarloMeasurements, which CmdStan.jl does not |
| `Examples/Walkthrough/walkthrough1.jl` | fail | 3 | StanModelError: compiling model `bernoulli` failed: |
| `Examples/Walkthrough/walkthrough2.jl` | fail | 14 | ArgumentError: read_samples(m, :particles) needed MonteCarloMeasurements, which CmdStan.jl does not |
| `Examples/Walkthrough/walkthrough3.jl` | skipped | 0 | needs GLMakie (not in the acceptance environment) |
| `test/Examples-Stan-Methods/Diagnose/diagnose.jl` | pass | 6 |  |
| `test/Examples-Stan-Methods/Generate_Quantities/generate_quantities.jl` | pass | 9 |  |
| `test/Examples-Stan-Methods/Optimize/optimize.jl` | pass | 8 |  |
| `test/Examples-Stan-Methods/Parse_and_Interpolate/parse.jl` | pass | 6 |  |
| `test/Examples-Stan-Methods/StanQuap/howell1.jl` | pass | 7 |  |
| `test/Examples-Stan-Methods/Variational/variational.jl` | fail | 2 | StanModelError: compiling model `variational` failed: |
| `test/Examples-Test-Cases/Cholesky-factor-cov/test_cholesky_factor_cov.jl` | pass | 9 |  |
| `test/Examples-Test-Cases/Diagnostics/diagnostics.jl` | pass | 7 |  |
| `test/Examples-Test-Cases/InitThetaDict/init_dict.jl` | pass | 7 |  |
| `test/Examples-Test-Cases/InitThetaDictArray/init_dict_array.jl` | pass | 5 |  |
| `test/Examples-Test-Cases/InitThetaFile/init_file.jl` | pass | 6 |  |
| `test/Examples-Test-Cases/MatrixInput/input_array.jl` | fail | 3 | ArgumentError: per-chain data (a different data set for each chain) is not supported: CmdStan.jl pools all chains as one posterior. Run one `stan` call per data set. |
| `test/Examples-Test-Cases/MatrixInput/input_dict_string.jl` | pass | 5 |  |
| `test/Examples-Test-Cases/MatrixInput/input_dict_symbol.jl` | pass | 5 |  |
| `test/Examples-Test-Cases/MatrixInput/input_nt.jl` | pass | 5 |  |
| `test/Examples-Test-Cases/ScalarObs/scalar.jl` | pass | 7 |  |
| `test/Examples-Test-Cases/ZeroLengthArray/zerolengtharray.jl` | pass | 7 |  |
| `test/Examples-Test-Cases/matrixinput_nt.jl` | fail | 6 | StanRunError: method=sample on model `chris` (run 1) failed. |
| `test/Examples/ARM/Ch03/Kid/kidscore.jl` | pass | 8 |  |
| `test/Examples/Bernoulli/bernoulli.jl` | pass | 5 |  |
| `test/Examples/Binomial/binomial.jl` | pass | 6 |  |
| `test/Examples/Binormal/binormal.jl` | pass | 7 |  |
| `test/Examples/Dyes/dyes.jl` | pass | 7 |  |
| `test/Examples/EightSchools/schools8.jl` | pass | 8 |  |
| `test/Examples/InferenceData/inferencedata.jl` | pass | 9 |  |
| `test/Examples/PosteriorDB/posteriordb.jl` | pass | 2 |  |
