"""
    abstract type AbstractLHaloNodeData end

Abstract type for the data of a halo in a merger tree of `L-HaloTree`.
"""
abstract type AbstractLHaloNodeData end

# Both structs have the fields of the standard format of L-HaloTree, and LHaloNodeDataMasstab has the
# additional field submasstab. It is spliced in as `$(extra_fields...)` so that the struct bodies contain only
# field declarations: an empty tuple expression in place of the additional field would remove the default
# constructors.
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

Data of a halo in the standard format of `L-HaloTree`, as stored in the file. The values are in the units of
the simulation output.

| Field                     | L-HaloTree name       | Meaning                                                |
|:--------------------------|:----------------------|:-------------------------------------------------------|
| `descendant`              | `Descendant`          | index of the descendant                                |
| `first_progenitor`        | `FirstProgenitor`     | index of the first or main progenitor                  |
| `next_progenitor`         | `NextProgenitor`      | index of the next progenitor of the same descendant    |
| `first_halo_in_fof_group` | `FirstHaloInFOFgroup` | index of the main subhalo of the FoF group             |
| `next_halo_in_fof_group`  | `NextHaloInFOFgroup`  | index of the next halo of the FoF group                |
| `len`                     | `Len`                 | number of particles of the subhalo                     |
| `m_mean200`               | `M_Mean200`           | mass for 200 times the mean density                    |
| `m_crit200`               | `M_Crit200`           | mass for 200 times the critical density                |
| `m_tophat`                | `M_TopHat`            | mass for the overdensity of top-hat collapse          |
| `pos`                     | `Pos`                 | position                                               |
| `vel`                     | `Vel`                 | velocity                                               |
| `veldisp`                 | `VelDisp`             | velocity dispersion                                    |
| `vmax`                    | `Vmax`                | maximum circular velocity                              |
| `spin`                    | `Spin`                | spin                                                   |
| `most_bound_id`           | `MostBoundID`         | ID of the most bound particle                          |
| `snapnum`                 | `SnapNum`             | snapshot number                                        |
| `filenr`                  | `FileNr`              | number of the file of the subhalo catalog              |
| `subhalo_index`           | `SubhaloIndex`        | 0-based index of the subhalo in that file              |
| `subhalf_mass`            | `SubHalfMass`         | `SubHalfMass` of the subhalo catalog                   |

The meaning of `SubHalfMass` is not documented for the format.

The first five fields are the indices of related halos, -1 for none. In the file, they are 0-based indices
within the tree of the halo. [`read_tree`](@ref) converts them into 1-based indices into the halos of the
[`LHaloTree`](@ref), i.e., of all trees of the file or of the single tree that it reads. To navigate between
halos, use the traversal functions such as [`first_progenitor`](@extref MergerTreeInterface.first_progenitor).
""" LHaloNodeData

@doc """
    struct LHaloNodeDataMasstab <: AbstractLHaloNodeData
        ...
        submasstab::SVector{6,Float32}
    end

Same as [`LHaloNodeData`](@ref), with the additional last field `submasstab`, the masses of the subhalo by
particle type.
""" LHaloNodeDataMasstab

# LHaloTree is mutable so that the nodes hold a reference to it instead of a copy of its fields, and nodes of
# the same trees compare equal by the identity of the trees and their index.
"""
    mutable struct LHaloTree{H<:AbstractLHaloNodeData}
        const halos::Vector{H}
        const tree_halostart::Vector{Int32}
        const tree_nhalos::Vector{Int32}
    end

All merger trees of a file created by `L-HaloTree`, or a single one of them, as read by [`read_tree`](@ref).

Indexing returns the [`LHaloNode`](@ref) of a halo: `trees[i]` is the node of the halo `trees.halos[i]`.
Iterating over an `LHaloTree` gives the nodes of all its halos in this order. [`keys`](@extref Base.keys)
returns the indices of all halos, and [`length`](@extref Base.length) their number. [`ntrees`](@ref) returns
the number of trees.

# Fields
| Name             | Meaning                                                                                 |
| :--------------- | :---------------------------------------------------------------------------------------|
| `halos`          | data of the halos of all trees, one tree after the other                                |
| `tree_halostart` | index into `halos` of the first halo of each tree                                       |
| `tree_nhalos`    | number of halos of each tree                                                            |

Two `LHaloTree`s are equal if they have the same type and the same fields, e.g., the result of
[`extract_tree`](@ref) and the same tree read with `itree`. Their nodes, however, are equal only if they refer
to the same halo of the same `LHaloTree` object.

"""
mutable struct LHaloTree{H<:AbstractLHaloNodeData}
    const halos::Vector{H}
    const tree_halostart::Vector{Int32}
    const tree_nhalos::Vector{Int32}
end

"""
    struct LHaloNode{T<:LHaloTree} <: MergerTreeInterface.AbstractMergerTreeNode
        tree::T
        index::Int
    end

