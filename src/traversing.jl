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
