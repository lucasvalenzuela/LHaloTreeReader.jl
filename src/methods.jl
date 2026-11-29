"""
    get_halonode(tree::LHaloTree, snapnum::Integer, haloid::HaloID) -> LHaloNode

Returns the node of the halo with the `HaloID` `haloid` at the snapshot `snapnum`.

The halo has to be in the merger trees. The function searches all halos of the trees, so it is meant for finding
the node to start a traversal from.

The methods require [GadgetIO](https://github.com/LudwigBoess/GadgetIO.jl), which defines `HaloID`, to be loaded.
"""
function get_halonode end

"""
    get_haloid(node::LHaloNode)
    get_haloid(h::AbstractLHaloNodeData)

Returns the `HaloID` containing the file number and index of the subhalo in it (1-index based).

The methods require [GadgetIO](https://github.com/LudwigBoess/GadgetIO.jl), which defines `HaloID`, to be loaded.
"""
function get_haloid end
