# The node with the index `ind` stored in the halo data of `node`, or `nothing` for the index -1.
function _node(node::LHaloNode, ind)
    ind == -1 && return nothing
    tree = getfield(node, :tree)
    return LHaloNode(tree, ind + _offset(tree))
end

_throw_inconsistent_tree(msg) = throw(ErrorException("inconsistent merger tree: $msg"))

"""
    first_progenitor(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the first or main progenitor of the halo node, or `nothing` if it does not exist.

The progenitor is not necessarily from the immediate previous snapshot of the passed halo.

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> first_progenitor(tree[2]) == tree[5]
true

julia> first_progenitor(tree[2]).snapnum
3

julia> isnothing(first_progenitor(tree[4]))
true
```
"""
first_progenitor(node::LHaloNode) = _node(node, node.first_progenitor)

"""
    descendant(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the descendant of the halo node, or `nothing` if it does not exist.

The descendant is not necessarily from the immediate next snapshot of the passed halo.

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> descendant(tree[5]) == tree[2]
true

julia> isnothing(descendant(tree[1]))
true
```
"""
descendant(node::LHaloNode) = _node(node, node.descendant)

"""
    next_progenitor_sibling(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the next progenitor sibling of the halo node, or `nothing` if it does not exist.

Next progenitor sibling means the next halo with the same descendant as the passed halo node, in the order of the
progenitors given by the tree, which is not necessarily an order by mass.
The sibling progenitor is not necessarily from the same snapshot as the passed halo.

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> next_progenitor_sibling(tree[2]) == tree[3]
true

julia> isnothing(next_progenitor_sibling(tree[4]))
true
```
"""
next_progenitor_sibling(node::LHaloNode) = _node(node, node.next_progenitor)

"""
    first_progenitor_sibling(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the first or main progenitor sibling of the halo node, or `nothing` if it does not exist.

First progenitor sibling means the first or main progenitor of the descendant of the passed halo node, i.e., the
halo that the passed halo merged into. The first sibling of the main progenitor is the halo itself.
The sibling progenitor is not necessarily from the same snapshot as the passed halo.

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> first_progenitor_sibling(tree[4]) == tree[2]
true

julia> first_progenitor_sibling(tree[2]) == tree[2]
true

julia> isnothing(first_progenitor_sibling(tree[1]))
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

Returns the previous progenitor sibling of the halo node, or `nothing` if it does not exist.

Previous progenitor sibling means the previous halo with the same descendant as the passed halo node, in the order
of the progenitors given by the tree, which is not necessarily an order by mass.
The sibling progenitor is not necessarily from the same snapshot as the passed halo.

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> prev_progenitor_sibling(tree[3]) == tree[2]
true

julia> isnothing(prev_progenitor_sibling(tree[2]))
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

Returns the first halo in the FoF group of the halo node.

First halo in FoF group means the main subhalo of the friends-of-friends group or halo. The first halo in the
FoF group of the main subhalo is the halo itself.

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> first_halo_in_fof(tree[7]) == tree[5]
true

julia> first_halo_in_fof(tree[5]) == tree[5]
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

Returns the next halo in the FoF group of the halo node, or `nothing` if it does not exist.

Next halo in FoF group means the next subhalo of the friends-of-friends group or halo, in the order of the subhalos
given by the tree.

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> next_halo_in_fof(tree[5]) == tree[6]
true

julia> isnothing(next_halo_in_fof(tree[7]))
true
```
"""
next_halo_in_fof(node::LHaloNode) = _node(node, node.next_halo_in_fof_group)

"""
    prev_halo_in_fof(node::LHaloNode) -> Union{LHaloNode,Nothing}

Returns the previous halo in the FoF group of the halo node, or `nothing` if it does not exist.

Previous halo in FoF group means the previous subhalo of the friends-of-friends group or halo, in the order of the
subhalos given by the tree.

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> prev_halo_in_fof(tree[6]) == tree[5]
true

julia> isnothing(prev_halo_in_fof(tree[5]))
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


# The iterators over the relations of a merger tree node hold that node, and are shown as the calls that create them.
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

Returns an iterator over the respective first progenitors of the passed halo node back through the snapshots.

Note it is possible that snapshots are skipped from one halo to its progenitor due to halos not always
being identified in all snapshots.

Also see [`first_progenitors_and_self`](@ref).

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> first_progenitors(tree[1])
first_progenitors(LHaloNode 1 (snapnum 5, filenr 0, subhalo_index 0))

julia> [node.snapnum for node in first_progenitors(tree[1])]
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

Returns an iterator over the halo node and its respective first progenitors back through the snapshots.

Note it is possible that snapshots are skipped from one halo to its progenitor due to halos not always
being identified in all snapshots.

Also see [`first_progenitors`](@ref).

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> [node.snapnum for node in first_progenitors_and_self(tree[1])]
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

Returns an iterator over the respective descendants of the passed halo node forward through the snapshots.

Note it is possible that snapshots are skipped from one halo to its descendant due to halos not always
being identified in all snapshots.

Also see [`descendants_and_self`](@ref).

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> [node.snapnum for node in descendants(tree[11])]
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

Returns an iterator over the halo node and its respective descendants forward through the snapshots.

Note it is possible that snapshots are skipped from one halo to its descendant due to halos not always
being identified in all snapshots.

Also see [`descendants`](@ref).

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> [node.snapnum for node in descendants_and_self(tree[11])]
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

Returns an iterator over all direct progenitors of the passed halo node, starting with its first or main progenitor
and continuing in the order of the progenitors given by the tree.

Note it is possible that not all direct progenitors are from the same snapshot due to halos not always
being identified in all snapshots.

Also see [`progenitor_siblings`](@ref).

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> [node.subhalo_index for node in direct_progenitors(tree[2])]
3-element Vector{Int32}:
 0
 1
 2
```
"""
direct_progenitors(node::LHaloNode) = DirectProgenitors(node)

"""
    progenitor_siblings(node::LHaloNode)

Returns an iterator over the progenitor siblings that follow the passed halo node in the order of the progenitors
given by the tree, i.e., the halos with the same descendant from its next progenitor sibling on.

Note it is possible that not all progenitor siblings are from the same snapshot as the passed halo due to halos
not always being identified in all snapshots.

Also see [`direct_progenitors`](@ref).

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> [node.subhalo_index for node in progenitor_siblings(tree[5])]
2-element Vector{Int32}:
 1
 2
```
"""
progenitor_siblings(node::LHaloNode) = ProgenitorSiblings(node)
