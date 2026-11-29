"""
    ind2globalind(val, treeind, tree)

Returns the index for accessing `tree.halos` for the given index given by `first_progenitor` or similar properties of `AbstractLHaloNodeData`s.

The conversion depends on whether the tree uses global indices or not.

This is not exported.
"""
function ind2globalind(val, treeind, tree)
    if tree.global_indices
        return val
    else
        return tree.tree_halostart[treeind] + val
    end
end


"""
    get_tree_halostart(treeind, tree)

Returns the offset index for indexing into `tree.halos`.

The value depends on whether the tree uses global indices or not.
"""
function get_tree_halostart(treeind, tree)
    if tree.global_indices
        return zero(eltype(tree.tree_halostart))
    else
        return tree.tree_halostart[treeind]
    end
end


"""
    first_progenitor(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree) -> AbstractLHaloNodeData

Returns the first or main progenitor of the halo node, or `nothing` if it does not exist.

The progenitor is not necessarily from the immediate previous snapshot of the passed halo.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.
"""
function first_progenitor(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    ind = node.first_progenitor
    ind == -1 && return nothing
    return tree.halos[ind2globalind(ind, treeind, tree)]
end

"""
    descendant(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree) -> AbstractLHaloNodeData

Returns the descendant of the halo node, or `nothing` if it does not exist.

The descendant is not necessarily from the immediate next snapshot of the passed halo.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.
"""
function descendant(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    ind = node.descendant
    ind == -1 && return nothing
    return tree.halos[ind2globalind(ind, treeind, tree)]
end

"""
    next_sibling(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree) -> AbstractLHaloNodeData

Returns the next progenitor sibling of the halo node, or `nothing` if it does not exist.

Next progenitor sibling means the next smaller halo that has the same descendant as the passed halo node.
The sibling progenitor is not necessarily from the same snapshot as the passed halo.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.
"""
function next_sibling(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    ind = node.next_progenitor
    ind == -1 && return nothing
    return tree.halos[ind2globalind(ind, treeind, tree)]
end

"""
    first_sibling(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree) -> AbstractLHaloNodeData

Returns the first or main progenitor sibling of the halo node, or `nothing` if it does not exist.

First progenitor sibling means the main halo that has the same descendant as the passed halo node, i.e., the
halo that the passed halo merged into.
The sibling progenitor is not necessarily from the same snapshot as the passed halo.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.
"""
function first_sibling(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    ind = node.descendant
    ind == -1 && return nothing

    desc_node = tree.halos[ind2globalind(ind, treeind, tree)]
    ind = desc_node.first_progenitor
    ind == -1 && error("Tree corrupt: descendant does not have any progenitors")
    return tree.halos[ind2globalind(ind, treeind, tree)]
end

"""
    prev_sibling(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree) -> AbstractLHaloNodeData

Returns the previous progenitor sibling of the halo node, or `nothing` if it does not exist.

Previous progenitor sibling means the next larger halo that has the same descendant as the passed halo node.
The sibling progenitor is not necessarily from the same snapshot as the passed halo.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.
"""
function prev_sibling(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    sibling_node = first_sibling(node, treeind, tree)
    isnothing(sibling_node) && return nothing # node has no descendant
    sibling_node === node && return nothing # node is the first sibling
    while true
        next_sibling_node = next_sibling(sibling_node, treeind, tree)
        isnothing(next_sibling_node) && error("Tree corrupt: descendant is not progenitor of the given node")
        next_sibling_node === node && return sibling_node
        sibling_node = next_sibling_node
    end
end

_get_iter_halonode(halos, node::Integer) = halos[node]
_get_iter_halonode(halos, node::AbstractLHaloNodeData) = node

struct FirstProgenitors{T,I,S<:AbstractVector{<:AbstractLHaloNodeData}}
    halos::S
    node::T
    offset::I
end

Base.eltype(::Type{FirstProgenitors{T,I,S}}) where {T,I,S} = eltype(S)
Base.IteratorSize(::Type{<:FirstProgenitors}) = Base.SizeUnknown()

"""
    first_progenitors(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)

Returns an iterator over the respective first progenitors of the passed halo node back through the snapshots.

Note it is possible that snapshots are skipped from one halo to its progenitor due to halos not always
being identified in all snapshots.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.

Also see [`first_progenitors_and_self`](@ref).
"""
function first_progenitors(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    first_progenitor_ind = node.first_progenitor
    offset = get_tree_halostart(treeind, tree)
    return FirstProgenitors(tree.halos, first_progenitor_ind, offset)
end

"""
    first_progenitors_and_self(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)

Returns an iterator over the halo node and its respective first progenitors of the passed halo node back through
the snapshots.

Note it is possible that snapshots are skipped from one halo to its progenitor due to halos not always
being identified in all snapshots.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.

Also see [`first_progenitors`](@ref).
"""
function first_progenitors_and_self(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    offset = get_tree_halostart(treeind, tree)
    return FirstProgenitors(tree.halos, node, offset)
end

Base.iterate(S::FirstProgenitors{<:AbstractLHaloNodeData}) = _iterate(S, S.node)
Base.iterate(S::FirstProgenitors{<:Integer}) =
    S.node == -1 ? nothing : _iterate(S, S.halos[S.offset + S.node])
Base.iterate(S::FirstProgenitors, node_ind::Integer) =
    node_ind == -1 ? nothing : _iterate(S, S.halos[S.offset + node_ind])
function _iterate(_::FirstProgenitors, node::AbstractLHaloNodeData)
    first_progenitor_ind = node.first_progenitor
    return node, first_progenitor_ind
end


struct Descendants{T,I,S<:AbstractVector{<:AbstractLHaloNodeData}}
    halos::S
    node::T
    offset::I
end

Base.eltype(::Type{Descendants{T,I,S}}) where {T,I,S} = eltype(S)
Base.IteratorSize(::Type{<:Descendants}) = Base.SizeUnknown()

"""
    descendants(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)

Returns an iterator over the respective descendants of the passed halo node forward through the snapshots.

Note it is possible that snapshots are skipped from one halo to its descendant due to halos not always
being identified in all snapshots.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.

Also see [`descendants_and_self`](@ref).
"""
function descendants(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    descendant_ind = node.descendant
    offset = get_tree_halostart(treeind, tree)
    return Descendants(tree.halos, descendant_ind, offset)
end

"""
    descendants_and_self(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)

Returns an iterator over the halo node and its respective first progenitors of the passed halo node forward through
the snapshots.

Note it is possible that snapshots are skipped from one halo to its descendant due to halos not always
being identified in all snapshots.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.

Also see [`descendants`](@ref).
"""
function descendants_and_self(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    offset = get_tree_halostart(treeind, tree)
    return Descendants(tree.halos, node, offset)
end

Base.iterate(S::Descendants{<:AbstractLHaloNodeData}) = _iterate(S, S.node)
Base.iterate(S::Descendants{<:Integer}) = S.node == -1 ? nothing : _iterate(S, S.halos[S.offset + S.node])
Base.iterate(S::Descendants, node_ind::Integer) =
    node_ind == -1 ? nothing : _iterate(S, S.halos[S.offset + node_ind])
function _iterate(_::Descendants, node::AbstractLHaloNodeData)
    descendant_ind = node.descendant
    return node, descendant_ind
end


struct DirectProgenitors{T,I,S<:AbstractVector{<:AbstractLHaloNodeData}}
    halos::S
    node::T
    offset::I
end

Base.eltype(::Type{DirectProgenitors{T,I,S}}) where {T,I,S} = eltype(S)
Base.IteratorSize(::Type{<:DirectProgenitors}) = Base.SizeUnknown()

"""
    direct_progenitors(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)

Returns an iterator over all direct progenitors of the passed halo node from largest to smallest.

Note it is possible that not all direct progenitors are from the same snapshot due to halos not always
being identified in all snapshots.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.

Also see [`progenitor_siblings`](@ref).
"""
function direct_progenitors(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    first_progenitor_ind = node.first_progenitor
    offset = get_tree_halostart(treeind, tree)
    return DirectProgenitors(tree.halos, first_progenitor_ind, offset)
end

"""
    progenitor_siblings(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)

Returns an iterator over all smaller halos that merge into the same descendant of the passed halo node from
largest to smallest.

Note it is possible that not all progenitor siblings are from the same snapshot as the passed halo due to halos
not always being identified in all snapshots.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.

Also see [`direct_progenitors`](@ref).
"""
function progenitor_siblings(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    next_sibling_ind = node.next_progenitor
    offset = get_tree_halostart(treeind, tree)
    return DirectProgenitors(tree.halos, next_sibling_ind, offset)
end

function Base.iterate(S::DirectProgenitors, node_ind::Integer=S.node)
    node_ind == -1 ? nothing : _iterate(S, S.halos[S.offset + node_ind])
end
function _iterate(_::DirectProgenitors, node::AbstractLHaloNodeData)
    next_sibling_ind = node.next_progenitor
    return node, next_sibling_ind
end


for T in [:FirstProgenitors, :Descendants, :DirectProgenitors]
    quote
        function Base.show(io::IO, iter::$T)
            printstyled(io, $(String(T)); bold=true)
            if iter.node isa Integer && iter.node == -1 # empty iterator
                print(io, " with 0 elements")
            else
                print(io, " for ")
                show(io, _get_iter_halonode(iter.halos, iter.node))
            end
        end

        function Base.show(io::IO, mime::MIME"text/plain", iter::$T)
            printstyled(io, $(String(T)); bold=true)
            if iter.node isa Integer && iter.node == -1 # empty iterator
                print(io, " iterator with 0 elements")
            else
                print(io, " iterator starting with:\n ")
                show(io, _get_iter_halonode(iter.halos, iter.node))
            end
        end
    end |> eval
end





"""
    first_halo_in_fof(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree) -> AbstractLHaloNodeData

Returns the first halo in the FoF group of the halo node.

First halo in FoF group means the main subhalo of the friends-of-friends group or halo.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.
"""
function first_halo_in_fof(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    ind = node.first_halo_in_fof_group
    ind == -1 && error("First halo of FoF does not exist")
    return tree.halos[ind2globalind(ind, treeind, tree)]
end

"""
    next_halo_in_fof(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree) -> AbstractLHaloNodeData

Returns the next halo in the FoF group of the halo node, or `nothing` if it does not exist.

Next halo in FoF group means the next smaller subhalo of the friends-of-friends group or halo.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.
"""
function next_halo_in_fof(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    ind = node.next_halo_in_fof_group
    ind == -1 && return nothing
    return tree.halos[ind2globalind(ind, treeind, tree)]
end

"""
    prev_halo_in_fof(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree) -> AbstractLHaloNodeData

Returns the previous halo in the FoF group of the halo node, or `nothing` if it does not exist.

Previous halo in FoF group means the next larger subhalo of the friends-of-friends group or halo.

The tree index is the index which is needed to index into `tree.tree_halostart`, for example.
"""
function prev_halo_in_fof(node::AbstractLHaloNodeData, treeind::Integer, tree::LHaloTree)
    sibling_node = first_halo_in_fof(node, treeind, tree)
    sibling_node === node && return nothing # node is the first sibling
    while true
        next_sibling_node = next_halo_in_fof(sibling_node, treeind, tree)
        if isnothing(next_sibling_node)
            error("Tree corrupt: first halo in FoF is not in the same FoF group as the given node")
        end
        next_sibling_node === node && return sibling_node
        sibling_node = next_sibling_node
    end
end
