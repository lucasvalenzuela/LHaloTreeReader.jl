"""
    get_halonode(trees::LHaloTree, snapnum::Integer, haloid::HaloID) -> LHaloNode

Returns the node of the halo with the [`HaloID`](@extref GadgetIO.HaloID) `haloid` at the snapshot `snapnum`.

The halo has to be in the merger trees. The search goes through the halos one by one, so its time grows with
the number of halos; it is meant for finding the node of a halo to start a traversal from.

The `HaloID` holds the number of the file of the subhalo catalog and the 1-based index of the subhalo in it,
i.e., `HaloID(node.filenr, node.subhalo_index + 1)`. The snapshot number is needed in addition because the
subhalo catalogs are separate for each snapshot.

The methods require [GadgetIO](https://github.com/LudwigBoess/GadgetIO.jl), which defines `HaloID`, to be
loaded.

# Examples
```jldoctest
julia> using GadgetIO

julia> trees = read_tree(LHaloTree, "treedata/trees_005.0");

julia> get_halonode(trees, 3, HaloID(0, 4)) == trees[8]
true
```
"""
function get_halonode end

"""
    get_haloid(node::LHaloNode)
    get_haloid(h::AbstractLHaloNodeData)

Returns the [`HaloID`](@extref GadgetIO.HaloID) of the halo, which holds the number of the file of the subhalo
catalog and the 1-based index of the subhalo in it, i.e., `HaloID(h.filenr, h.subhalo_index + 1)`.

The methods require [GadgetIO](https://github.com/LudwigBoess/GadgetIO.jl), which defines `HaloID`, to be
loaded.

# Examples
```jldoctest
julia> using GadgetIO

julia> trees = read_tree(LHaloTree, "treedata/trees_005.0");

julia> get_haloid(trees[8])
HaloID(0, 4)
```
"""
function get_haloid end
