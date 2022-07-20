"""
    get_halonode(halos::AbstractVector{<:AbstractHaloNode}, snapnum::Integer, haloid::HaloID) -> AbstractHaloNode

Returns the halo node in the merger tree corresponding to the halo.

Returns `nothing` if the passed halo is not available in the tree.
"""
function get_halonode(tree::GadgetHaloTree, snapnum::Integer, haloid::HaloID) where {H<:AbstractHaloNode}
    filenr = haloid.file
    idx = haloid.id - 1  # convert 1-index to 0-index

    for (i, h) in pairs(tree.halos)
        h.snapnum == snapnum && h.filenr == filenr && h.subhalo_index == idx && return h, tree.tree[i]
    end

    return nothing
end

"""
    get_haloid(h::AbstractHaloNode)

Returns the `HaloID` containing the file number and index of the subhalo in it (1-index based).
"""
get_haloid(h::AbstractHaloNode) = HaloID(h.filenr, h.subhalo_index + 1)
