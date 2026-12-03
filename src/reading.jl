"""
    read_tree(LHaloTree, filename)
    read_tree(LHaloTree, dir, snapnum::Integer)

Reads a file of merger trees created by `L-HaloTree` and returns a [`LHaloTree`](@ref).

The second method reads the file `dir/treedata/trees_<snapnum>.<ifile>`.

By default, all trees of the file are read; with the keyword argument `itree`, only that tree is read. The
indices stored in the halo data, e.g., `first_progenitor`, are converted from 0-based indices within the trees
into 1-based indices into the halos of the returned [`LHaloTree`](@ref).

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
julia> trees = read_tree(LHaloTree, "treedata/trees_005.0")
LHaloTree with 2 trees and 14 nodes

julia> trees[2].snapnum
4

julia> read_tree(LHaloTree, "treedata/trees_005.0"; itree=2)
LHaloTree with 1 tree and 3 nodes
```
"""
function MergerTreeInterface.read_tree(
    ::Type{LHaloTree},
    dir,
    snapnum::Integer;
    orig::Bool=false,
    ifile::Integer=0,
    snapdigits::Integer=3,
    itree::Union{Integer,Nothing}=nothing,
    verbose::Bool=false,
)
    treefile = _get_treefile(dir, snapnum; orig, ifile, snapdigits)
    return read_tree(LHaloTree, treefile; itree, verbose)
end


function MergerTreeInterface.read_tree(
    ::Type{LHaloTree},
    treefile;
    itree::Union{Integer,Nothing}=nothing,
    verbose::Bool=false,
)
    return open(treefile) do f
        ntrees = read(f, Int32)
        tot_nhalos = read(f, Int32)
        # the numbers of halos per tree have to fit into the file before they are allocated
        (ntrees >= 0 && tot_nhalos >= 0 && 8 + 4 * Int(ntrees) <= filesize(treefile)) ||
            throw(ArgumentError("$treefile: invalid header with $ntrees trees and $tot_nhalos halos"))
        verbose && @info "Reading $ntrees trees with $tot_nhalos halos"

        tree_nhalos = read!(f, Vector{Int32}(undef, ntrees))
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

"""
    write_tree(filename, trees::LHaloTree)

Writes the merger trees to the file `filename` in the format of `L-HaloTree` and returns `filename`.

The indices in the halo data are converted back into 0-based indices within the trees, so that
[`read_tree`](@ref) reads the same trees from the file.

# Examples
```jldoctest
julia> trees = read_tree(LHaloTree, "treedata/trees_005.0");

julia> file = write_tree(tempname(), trees);

julia> read_tree(LHaloTree, file) == trees
true
```
"""
function write_tree(filename, trees::LHaloTree)
    open(filename, "w") do f
        write(f, Int32(ntrees(trees)), Int32(length(trees.halos)), trees.tree_nhalos)
        # the halos of each tree are converted in a buffer for the largest tree
        buffer = similar(trees.halos, maximum(trees.tree_nhalos; init=0))
        for k in eachindex(trees.tree_halostart, trees.tree_nhalos)
            start = Int(trees.tree_halostart[k])
            halos = view(buffer, 1:trees.tree_nhalos[k])
            copyto!(halos, view(trees.halos, start:(start + trees.tree_nhalos[k] - 1)))
            write(f, _shift_indices!(halos, -start))
        end
    end
    return filename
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
    return LHaloTree{T}(halos, tree_halostart, tree_nhalos)
end

# Reads the tree `itree`, whose halos follow those of the trees before it.
function _read_single_tree(f, ::Type{T}, tree_nhalos, itree) where {T}
    skip(f, sizeof(T) * sum(Int, view(tree_nhalos, 1:(itree - 1)); init=0))
    nhalos = tree_nhalos[itree]
    halos = read!(f, Vector{T}(undef, nhalos))
    _shift_indices!(halos, 1)
    return LHaloTree{T}(halos, Int32[1], Int32[nhalos])
end


function _get_treefile(dir, snapnum::Integer; orig=false, ifile=0, snapdigits=3)
    troot = orig ? "treedata.orig" : "treedata"
    padded = lpad(snapnum, snapdigits, "0")
    return joinpath(dir, troot, "trees_$padded.$ifile")
end


# Converts the 0-based indices within the trees stored in `halos` into 1-based indices into `halos`, and fills
# `tree_halostart` with the index of the first halo of each tree.
function _convert_to_global_indices!(tree_halostart, halos, tree_nhalos)
    start = 1
    for k in eachindex(tree_halostart, tree_nhalos)
        tree_halostart[k] = start
        n = tree_nhalos[k]
        _shift_indices!(view(halos, start:(start + n - 1)), start)
        start += n
    end
    return nothing
end

# Adds `shift` to the indices stored in the halo data that are not -1.
function _shift_indices!(halos::AbstractVector{<:AbstractLHaloNodeData}, shift)
    for i in eachindex(halos)
        halos[i] = _with_shifted_indices(halos[i], shift)
    end
    return halos
end

# The halo data with `shift` added to the five indices that are not -1, i.e., the first five fields.
function _with_shifted_indices(h::T, shift) where {T<:AbstractLHaloNodeData}
    return T(
        ntuple(k -> k <= 5 ? _shifted_index(getfield(h, k), shift) : getfield(h, k), Val(fieldcount(T)))...,
    )
end

_shifted_index(index::Int32, shift) = index == -1 ? index : index + Int32(shift)
