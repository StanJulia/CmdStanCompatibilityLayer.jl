# SR2StanPluto notebooks against the layer

pass 16 of 23

| Notebook | Result | Seconds | First error |
|---|---|---|---|
| `00-Preface.jl` | pass | 28 |  |
| `02-Small Worlds and Large World.jl` | pass | 35 |  |
| `03-Sampling the Imaginary.jl` | pass | 19 |  |
| `04.1-Why normal distributions are normal.jl` | pass | 13 |  |
| `04.2-A language for describing models.jl` | pass | 20 |  |
| `04.3-Gaussian model of height.jl` | fail | 33 | ArgumentError: read_samples(m, :particles) needed MonteCarloMeasurements, which CmdStanJ does not |
| `04.4-Linear prediction.jl` | pass | 25 |  |
| `04.5-Curves from lines.jl` | pass | 33 |  |
| `05.1-Spurious associations.jl` | fail | 36 | MethodError: no method matching plot_model_coef(::Vector{CmdStanJCompatibilityLayer.SampleModel}, ::Vector{Symbol}; title::String) |
| `05.2-Masked relationships.jl` | fail | 15 | MethodError: no method matching describe(::CmdStanJ.StanResult{CmdStanJ.Sample}, ::Vector{Symbol}) |
| `05.3-Categorical variables.jl` | fail | 17 | MethodError: no method matching plot_model_coef(::Vector{CmdStanJCompatibilityLayer.SampleModel}, ::Vector{Symbol}; title::String) |
| `06.1-Multicollinearity.jl` | fail | 27 | MethodError: no method matching plot_model_coef(::Vector{CmdStanJCompatibilityLayer.SampleModel}, ::Vector{Symbol}; title::String) |
| `06.2-Post-treatment bias.jl` | fail | 16 | MethodError: no method matching plot_model_coef(::Vector{CmdStanJCompatibilityLayer.SampleModel}, ::Vector{Symbol}) |
| `06.3-Collider bias.jl` | pass | 31 |  |
| `06.4-Confronting confounding.jl` | fail | 58 | MethodError: no method matching plot_model_coef(::Vector{CmdStanJCompatibilityLayer.SampleModel}, ::Vector{Symbol}) |
| `07.1-The problem with parameters.jl` | pass | 34 |  |
| `07.1b-The problem with parameters.jl` | pass | 45 |  |
| `07.2-Entropy and accuracy.jl` | pass | 106 |  |
| `09.1-Good King Markov.jl` | pass | 10 |  |
| `09.2-Metropolis algorithm.jl` | pass | 11 |  |
| `09.3-Hamiltonian Monte Carlo.jl` | pass | 11 |  |
| `09.4-Easy HMC.jl` | pass | 25 |  |
| `09.5-Care of Markov chains.jl` | pass | 29 |  |
