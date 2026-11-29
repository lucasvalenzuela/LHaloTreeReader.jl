"""
    abstract type AbstractLHaloNodeData end

Abstract type for the data of a halo in a merger tree of `L-HaloTree`.
"""
abstract type AbstractLHaloNodeData end

# Both structs have the fields of the standard format of L-HaloTree, and LHaloNodeDataMasstab has the additional field
# submasstab. It is spliced in as `$(extra_fields...)` so that the struct bodies contain only field declarations: an
# empty tuple expression in place of the additional field would remove the default constructors.
for (H, extra_fields) in ((:LHaloNodeData, ()), (:LHaloNodeDataMasstab, (:(submasstab::SVector{6,Float32}),)))
    @eval begin
        struct $H <: AbstractLHaloNodeData
            descendant::Int32
            first_progenitor::Int32
            next_progenitor::Int32
            first_halo_in_fof_group::Int32
            next_halo_in_fof_group::Int32
            len::Int32
            m_mean200::Float32
            m_crit200::Float32
            m_tophat::Float32
            pos::SVector{3,Float32}
            vel::SVector{3,Float32}
            veldisp::Float32
            vmax::Float32
            spin::SVector{3,Float32}
            most_bound_id::UInt64
            snapnum::Int32
            filenr::Int32
            subhalo_index::Int32
            subhalf_mass::Float32
            $(extra_fields...)
        end
    end
end

@doc """
    struct LHaloNodeData <: AbstractLHaloNodeData
        descendant::Int32
        first_progenitor::Int32
        next_progenitor::Int32
        first_halo_in_fof_group::Int32
        next_halo_in_fof_group::Int32
        len::Int32
        m_mean200::Float32
        m_crit200::Float32
        m_tophat::Float32
        pos::SVector{3,Float32}
        vel::SVector{3,Float32}
        veldisp::Float32
        vmax::Float32
        spin::SVector{3,Float32}
        most_bound_id::UInt64
        snapnum::Int32
        filenr::Int32
        subhalo_index::Int32
        subhalf_mass::Float32
    end

Data of a halo in the standard format of `L-HaloTree`.

The first five fields are the indices of related halos, -1 for none. In the file, they are 0-based indices within
the tree of the halo; [`read_tree`](@ref) converts them into 1-based indices into the halos of all trees of the
file, unless it reads a single tree.
""" LHaloNodeData

@doc """
    struct LHaloNodeDataMasstab <: AbstractLHaloNodeData
        ...
        submasstab::SVector{6,Float32}
    end

Same as [`LHaloNodeData`](@ref), with the additional last field `submasstab`, the masses of the subhalo by
particle type.
""" LHaloNodeDataMasstab

"""
    # LHaloTree is mutable so that the nodes hold a reference to it instead of a copy of its fields, and nodes of the same
# tree compare equal by the identity of the tree and their index.
mutable struct LHaloTree{H<:AbstractLHaloNodeData,O}
        const halos::Vector{H}
        const tree_halostart::Vector{Int32}
        const tree_nhalos::Vector{Int32}
    end

Merger trees read from a file created by `L-HaloTree` with [`read_tree`](@ref).

The halos of the trees are accessed as [`LHaloNode`](@ref)s by indexing into the tree: `tree[i]` is the node
of the halo `tree.halos[i]`. [`keys`](@extref Base.keys) returns the indices of all halos, e.g., to loop over them,
and [`length`](@extref Base.length) the number of halos of all trees; [`ntrees`](@ref) returns the number of
trees.

# Fields
| Name             | Meaning                                                                                  |
| :--------------- | :--------------------------------------------------------------------------------------- |
| `halos`          | data of the halos of all trees, one tree after the other                                 |
| `tree_halostart` | index into `halos` of the first halo of each tree                                        |
| `tree_nhalos`    | number of halos of each tree                                                             |

The type parameter `O` is the number added to the indices stored in the halo data to obtain the indices into
`halos`.
"""
mutable struct LHaloTree{H<:AbstractLHaloNodeData,O}
    const halos::Vector{H}
    const tree_halostart::Vector{Int32}
    const tree_nhalos::Vector{Int32}
end

# The offset is a type parameter so that the compiler can fold it into the index arithmetic of each step of a
# traversal.
_offset(::LHaloTree{H,O}) where {H,O} = O

"""
    struct LHaloNode{T<:LHaloTree}
        tree::T
        index::Int
    end

Node of the halo with index `index` in the merger trees `tree`, obtained with `tree[index]`.

The properties of the node are the fields of the halo data, e.g., `node.snapnum` for the snapshot number of the
halo (see [`LHaloNodeData`](@ref)). The fields `tree` and `index` of the node itself are therefore not
properties: they are accessed with [`getfield`](@extref Core.getfield), e.g., `getfield(node, :index)`.
"""
struct LHaloNode{T<:LHaloTree}
    tree::T
    index::Int
