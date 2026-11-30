"""
    check_tree(trees::LHaloTree)

Checks that the merger trees are consistent and throws an `ErrorException` that describes the first problem
found otherwise.

The error messages number the trees and halos within the [`LHaloTree`](@ref), starting at 1, i.e., halo `i` is
`trees[i]`.

It checks that the type parameter `O` of the [`LHaloTree`](@ref) is 0 or 1, that there are as many starts of
trees as numbers of halos of trees, that the numbers of halos of the trees are non-negative and add up to the
number of halos, with the trees one after the other in `halos`, and for each tree that
- the indices stored in the halo data are -1 or indices of halos of the same tree,
- every halo has a first halo in its FoF group,
- the descendant of every halo is at a later snapshot,
- halos without a descendant have no next progenitor,
- the progenitors of every halo, from its first progenitor on through the next progenitors, are exactly the
  halos with that descendant, and
- the halos of every FoF group, from its first halo on through the next halos in the group, are exactly the
  halos with that first halo in their FoF group, all at the same snapshot.

For trees that pass the checks, the traversal functions
- return only halos of the same tree,
- throw no errors about inconsistent trees, and
- end after a finite number of steps.

# Examples
```jldoctest
julia> trees = read_tree("treedata/trees_005.0");

julia> check_tree(trees)

julia> check_tree(read_tree("treedata/trees_005.0"; itree=2))
```
"""
function check_tree(trees::LHaloTree)
    _check_layout(trees)
    for k in eachindex(trees.tree_nhalos)
        start = Int(trees.tree_halostart[k])
        _check_single_tree(trees.halos, start:(start + trees.tree_nhalos[k] - 1), _offset(trees), k)
    end
    return nothing
end

_throw_check_error(k, msg) = throw(ErrorException("inconsistent merger tree $k: $msg"))

function _check_layout(trees::LHaloTree)
    _offset(trees) in (0, 1) || throw(
        ErrorException(
            "inconsistent merger trees: the offset of the indices is $(_offset(trees)) instead of 0 or 1",
        ),
    )
    length(trees.tree_halostart) == length(trees.tree_nhalos) || throw(
        ErrorException(
            "inconsistent merger trees: there are $(length(trees.tree_halostart)) starts of trees, but " *
            "$(length(trees.tree_nhalos)) numbers of halos of trees",
        ),
    )
    start = 1
    for k in eachindex(trees.tree_nhalos, trees.tree_halostart)
        trees.tree_nhalos[k] >= 0 || _throw_check_error(k, "the number of halos is negative")
        trees.tree_halostart[k] == start ||
            _throw_check_error(k, "the tree starts at halo $(trees.tree_halostart[k]) instead of halo $start")
        start += trees.tree_nhalos[k]
    end
    start - 1 == length(trees.halos) || throw(
        ErrorException(
            "inconsistent merger trees: the numbers of halos of the trees add up to $(start - 1) " *
            "instead of the number of halos $(length(trees.halos))",
        ),
    )
    return nothing
end

function _check_stored_index(stored, name, i, range, offset, k)
    stored == -1 ||
        stored + offset in range ||
        _throw_check_error(
            k,
            "halo $i refers to halo $(stored + offset) in the field $name, which is outside of its tree",
        )
    return nothing
end

# Checks the tree `k` with the halos `halos[range]`, whose stored indices plus `offset` are indices into
# `halos`.
function _check_single_tree(halos, range, offset, k)
    index(stored) = stored == -1 ? 0 : stored + offset

    for i in range
        h = halos[i]
        _check_stored_index(h.descendant, :descendant, i, range, offset, k)
        _check_stored_index(h.first_progenitor, :first_progenitor, i, range, offset, k)
        _check_stored_index(h.next_progenitor, :next_progenitor, i, range, offset, k)
        _check_stored_index(h.first_halo_in_fof_group, :first_halo_in_fof_group, i, range, offset, k)
        _check_stored_index(h.next_halo_in_fof_group, :next_halo_in_fof_group, i, range, offset, k)
        h.first_halo_in_fof_group == -1 && _throw_check_error(k, "halo $i has no first halo in its FoF group")
        h.descendant == -1 &&
            h.next_progenitor != -1 &&
            _throw_check_error(k, "halo $i has a next progenitor, but no descendant")
        desc = index(h.descendant)
        desc == 0 ||
            halos[desc].snapnum > h.snapnum ||
            _throw_check_error(k, "the descendant $desc of halo $i is not at a later snapshot")
    end

    # every halo with a descendant appears once among the progenitors of its descendant
    nprogenitors = 0
    for i in range
        j = index(halos[i].first_progenitor)
        while j != 0
            index(halos[j].descendant) == i ||
                _throw_check_error(k, "halo $j is a progenitor of halo $i, but its descendant is not halo $i")
            nprogenitors += 1
            nprogenitors > length(range) && _throw_check_error(
                k,
                "the progenitors of halo $i form a cycle through their next progenitors",
            )
            j = index(halos[j].next_progenitor)
        end
    end
    nprogenitors == count(i -> halos[i].descendant != -1, range) ||
        _throw_check_error(k, "not every halo with a descendant is among the progenitors of its descendant")

    # every halo appears once in the FoF group of its first halo in the group
    nfof = 0
    for i in range
        index(halos[i].first_halo_in_fof_group) == i || continue
        j = i
        while j != 0
            index(halos[j].first_halo_in_fof_group) == i || _throw_check_error(
                k,
                "halo $j is in the FoF group of halo $i, but its first halo in FoF is not halo $i",
            )
            halos[j].snapnum == halos[i].snapnum ||
                _throw_check_error(k, "halo $j is in the FoF group of halo $i, but at a different snapshot")
            nfof += 1
            nfof > length(range) && _throw_check_error(
                k,
                "the halos of the FoF group of halo $i form a cycle through their next halos",
            )
            j = index(halos[j].next_halo_in_fof_group)
        end
    end
    nfof == length(range) ||
        _throw_check_error(k, "not every halo is in the FoF group of its first halo in FoF")

    return nothing
end
