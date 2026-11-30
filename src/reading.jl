"""
    read_tree(filename)
    read_tree(dir, snapnum::Integer)

Reads a file of merger trees created by `L-HaloTree` and returns a [`LHaloTree`](@ref).

The second method reads the file `dir/treedata/trees_<snapnum>.<ifile>`.

By default, all trees of the file are read, and the indices stored in the halo data, e.g., `first_progenitor`,
are converted from 0-based indices within the individual trees into 1-based indices into the vector of all
halos of the file. With the keyword argument `itree`, only that tree is read, and the indices are kept as they
are stored in the file.

The halo data are [`LHaloNodeData`](@ref)s for the standard format and [`LHaloNodeDataMasstab`](@ref)s for the
format that includes the subhalo mass table, which is determined from the size of the file. For a file without
halos, which fits both formats, they are `LHaloNodeData`s.

# Keyword Arguments
## Both methods
- `itree::Union{Integer,Nothing}=nothing`: index of the tree to read, i.e., its position among the trees of
  the file, starting at 1, or `nothing` to read all trees
- `verbose::Bool=false`: `true` to log the numbers of trees and halos

## Only second method
- `orig::Bool=false`: `true` if the directory within `dir` holding the trees is called `treedata.orig` instead
  of `treedata`
- `ifile::Integer=0`: number of the file
- `snapdigits::Integer=3`: number of digits of the snapshot number in the file name, including zero padding,
  e.g., 3 for `trees_037.0`

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0")
LHaloTree with 2 trees and 14 halos

julia> trees[2].snapnum
4

julia> read_tree("treedata/trees_005.0"; itree=2)
LHaloTree with 1 tree and 3 halos
```
"""
function read_tree(
    dir,
    snapnum::Integer;
    orig::Bool=false,
    ifile::Integer=0,
    snapdigits::Integer=3,
    itree::Union{Integer,Nothing}=nothing,
    verbose::Bool=false,
)
    treefile = _get_treefile(dir, snapnum; orig, ifile, snapdigits)
    return read_tree(treefile; itree, verbose)
end


function read_tree(treefile; itree::Union{Integer,Nothing}=nothing, verbose::Bool=false)
    return open(treefile) do f
        ntrees = read(f, Int32)
        tot_nhalos = read(f, Int32)
        # the numbers of halos per tree have to fit into the file before they are allocated
        (ntrees >= 0 && tot_nhalos >= 0 && 8 + 4 * Int(ntrees) <= filesize(treefile)) ||
            throw(ArgumentError("$treefile: invalid header with $ntrees trees and $tot_nhalos halos"))
        verbose && @info "Reading $ntrees trees with $tot_nhalos halos"

        tree_nhalos = read!(f, Vector{Int32}(undef, ntrees))
        # the conversion of the indices relies on non-negative numbers of halos per tree
        all(>=(0), tree_nhalos) ||
            throw(ArgumentError("$treefile: the numbers of halos per tree include negative numbers"))
        sum(Int, tree_nhalos; init=0) == tot_nhalos || throw(
            ArgumentError(
                "$treefile: the numbers of halos per tree add up to $(sum(Int, tree_nhalos; init=0)) " *
                "instead of the total number of halos $tot_nhalos",
            ),
        )

        T = _halonode_type(treefile, filesize(treefile) - position(f), tot_nhalos)
        isnothing(itree) && return _read_tree(f, T, tot_nhalos, tree_nhalos)

        itree in 1:ntrees ||
            throw(ArgumentError("$treefile: there is no tree $itree in the file, which has $ntrees trees"))
        return _read_single_tree(f, T, tree_nhalos, itree)
    end
end

# The type of the halo data of the file, determined from the number of bytes holding the halos: the standard
# format of L-HaloTree or the one with the subhalo mass table.
function _halonode_type(treefile, nbytes, tot_nhalos)
    nbytes == tot_nhalos * sizeof(LHaloNodeData) && return LHaloNodeData
    nbytes == tot_nhalos * sizeof(LHaloNodeDataMasstab) && return LHaloNodeDataMasstab
    throw(
        ArgumentError(
            "$treefile: the $nbytes bytes after the header do not hold $tot_nhalos halos of " *
            "$(sizeof(LHaloNodeData)) bytes (LHaloNodeData) or " *
            "$(sizeof(LHaloNodeDataMasstab)) bytes (LHaloNodeDataMasstab)",
        ),
    )
end

function _read_tree(f, ::Type{T}, tot_nhalos, tree_nhalos) where {T}
    halos = read!(f, Vector{T}(undef, tot_nhalos))
    tree_halostart = similar(tree_nhalos)
    _convert_to_global_indices!(tree_halostart, halos, tree_nhalos)
    return LHaloTree{T,0}(halos, tree_halostart, tree_nhalos)
end

# Reads the tree `itree`, whose halos follow those of the trees before it.
function _read_single_tree(f, ::Type{T}, tree_nhalos, itree) where {T}
    skip(f, sizeof(T) * sum(Int, view(tree_nhalos, 1:(itree - 1)); init=0))
    nhalos = tree_nhalos[itree]
    halos = read!(f, Vector{T}(undef, nhalos))
    return LHaloTree{T,1}(halos, Int32[1], Int32[nhalos])
end


function _get_treefile(dir, snapnum::Integer; orig=false, ifile=0, snapdigits=3)
    troot = orig ? "treedata.orig" : "treedata"
    padded = lpad(snapnum, snapdigits, "0")
    return joinpath(dir, troot, "trees_$padded.$ifile")
end


# Converts the 0-based indices within the trees stored in `halos` into 1-based indices into `halos`, and fills
# `tree_halostart` with the index of the first halo of each tree.
function _convert_to_global_indices!(tree_halostart, halos::Vector{T}, tree_nhalos) where {T}
    # the halo data are immutable, so their indices are changed through the halo data reinterpreted as Int32s
    halos_int32 = reinterpret(Int32, halos)
    nint32 = sizeof(T) ÷ 4

    start = 1
    ihalo = 1
    @inbounds for k in eachindex(tree_halostart, tree_nhalos)
        for _ in 1:tree_nhalos[k]
            _shift_stored_indices!(halos_int32, ihalo, start, nint32)
            ihalo += 1
        end

        tree_halostart[k] = start
        start += tree_nhalos[k]
    end

    return nothing
end

# Adds `shift` to the indices stored in the halo data that are not -1.
function _shift_indices!(halos::Vector{T}, shift) where {T<:AbstractLHaloNodeData}
    halos_int32 = reinterpret(Int32, halos)
    for ihalo in eachindex(halos)
        _shift_stored_indices!(halos_int32, ihalo, shift, sizeof(T) ÷ 4)
    end
    return halos
end

# Adds `shift` to the five indices at the beginning of the data of halo `ihalo` that are not -1, with the halo
# data reinterpreted as `nint32` Int32s per halo in `halos_int32`.
@inline function _shift_stored_indices!(halos_int32::AbstractVector{Int32}, ihalo, shift, nint32)
    offset = (ihalo - 1) * nint32
    @inbounds for k in 1:5
        index = offset + k
        val = halos_int32[index]
        if val != -1
            halos_int32[index] = val + shift
        end
    end

    return nothing
end
