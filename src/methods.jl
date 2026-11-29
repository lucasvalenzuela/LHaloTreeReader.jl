"""
    get_halonode(tree::LHaloTree, snapnum::Integer, haloid::HaloID) -> Union{LHaloTreeNode,Nothing}

Returns the node of the halo with the `HaloID` `haloid` at the snapshot `snapnum`, or `nothing` if the halo is not
in the merger trees.
"""
function get_halonode(tree::LHaloTree, snapnum::Integer, haloid::HaloID)
    filenr = haloid.file
    idx = haloid.id - 1  # convert 1-index to 0-index

    for (i, h) in pairs(tree.halos)
        h.snapnum == snapnum && h.filenr == filenr && h.subhalo_index == idx && return LHaloTreeNode(tree, i)
    end

    return nothing
end

"""
    get_haloid(node::LHaloTreeNode)
    get_haloid(h::AbstractLHaloNodeData)

Returns the `HaloID` containing the file number and index of the subhalo in it (1-index based).
"""
get_haloid(h::Union{LHaloTreeNode,AbstractLHaloNodeData}) = HaloID(h.filenr, h.subhalo_index + 1)
