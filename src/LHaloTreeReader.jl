module LHaloTreeReader

using MergerTreeInterface:
    MergerTreeInterface,
    AbstractMergerTreeNode,
    first_progenitor,
    descendant,
    next_progenitor_sibling,
    get_tree,
    first_halo_in_fof,
    next_halo_in_fof,
    first_progenitor_sibling,
    prev_progenitor_sibling,
    prev_halo_in_fof,
    first_progenitors,
    first_progenitors_and_self,
    descendants,
    descendants_and_self,
    direct_progenitors,
    progenitor_siblings,
    halos_in_fof,
    nodes_in_tree,
    main_branch,
    read_tree
using StaticArrays: SVector

include("trees.jl")
include("reading.jl")
include("simulation.jl")
include("traversing.jl")
include("check.jl")

export LHaloTree,
    read_tree, write_tree, ntrees, tree_index, extract_tree, check_tree, get_halonode, get_haloid

# the functions of MergerTreeInterface
export first_progenitor,
    descendant,
    next_progenitor_sibling,
    get_tree,
    first_halo_in_fof,
    next_halo_in_fof,
    first_progenitor_sibling,
    prev_progenitor_sibling,
    prev_halo_in_fof,
    first_progenitors,
    first_progenitors_and_self,
    descendants,
    descendants_and_self,
    direct_progenitors,
    progenitor_siblings,
    halos_in_fof,
    nodes_in_tree,
    main_branch

public LHaloNode, AbstractLHaloNodeData, LHaloNodeData, LHaloNodeDataMasstab

end
