"""
    get_halonode(tree::LHaloTree, snapnum::Integer, haloid::HaloID) -> LHaloNode

Returns the node of the halo with the `HaloID` `haloid` at the snapshot `snapnum`.

The halo has to be in the merger trees. The function searches all halos of the trees, so it is meant for finding
the node to start a traversal from.
"""
function get_halonode(tree::LHaloTree, snapnum::Integer, haloid::HaloID)
    filenr = haloid.file
    idx = haloid.id - 1  # convert 1-index to 0-index

    for (i, h) in pairs(tree.halos)
        h.snapnum == snapnum && h.filenr == filenr && h.subhalo_index == idx && return LHaloNode(tree, i)
    end

    throw(ArgumentError("there is no halo with $haloid at snapshot $snapnum in the merger trees"))
end

"""
    get_haloid(node::LHaloNode)
    get_haloid(h::AbstractLHaloNodeData)

Returns the `HaloID` containing the file number and index of the subhalo in it (1-index based).
"""
get_haloid(h::Union{LHaloNode,AbstractLHaloNodeData}) = HaloID(h.filenr, h.subhalo_index + 1)