end


Base.broadcastable(h::AbstractLHaloNodeData) = Ref(h)

function Base.show(io::IO, ::MIME"text/plain", h::AbstractLHaloNodeData)
    print(io, nameof(typeof(h)), ":")
    _show_fields(io, h)
    return nothing
end

# Lists the fields of the halo data, one per line.
function _show_fields(io::IO, h::AbstractLHaloNodeData)
    names = fieldnames(typeof(h))
    width = maximum(length ∘ string, names)
    for name in names
        print(io, "\n  ", rpad(name, width), " = ")
        show(IOContext(io, :compact => true), getfield(h, name))
    end
    return nothing
end


Base.broadcastable(tree::LHaloTree) = Ref(tree)

"""
    ntrees(tree::LHaloTree) -> Int

Returns the number of trees of the [`LHaloTree`](@ref).

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> ntrees(tree)
2

julia> ntrees(read_tree(treefile; itree=2))
1
```
"""
ntrees(tree::LHaloTree) = length(tree.tree_nhalos)

Base.length(tree::LHaloTree) = length(tree.halos)
Base.keys(tree::LHaloTree) = keys(tree.halos)
Base.firstindex(tree::LHaloTree) = firstindex(tree.halos)
Base.lastindex(tree::LHaloTree) = lastindex(tree.halos)

function Base.getindex(tree::LHaloTree, i::Integer)
    checkbounds(tree.halos, i)
    return LHaloNode(tree, Int(i))
end

function Base.show(io::IO, tree::LHaloTree)
    n = ntrees(tree)
    nhalos = length(tree.halos)
    print(
        io,
        "LHaloTree with ",
        n,
        n == 1 ? " tree" : " trees",
        " and ",
        nhalos,
        nhalos == 1 ? " halo" : " halos",
    )
    return nothing
end


Base.broadcastable(node::LHaloNode) = Ref(node)

# The halo data of the node; its fields are the properties of the node.
_data(node::LHaloNode) = getfield(node, :tree).halos[getfield(node, :index)]

Base.getproperty(node::LHaloNode, prop::Symbol) = getfield(_data(node), prop)
Base.propertynames(node::LHaloNode) = fieldnames(eltype(getfield(node, :tree).halos))

function Base.show(io::IO, node::LHaloNode)
    print(io, "LHaloNode ", getfield(node, :index), " (snapnum ", node.snapnum, ", filenr ", node.filenr)
    print(io, ", subhalo_index ", node.subhalo_index, ")")
    return nothing
end

function Base.show(io::IO, ::MIME"text/plain", node::LHaloNode)
    print(io, "LHaloNode ", getfield(node, :index), " of ", getfield(node, :tree), ":")
    _show_fields(io, _data(node))
    return nothing
end


"""
    tree_index(node::LHaloNode) -> Int

Returns the index of the tree that contains the halo node, i.e., its position among the trees of the
[`LHaloTree`](@ref) of the node, starting at 1. It is the index `itree` with which [`read_tree`](@ref) reads only that
tree.

For a tree read with `read_tree(file; itree)`, this is 1.

# Examples
```jldoctest
julia> tree = read_tree(treefile);

julia> tree_index(tree[2])
1

julia> tree_index(tree[13])
2
```
"""
tree_index(node::LHaloNode) = searchsortedlast(getfield(node, :tree).tree_halostart, getfield(node, :index))

"""
    extract_tree(node::LHaloNode) -> LHaloTree

Returns a copy of the tree that contains the halo node, which is the same as reading only that tree from the file
with `read_tree(file; itree)`.

# Examples
```jldoctest
julia> tree = read_tree(treefile)
LHaloTree with 2 trees and 14 halos

julia> single = extract_tree(tree[13])
LHaloTree with 1 tree and 3 halos

julia> single.halos == read_tree(treefile; itree=2).halos
true
```
"""
function extract_tree(node::LHaloNode)
    tree = getfield(node, :tree)
    k = tree_index(node)
    start = Int(tree.tree_halostart[k])
    nhalos = tree.tree_nhalos[k]
    halos = tree.halos[start:(start + nhalos - 1)]
    # convert the stored indices into the 0-based indices within the tree
    _shift_indices!(halos, _offset(tree) - start)
    return LHaloTree{eltype(halos),1}(halos, Int32[1], Int32[nhalos])
end
