"""
    first_progenitor(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode}) -> AbstractHaloNode

Returns the first or main progenitor of the halo node, or `nothing` if it does not exist.

The progenitor is not necessarily from the immediate previous snapshot of the passed halo.
"""
function first_progenitor(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    ind = node.first_progenitor
    ind == -1 && return nothing
    return halos[ind]
end

"""
    descendant(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode}) -> AbstractHaloNode

Returns the descendant of the halo node, or `nothing` if it does not exist.

The descendant is not necessarily from the immediate next snapshot of the passed halo.
"""
function descendant(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    ind = node.descendant
    ind == -1 && return nothing
    return halos[ind]
end

"""
    next_sibling(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode}) -> AbstractHaloNode

Returns the next progenitor sibling of the halo node, or `nothing` if it does not exist.

Next progenitor sibling means the next smaller halo that has the same descendant as the passed halo node.
The sibling progenitor is not necessarily from the same snapshot as the passed halo.
"""
function next_sibling(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    ind = node.next_progenitor
    ind == -1 && return nothing
    return halos[ind]
end

"""
    first_sibling(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode}) -> AbstractHaloNode

Returns the first or main progenitor sibling of the halo node, or `nothing` if it does not exist.

First progenitor sibling means the main halo that has the same descendant as the passed halo node, i.e., the
halo that the passed halo merged into.
The sibling progenitor is not necessarily from the same snapshot as the passed halo.
"""
function first_sibling(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    ind = node.descendant
    ind == -1 && return nothing

    desc_node = halos[ind]
    ind = desc_node.first_progenitor
    ind == -1 && error("Tree corrupt: descendant does not have any progenitors")
    return halos[ind]
end

"""
    prev_sibling(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode}) -> AbstractHaloNode

Returns the previous progenitor sibling of the halo node, or `nothing` if it does not exist.

Previous progenitor sibling means the next larger halo that has the same descendant as the passed halo node.
The sibling progenitor is not necessarily from the same snapshot as the passed halo.
"""
function prev_sibling(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    sibling_node = first_sibling(node, halos)
    sibling_node === node && return nothing # node is the first sibling
    while true
        next_sibling_node = next_sibling(sibling_node, halos)
        isnothing(next_sibling_node) && error("Tree corrupt: descendant is not progenitor of the given node")
        next_sibling_node === node && return sibling_node
        sibling_node = next_sibling_node
    end
end


struct FirstProgenitors{T,S<:AbstractVector{<:AbstractHaloNode}}
    halos::S
    node::T
end

Base.eltype(::Type{FirstProgenitors{T,S}}) where {T,S} = eltype(S)
Base.IteratorSize(::Type{<:FirstProgenitors}) = Base.SizeUnknown()

"""
    first_progenitors(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})

Returns an iterator over the respective first progenitors of the passed halo node back through the snapshots.

Note it is possible that snapshots are skipped from one halo to its progenitor due to halos not always
being identified in all snapshots.

Also see [`first_progenitors_and_self`](@ref).
"""
function first_progenitors(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    first_progenitor_ind = node.first_progenitor
    return FirstProgenitors(halos, first_progenitor_ind)
end

"""
    first_progenitors_and_self(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})

Returns an iterator over the halo node and its respective first progenitors of the passed halo node back through
the snapshots.

Note it is possible that snapshots are skipped from one halo to its progenitor due to halos not always
being identified in all snapshots.

Also see [`first_progenitors`](@ref).
"""
function first_progenitors_and_self(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    return FirstProgenitors(halos, node)
end

Base.iterate(S::FirstProgenitors{<:AbstractHaloNode}) = _iterate(S, S.node)
Base.iterate(S::FirstProgenitors{<:Integer}) = S.node == -1 ? nothing : _iterate(S, S.halos[S.node])
Base.iterate(S::FirstProgenitors, node_ind::Integer) =
    node_ind == -1 ? nothing : _iterate(S, S.halos[node_ind])
function _iterate(_::FirstProgenitors, node::AbstractHaloNode)
    first_progenitor_ind = node.first_progenitor
    return node, first_progenitor_ind
end


struct Descendants{T,S<:AbstractVector{<:AbstractHaloNode}}
    halos::S
    node::T
end

Base.eltype(::Type{Descendants{T,S}}) where {T,S} = eltype(S)
Base.IteratorSize(::Type{<:Descendants}) = Base.SizeUnknown()

"""
    descendants(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})

Returns an iterator over the respective descendants of the passed halo node forward through the snapshots.

Note it is possible that snapshots are skipped from one halo to its descendant due to halos not always
being identified in all snapshots.

Also see [`descendants_and_self`](@ref).
"""
function descendants(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    descendant_ind = node.descendant
    return Descendants(halos, descendant_ind)
end

"""
    descendants_and_self(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})

Returns an iterator over the halo node and its respective first progenitors of the passed halo node forward through
the snapshots.

Note it is possible that snapshots are skipped from one halo to its descendant due to halos not always
being identified in all snapshots.

Also see [`descendants`](@ref).
"""
function descendants_and_self(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    return Descendants(halos, node)
end

Base.iterate(S::Descendants{<:AbstractHaloNode}) = _iterate(S, S.node)
Base.iterate(S::Descendants{<:Integer}) = S.node == -1 ? nothing : _iterate(S, S.halos[S.node])
Base.iterate(S::Descendants, node_ind::Integer) = node_ind == -1 ? nothing : _iterate(S, S.halos[node_ind])
function _iterate(_::Descendants, node::AbstractHaloNode)
    descendant_ind = node.descendant
    return node, descendant_ind
end


struct DirectProgenitors{T,S<:AbstractVector{<:AbstractHaloNode}}
    halos::S
    node::T
end

Base.eltype(::Type{DirectProgenitors{T,S}}) where {T,S} = eltype(S)
Base.IteratorSize(::Type{<:DirectProgenitors}) = Base.SizeUnknown()

"""
    direct_progenitors(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})

Returns an iterator over all direct progenitors of the passed halo node from largest to smallest.

Note it is possible that not all direct progenitors are from the same snapshot due to halos not always
being identified in all snapshots.

Also see [`progenitor_siblings`](@ref).
"""
function direct_progenitors(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    first_progenitor_ind = node.first_progenitor
    return DirectProgenitors(halos, first_progenitor_ind)
end

"""
    progenitor_siblings(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})

Returns an iterator over all smaller halos that merge into the same descendant of the passed halo node from
largest to smallest.

Note it is possible that not all progenitor siblings are from the same snapshot as the passed halo due to halos
not always being identified in all snapshots.

Also see [`direct_progenitors`](@ref).
"""
function progenitor_siblings(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    next_sibling_ind = node.next_progenitor
    return DirectProgenitors(halos, next_sibling_ind)
end

function Base.iterate(S::DirectProgenitors, node_ind::Integer=S.node)
    node_ind == -1 ? nothing : _iterate(S, S.halos[node_ind])
end
function _iterate(_::DirectProgenitors, node::AbstractHaloNode)
    next_sibling_ind = node.next_progenitor
    return node, next_sibling_ind
end







"""
    first_halo_in_fof(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode}) -> AbstractHaloNode

Returns the first halo in the FoF group of the halo node.

First halo in FoF group means the main subhalo of the friends-of-friends group or halo.
"""
function first_halo_in_fof(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    ind = node.first_halo_in_fof_group
    ind == -1 && error("First halo of FoF does not exist")
    return halos[ind]
end

"""
    next_halo_in_fof(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode}) -> AbstractHaloNode

Returns the next halo in the FoF group of the halo node, or `nothing` if it does not exist.

Next halo in FoF group means the next smaller subhalo of the friends-of-friends group or halo.
"""
function next_halo_in_fof(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    ind = node.next_halo_in_fof_group
    ind == -1 && return nothing
    return halos[ind]
end

"""
    prev_halo_in_fof(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode}) -> AbstractHaloNode

Returns the previous halo in the FoF group of the halo node, or `nothing` if it does not exist.

Previous halo in FoF group means the next larger subhalo of the friends-of-friends group or halo.
"""
function prev_halo_in_fof(node::AbstractHaloNode, halos::AbstractVector{<:AbstractHaloNode})
    sibling_node = first_halo_in_fof(node, halos)
    sibling_node === node && return nothing # node is the first sibling
    while true
        next_sibling_node = next_halo_in_fof(sibling_node, halos)
        if isnothing(next_sibling_node)
            error("Tree corrupt: first halo in FoF is not in the same FoF group as the given node")
        end
        next_sibling_node === node && return sibling_node
        sibling_node = next_sibling_node
    end
end
