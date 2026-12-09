module MCMCChainsExt

using CmdstanJCompatibilityLayer
import MCMCChains

# v10's read_samples(m, :mcmcchains): `__` columns in the :internals section.
function CmdstanJCompatibilityLayer.v10_chains(a3d, cnames)
    internals = filter(CmdstanJCompatibilityLayer.is_internal, cnames)
    params = filter(!CmdstanJCompatibilityLayer.is_internal, cnames)
    MCMCChains.Chains(a3d, cnames, Dict(:parameters => params, :internals => internals))
end

end
