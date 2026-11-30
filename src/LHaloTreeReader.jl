module LHaloTreeReader

using StaticArrays: SVector

include("trees.jl")
include("reading.jl")
include("simulation.jl")
include("traversing.jl")
include("check.jl")

export read_tree,
    write_tree,
    ntrees,
    tree_index,
    extract_tree,
    check_tree,
    get_halonode,
    get_haloid,
    first_progenitor,
    descendant,
    next_progenitor_sibling,
    prev_progenitor_sibling,
    first_progenitor_sibling,
    first_progenitors,
    first_progenitors_and_self,
    descendants,
    descendants_and_self,
    direct_progenitors,
    progenitor_siblings,
    first_halo_in_fof,
    next_halo_in_fof,
    prev_halo_in_fof

public LHaloTree, LHaloNode, AbstractLHaloNodeData, LHaloNodeData, LHaloNodeDataMasstab

end