Node of the halo with index `index` in the [`LHaloTree`](@ref) `tree`, as returned by `trees[index]`. A node
is a lightweight reference to a halo, from which the traversal functions such as
[`first_progenitor`](@extref MergerTreeInterface.first_progenitor) find the related halos. The node implements
the merger tree interface of
[MergerTreeInterface](https://github.com/lucasvalenzuela/MergerTreeInterface.jl), which provides the traversal
functions and iterators; [`get_tree`](@extref MergerTreeInterface.get_tree) returns `tree`, which holds all
trees read with the node.

The properties of the node are the fields of the halo data, e.g., `node.snapnum` for the snapshot number of
the halo (see [`LHaloNodeData`](@ref)). The indices among them are those stored in the halo data, so
`node.first_progenitor` is a number, while `first_progenitor(node)` is the node of the first progenitor. The
fields `tree` and `index` of the node itself are therefore not properties: they are accessed with
[`getfield`](@extref Core.getfield), e.g., `getfield(node, :index)`.
"""
struct LHaloNode{T<:LHaloTree} <: AbstractMergerTreeNode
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

function Base.:(==)(a::LHaloTree, b::LHaloTree)
    return typeof(a) == typeof(b) &&
           a.halos == b.halos &&
           a.tree_halostart == b.tree_halostart &&
           a.tree_nhalos == b.tree_nhalos
end

Base.hash(trees::LHaloTree, h::UInt) =
    hash(trees.tree_nhalos, hash(trees.tree_halostart, hash(trees.halos, hash(typeof(trees), h))))

"""
    ntrees(trees::LHaloTree) -> Int

Returns the number of trees of the [`LHaloTree`](@ref).

# Examples
```jldoctest
julia> trees = read_tree(LHaloTree, "treedata/trees_005.0");

julia> ntrees(trees)
2

julia> ntrees(read_tree(LHaloTree, "treedata/trees_005.0"; itree=2))
1
```
"""
ntrees(trees::LHaloTree) = length(trees.tree_nhalos)

Base.length(tree::LHaloTree) = length(tree.halos)
Base.keys(tree::LHaloTree) = keys(tree.halos)
Base.firstindex(tree::LHaloTree) = firstindex(tree.halos)
Base.lastindex(tree::LHaloTree) = lastindex(tree.halos)

function Base.getindex(tree::LHaloTree, i::Integer)
    checkbounds(tree.halos, i)
    return LHaloNode(tree, Int(i))
end

Base.eltype(::Type{T}) where {T<:LHaloTree} = LHaloNode{T}
Base.iterate(tree::LHaloTree, i=firstindex(tree)) =
    i > lastindex(tree) ? nothing : (LHaloNode(tree, i), i + 1)

function Base.show(io::IO, tree::LHaloTree)
    n = ntrees(tree)
    nnodes = length(tree.halos)
    print(
        io,
        "LHaloTree with ",
        n,
        n == 1 ? " tree" : " trees",
        " and ",
        nnodes,
        nnodes == 1 ? " node" : " nodes",
    )
    return nothing
end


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
[`LHaloTree`](@ref) of the node, starting at 1. It is the index `itree` with which [`read_tree`](@ref) reads
only that tree.

For a tree read with `read_tree(LHaloTree, file; itree)`, this is 1.

# Examples
```jldoctest
julia> trees = read_tree(LHaloTree, "treedata/trees_005.0");

julia> tree_index(trees[2])
1

julia> tree_index(trees[13])
2
```
"""
tree_index(node::LHaloNode) = searchsortedlast(getfield(node, :tree).tree_halostart, getfield(node, :index))

"""
    extract_tree(node::LHaloNode) -> LHaloTree

Returns a copy of the tree that contains the halo node, which is the same as reading only that tree from the
file with `read_tree(LHaloTree, file; itree)`.

# Examples
```jldoctest
julia> trees = read_tree(LHaloTree, "treedata/trees_005.0")
LHaloTree with 2 trees and 14 nodes

julia> single = extract_tree(trees[13])
LHaloTree with 1 tree and 3 nodes

julia> single == read_tree(LHaloTree, "treedata/trees_005.0"; itree=2)
true
```
"""
function extract_tree(node::LHaloNode)
    tree = getfield(node, :tree)
    k = tree_index(node)
    start = Int(tree.tree_halostart[k])
    nhalos = tree.tree_nhalos[k]
    halos = tree.halos[start:(start + nhalos - 1)]
    # convert the indices into 1-based indices within the tree
    _shift_indices!(halos, 1 - start)
    return LHaloTree{eltype(halos)}(halos, Int32[1], Int32[nhalos])
end
