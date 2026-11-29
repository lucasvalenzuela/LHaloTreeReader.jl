"""
    read_tree(filename)
    read_tree(dir, snapnum::Integer)

Reads a file of merger trees created by `L-HaloTree` and returns a [`LHaloTree`](@ref).

The second method reads the file `dir/treedata/trees_<snapnum>.<ifile>`.

The halo nodes are [`LHaloNodeData`](@ref)s for the standard format and [`LHaloNodeDataMasstab`](@ref)s for the format
that includes the subhalo mass table, which is determined from the size of the file.

# Keyword Arguments
## Both methods
- `global_indices::Bool=true`: `true` to convert the indices of the halo nodes into 1-based indices into the
  vector of all halos of the file; `false` to keep the 0-based indices within the individual trees, as they are
  stored in the file
- `verbose::Bool=false`: `true` to log the numbers of trees and halos

## Only second method
- `orig::Bool=false`: `true` if the directory within `dir` holding the trees is called `treedata.orig` instead of
  `treedata`
- `ifile::Integer=0`: number of the file
- `snapdigits::Integer=3`: number of digits of the snapshot number in the file name, including zero padding,
  e.g., 3 for `trees_037.0`
"""
function read_tree(
    dir,
    snapnum::Integer;
    orig=false,
    ifile=0,
    snapdigits=3,
    global_indices=true,
    verbose=false,
)
    treefile = _get_treefile(dir, snapnum; orig, ifile, snapdigits)
    read_tree(treefile; global_indices, verbose)
end


function read_tree(treefile; global_indices=true, verbose=false)
    return open(treefile) do f
        ntrees = read(f, Int32)
        tot_nhalos = read(f, Int32)
        (ntrees >= 0 && tot_nhalos >= 0) ||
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
        return _read_tree(f, T, ntrees, tot_nhalos, tree_nhalos, global_indices)
    end
end

# The halo node type of the file, determined from the number of bytes holding the halos: the
# standard L-HaloTree format or the one with the subhalo mass table.
function _halonode_type(treefile, nbytes, tot_nhalos)
    nbytes == tot_nhalos * sizeof(LHaloNodeData) && return LHaloNodeData
    nbytes == tot_nhalos * sizeof(LHaloNodeDataMasstab) && return LHaloNodeDataMasstab
    throw(
        ArgumentError(
            "$treefile: the $nbytes bytes after the header do not hold $tot_nhalos halos of " *
            "$(sizeof(LHaloNodeData)) bytes (LHaloNodeData) or $(sizeof(LHaloNodeDataMasstab)) bytes (LHaloNodeDataMasstab)",
        ),
    )
end

function _read_tree(f, ::Type{T}, ntrees, tot_nhalos, tree_nhalos, global_indices) where {T}
    tree_halostart = Vector{Int32}(undef, ntrees)
    tree = Vector{Int32}(undef, tot_nhalos)
    t_halos = read!(f, Vector{T}(undef, tot_nhalos))

    if global_indices
        _fill_tree_data_global_indices!(tree, tree_halostart, t_halos, ntrees, tree_nhalos)
    else
        _fill_tree_data!(tree, tree_halostart, ntrees, tree_nhalos)
    end

    return LHaloTree{T}(ntrees, tot_nhalos, tree_halostart, tree, tree_nhalos, t_halos, global_indices)
end


function _get_treefile(dir, snapnum::Integer; orig=false, ifile=0, snapdigits=3)
    troot = orig ? "treedata.orig" : "treedata"
    padded = lpad(snapnum, snapdigits, "0")
    return joinpath(dir, troot, "trees_$padded.$ifile")
end


function _fill_tree_data!(tree::Vector, tree_halostart::Vector, ntrees::Integer, tree_nhalos::Vector)
    istart = 1
    icount = 1
    @inbounds for i in 1:ntrees
        for _ in 1:tree_nhalos[i]
            tree[icount] = i
            icount += 1
        end

        tree_halostart[i] = istart
        istart += tree_nhalos[i]
    end

    return nothing
end

function _fill_tree_data_global_indices!(
    tree::Vector,
    tree_halostart::Vector,
    t_halos::Vector{T},
    ntrees::Integer,
    tree_nhalos::Vector,
) where {T<:AbstractLHaloNodeData}

    # shift indices to be global and not just tree internal
    # set up 32-bit reinterpretation of the halo vector since LHaloNodeDataMasstab is unmutable
    t_halos_int32 = reinterpret(Int32, t_halos)
    T_elements_int32 = sizeof(T) ÷ 4

    istart = 1
    icount = 1
    @inbounds for i in 1:ntrees
        for _ in 1:tree_nhalos[i]
            # the 0-based first 32-bit index of t_halos[icount]
            _add_istart!(t_halos_int32, icount, istart, T_elements_int32)

            tree[icount] = i
            icount += 1
        end

        tree_halostart[i] = istart
        istart += tree_nhalos[i]
    end

    return nothing
end

@inline function _add_istart!(t_halos_int32::AbstractVector{Int32}, icount, istart, T_elements_int32)
    baseindex = (icount - 1) * T_elements_int32
    @inbounds for fieldindex in 1:5
        index = baseindex + fieldindex
        val = t_halos_int32[index]
        if val != -1
            t_halos_int32[index] = val + istart
        end
    end

    return nothing
end
