"""
    get_halonode(halos::AbstractVector{<:AbstractLHaloNodeData}, snapnum::Integer, haloid::HaloID) -> AbstractLHaloNodeData

Returns the halo node in the merger tree corresponding to the halo.

Returns `(nothing, -1)` if the passed halo is not available in the tree.
"""
function get_halonode(tree::LHaloTree, snapnum::Integer, haloid::HaloID)
    filenr = haloid.file
    idx = haloid.id - 1  # convert 1-index to 0-index

    for (i, h) in pairs(tree.halos)
        h.snapnum == snapnum && h.filenr == filenr && h.subhalo_index == idx && return h, tree.tree[i]
    end

    return nothing, -oneunit(eltype(tree.tree))
end

"""
    get_haloid(h::AbstractLHaloNodeData)

Returns the `HaloID` containing the file number and index of the subhalo in it (1-index based).
"""
get_haloid(h::AbstractLHaloNodeData) = HaloID(h.filenr, h.subhalo_index + 1)
