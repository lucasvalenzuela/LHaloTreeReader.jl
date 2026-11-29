```@meta
CurrentModule = LHaloTreeReader
```

# Merger Trees

## Reading

```@docs
read_tree
```

## Structs

```@docs
AbstractLHaloNodeData
LHaloNodeData
LHaloNodeDataMasstab
LHaloTree
LHaloTreeNode
```

## Trees of nodes

```@docs
tree_number
extract_tree
```

## Methods

The following methods are to be used in connection with [`GadgetIO`](https://github.com/LudwigBoess/GadgetIO.jl):

```@docs
get_halonode
get_haloid
```

## Traversing

```@docs
first_progenitor
descendant
first_progenitor_sibling
next_progenitor_sibling
prev_progenitor_sibling
first_halo_in_fof
next_halo_in_fof
prev_halo_in_fof
```

## Traverse Iteration

```@docs
first_progenitors
first_progenitors_and_self
descendants
descendants_and_self
direct_progenitors
progenitor_siblings
```
