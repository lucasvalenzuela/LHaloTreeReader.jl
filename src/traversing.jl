# The node with the index `ind` stored in the halo data of `node`, or `nothing` for the index -1.
function _node(node::LHaloNode, ind)
    ind == -1 && return nothing
    tree = getfield(node, :tree)
    return LHaloNode(tree, Int(ind))
end

MergerTreeInterface.first_progenitor(node::LHaloNode) = _node(node, node.first_progenitor)

MergerTreeInterface.descendant(node::LHaloNode) = _node(node, node.descendant)

MergerTreeInterface.next_progenitor_sibling(node::LHaloNode) = _node(node, node.next_progenitor)

MergerTreeInterface.get_tree(node::LHaloNode) = getfield(node, :tree)

function MergerTreeInterface.first_halo_in_fof(node::LHaloNode)
    first = _node(node, node.first_halo_in_fof_group)
    isnothing(first) && throw(
        ErrorException(
            "inconsistent merger tree at $(repr(node)): the halo has no first halo in its FoF group",
        ),
    )
    return first
end

MergerTreeInterface.next_halo_in_fof(node::LHaloNode) = _node(node, node.next_halo_in_fof_group)

# The nodes of the halos of one tree of an `LHaloTree`, which are consecutive in its halo data.
struct TreeNodes{T<:LHaloTree} <: AbstractVector{LHaloNode{T}}
    tree::T
    indices::UnitRange{Int}
end

Base.size(nodes::TreeNodes) = (length(nodes.indices),)

function Base.getindex(nodes::TreeNodes, i::Int)
    checkbounds(nodes, i)
    return LHaloNode(nodes.tree, nodes.indices[i])
end

"""
    nodes_in_tree(node::LHaloNode) -> AbstractVector{typeof(node)}

Returns the nodes of all halos of the tree that contains the halo, i.e., of the tree with the index
[`tree_index(node)`](@ref tree_index), in the order of the halo data. The returned vector refers to the
[`LHaloTree`](@ref) of the node and creates the nodes when they are accessed, without copying the halo data.

# Examples
```jldoctest
julia> trees = read_tree(LHaloTree, "treedata/trees_005.0");

julia> [getfield(node, :index) for node in nodes_in_tree(trees[13])]
3-element Vector{Int64}:
 12
 13
 14
```
"""
function MergerTreeInterface.nodes_in_tree(node::LHaloNode)
    tree = getfield(node, :tree)
    k = tree_index(node)
    start = Int(tree.tree_halostart[k])
    return TreeNodes(tree, start:(start + Int(tree.tree_nhalos[k]) - 1))
end
