# The node with the index `ind` stored in the halo data of `node`, or `nothing` for the index -1.
function _node(node::LHaloNode, ind)
    ind == -1 && return nothing
    tree = getfield(node, :tree)
    return LHaloNode(tree, ind + _offset(tree))
end

_throw_inconsistent_tree(msg) = throw(ErrorException("inconsistent merger tree: $msg"))

"""
    first_progenitor(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the first progenitor of the halo node, or `nothing` if it has none. In `L-HaloTree`, the first
progenitor is the main progenitor.

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> first_progenitor(trees[2]) == trees[5]
true

julia> first_progenitor(trees[2]).snapnum
3

julia> isnothing(first_progenitor(trees[4]))
true
```
"""
first_progenitor(node::LHaloNode) = _node(node, node.first_progenitor)

"""
    descendant(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the descendant of the halo node, or `nothing` if it has none.

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> descendant(trees[5]) == trees[2]
true

julia> isnothing(descendant(trees[1]))
true
```
"""
descendant(node::LHaloNode) = _node(node, node.descendant)

"""
    next_progenitor_sibling(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the next progenitor sibling of the halo node, or `nothing` if there is none.

The next progenitor sibling is the next halo with the same descendant, in the order of the progenitors given
by the tree, which is not necessarily an order by mass.

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> next_progenitor_sibling(trees[2]) == trees[3]
true

julia> isnothing(next_progenitor_sibling(trees[4]))
true
```
"""
next_progenitor_sibling(node::LHaloNode) = _node(node, node.next_progenitor)

"""
    first_progenitor_sibling(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the first progenitor sibling of the halo node, or `nothing` if it has no descendant.

The first progenitor sibling is the main progenitor of the descendant of the halo, i.e., the main branch that
the halo joins. For the main progenitor, it is the halo itself.

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> first_progenitor_sibling(trees[4]) == trees[2]
true

julia> first_progenitor_sibling(trees[2]) == trees[2]
true

julia> isnothing(first_progenitor_sibling(trees[1]))
true
```
"""
function first_progenitor_sibling(node::LHaloNode)
    desc = descendant(node)
    isnothing(desc) && return nothing
    first = first_progenitor(desc)
    isnothing(first) && _throw_inconsistent_tree("the descendant of a halo has no progenitors")
    return first
end

"""
    prev_progenitor_sibling(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the previous progenitor sibling of the halo node, or `nothing` if there is none.

The previous progenitor sibling is the previous halo with the same descendant, in the order of the progenitors
given by the tree, which is not necessarily an order by mass.

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> prev_progenitor_sibling(trees[3]) == trees[2]
true

julia> isnothing(prev_progenitor_sibling(trees[2]))
true
```
"""
function prev_progenitor_sibling(node::LHaloNode)
    sibling = first_progenitor_sibling(node)
    (isnothing(sibling) || sibling == node) && return nothing
    while true
        next = next_progenitor_sibling(sibling)
        isnothing(next) && _throw_inconsistent_tree("a halo is not a progenitor of its descendant")
        next == node && return sibling
        sibling = next
    end
end

"""
    first_halo_in_fof(node::LHaloNode) -> LHaloNode

Returns the first halo in the friends-of-friends (FoF) group of the halo node.

The first halo in the FoF group is its main subhalo. For the main subhalo, it is the halo itself.

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> first_halo_in_fof(trees[7]) == trees[5]
true

julia> first_halo_in_fof(trees[5]) == trees[5]
true
```
"""
function first_halo_in_fof(node::LHaloNode)
    first = _node(node, node.first_halo_in_fof_group)
    isnothing(first) && _throw_inconsistent_tree("a halo has no first halo in its FoF group")
    return first
end

"""
    next_halo_in_fof(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the next halo in the FoF group of the halo node, or `nothing` if there is none.

The next halo is the next subhalo of the friends-of-friends group, in the order of the subhalos given by the
tree.

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> next_halo_in_fof(trees[5]) == trees[6]
true

julia> isnothing(next_halo_in_fof(trees[7]))
true
```
"""
next_halo_in_fof(node::LHaloNode) = _node(node, node.next_halo_in_fof_group)

"""
    prev_halo_in_fof(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the previous halo in the FoF group of the halo node, or `nothing` if there is none.

The previous halo is the previous subhalo of the friends-of-friends group, in the order of the subhalos given
by the tree.

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> prev_halo_in_fof(trees[6]) == trees[5]
true

julia> isnothing(prev_halo_in_fof(trees[5]))
true
```
"""
function prev_halo_in_fof(node::LHaloNode)
    sibling = first_halo_in_fof(node)
    sibling == node && return nothing
    while true
        next = next_halo_in_fof(sibling)
        isnothing(next) && _throw_inconsistent_tree("a halo is not in the FoF group of its first halo in FoF")
        next == node && return sibling
        sibling = next
    end
