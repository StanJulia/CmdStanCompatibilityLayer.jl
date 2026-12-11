module MCMCChainsExt

using CmdStanCompatibilityLayer
import MCMCChains

# v10's read_samples(m, :mcmcchains): `__` columns in the :internals section.
function CmdStanCompatibilityLayer.v10_chains(a3d, cnames)
    internals = filter(CmdStanCompatibilityLayer.is_internal, cnames)
    params = filter(!CmdStanCompatibilityLayer.is_internal, cnames)
    MCMCChains.Chains(a3d, cnames, Dict(:parameters => params, :internals => internals))
end

end
