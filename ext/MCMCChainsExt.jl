module MCMCChainsExt

using CmdStanJCompatibilityLayer
import MCMCChains

# v10's read_samples(m, :mcmcchains): `__` columns in the :internals section.
function CmdStanJCompatibilityLayer.v10_chains(a3d, cnames)
    internals = filter(CmdStanJCompatibilityLayer.is_internal, cnames)
    params = filter(!CmdStanJCompatibilityLayer.is_internal, cnames)
    MCMCChains.Chains(a3d, cnames, Dict(:parameters => params, :internals => internals))
end

end