end


# The iterators over the relations of a merger tree node hold that node, and are shown as the calls that
# create them.
struct FirstProgenitors{N<:LHaloNode}
    node::N
    self::Bool
end

struct Descendants{N<:LHaloNode}
    node::N
    self::Bool
end

struct DirectProgenitors{N<:LHaloNode}
    node::N
end

struct ProgenitorSiblings{N<:LHaloNode}
    node::N
end

const NodeIterator{N} = Union{FirstProgenitors{N},Descendants{N},DirectProgenitors{N},ProgenitorSiblings{N}}

Base.eltype(::Type{<:NodeIterator{N}}) where {N} = N
Base.IteratorSize(::Type{<:NodeIterator}) = Base.SizeUnknown()

# The first node of the iterator, and the node that follows `node`.
_first_node(S::FirstProgenitors) = S.self ? S.node : first_progenitor(S.node)
_first_node(S::Descendants) = S.self ? S.node : descendant(S.node)
_first_node(S::DirectProgenitors) = first_progenitor(S.node)
_first_node(S::ProgenitorSiblings) = next_progenitor_sibling(S.node)
_next_node(::FirstProgenitors, node) = first_progenitor(node)
_next_node(::Descendants, node) = descendant(node)
_next_node(::Union{DirectProgenitors,ProgenitorSiblings}, node) = next_progenitor_sibling(node)

Base.iterate(S::NodeIterator, node=_first_node(S)) = isnothing(node) ? nothing : (node, _next_node(S, node))

_function_name(S::FirstProgenitors) = S.self ? "first_progenitors_and_self" : "first_progenitors"
_function_name(S::Descendants) = S.self ? "descendants_and_self" : "descendants"
_function_name(::DirectProgenitors) = "direct_progenitors"
_function_name(::ProgenitorSiblings) = "progenitor_siblings"

function Base.show(io::IO, S::NodeIterator)
    print(io, _function_name(S), "(")
    show(io, S.node)
    print(io, ")")
    return nothing
end

"""
    first_progenitors(node::LHaloNode)

Returns an iterator over the main progenitors of the halo node, back in time, i.e., over its first progenitor,
the first progenitor of that one, and so on.


Also see [`first_progenitors_and_self`](@ref).

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> first_progenitors(trees[1])
first_progenitors(LHaloNode 1 (snapnum 5, filenr 0, subhalo_index 0))

julia> [node.snapnum for node in first_progenitors(trees[1])]
4-element Vector{Int32}:
 4
 3
 2
 1
```
"""
first_progenitors(node::LHaloNode) = FirstProgenitors(node, false)

"""
    first_progenitors_and_self(node::LHaloNode)

Returns an iterator over the halo node and its main progenitors, back in time.


Also see [`first_progenitors`](@ref).

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> [node.snapnum for node in first_progenitors_and_self(trees[1])]
5-element Vector{Int32}:
 5
 4
 3
 2
 1
```
"""
first_progenitors_and_self(node::LHaloNode) = FirstProgenitors(node, true)

"""
    descendants(node::LHaloNode)

Returns an iterator over the descendants of the halo node, forward in time, i.e., over its descendant, the
descendant of that one, and so on.


Also see [`descendants_and_self`](@ref).

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> [node.snapnum for node in descendants(trees[11])]
4-element Vector{Int32}:
 2
 3
 4
 5
```
"""
descendants(node::LHaloNode) = Descendants(node, false)

"""
    descendants_and_self(node::LHaloNode)

Returns an iterator over the halo node and its descendants, forward in time.


Also see [`descendants`](@ref).

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> [node.snapnum for node in descendants_and_self(trees[11])]
5-element Vector{Int32}:
 1
 2
 3
 4
 5
```
"""
descendants_and_self(node::LHaloNode) = Descendants(node, true)

"""
    direct_progenitors(node::LHaloNode)

Returns an iterator over all progenitors of the halo node, starting with its main progenitor and continuing in
the order of the progenitors given by the tree.


Also see [`progenitor_siblings`](@ref).

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> [node.subhalo_index for node in direct_progenitors(trees[2])]
3-element Vector{Int32}:
 0
 1
 2
```
"""
direct_progenitors(node::LHaloNode) = DirectProgenitors(node)

"""
    progenitor_siblings(node::LHaloNode)

Returns an iterator over the progenitor siblings that follow the halo node in the order of the progenitors
given by the tree, i.e., over the halos with the same descendant from its next progenitor sibling on.


Also see [`direct_progenitors`](@ref).

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> [node.subhalo_index for node in progenitor_siblings(trees[5])]
2-element Vector{Int32}:
 1
 2
```
"""
progenitor_siblings(node::LHaloNode) = ProgenitorSiblings(node)
