using DataFrames

const MAT_MODEL = "
data { int N; vector[N] y; }
parameters { vector[2] a; real<lower=0> sigma; }
model { a ~ normal(0, 1); sigma ~ exponential(1); y ~ normal(a[1] + a[2], sigma); }
"
const MAT_DATA = (N = 5, y = [0.1, -0.3, 0.4, 0.2, 0.0])

@testset "v10 names (group 6)" begin
    # CmdStanModels is the supertype of the v10 models
    for T in (SampleModel, OptimizeModel, VariationalModel, PathfinderModel, DiagnoseModel)
        @test T <: CmdStanModels
    end

    sm = SampleModel("mat", MAT_MODEL)
    stan_sample(sm; data = MAT_DATA)

    # matrix on a StanTable, as SR2StanPluto 06.3
    st = read_samples(sm)
    m = matrix(st, :a)
    @test m isa Matrix{Float64} && size(m) == (4000, 2)
    @test m == read_samples(sm, :dataframe)[:, ["a.1", "a.2"]] |> Matrix
    @test size(matrix(st)) == (4000, 3)
    @test_throws ErrorException matrix(st, :b)
    @test_throws ArgumentError matrix(DataFrame(a = [1]), :a)

    # Not supported: v10 exported them but never defined them
    @test_throws ArgumentError make_string()
    @test_throws ArgumentError set_make_string("x")
    @test make_command() in ("make", "mingw32-make")
    @test StanModelError === CmdStanJ.StanModelError

    # v10 module names
    for M in (StanBase, StanSample, StanOptimize, StanVariational, StanPathfinder,
              StanDiagnose, StanQuap)
        @test M === CmdStanJCompatibilityLayer
    end
    @test StanSample.read_summary(sm) isa DataFrame
    a3d = StanSample.convert_a3d(read_samples(sm, :array), names(st), Val(:dataframe))
    @test a3d isa DataFrame && names(a3d) == ["a.1", "a.2", "sigma"]

    # Internal helpers reached through the module name
    df = read_samples(sm, :dataframe)
    @test StanSample.find_nested_columns(df) == ["a"]
    @test names(StanSample.select_nested_column(df, :a)) == ["a.1", "a.2"]
    ex = StanSample.extract(read_samples(sm, :array), String.(names(st)))
    @test size(ex.a) == (2, 1000, 4) && size(ex.sigma) == (1000, 4)
    @test size(StanSample.extract(read_samples(sm, :array), String.(names(st));
        permute_dims = true).a) == (1000, 4, 2)

    files = StanBase.update_json_files(sm, MAT_DATA, 1, "data")
    @test endswith(files[end], "mat_data_1.json") && occursin("\"N\":5", read(files[end], String))

    # Rerunning the model's own commands, as test_cholesky_factor_cov.jl does
    @test success(run(pipeline(StanSample.par(sm.cmds), stdout = sm.log_file[1])))
end
