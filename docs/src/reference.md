```@meta
CurrentModule = LHaloTreeReader
```

# Reference

## Reading and Writing

```@docs
read_tree
write_tree
```

## Types

```@docs
AbstractLHaloNodeData
LHaloNodeData
LHaloNodeDataMasstab
LHaloTree
LHaloNode
```

## Single Trees

```@docs
ntrees
tree_index
extract_tree
```

## Checking Trees

```@docs
check_tree
```

## GadgetIO

The following functions have methods when [`GadgetIO`](https://github.com/LudwigBoess/GadgetIO.jl) is loaded:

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

## Iterators

```@docs
first_progenitors
first_progenitors_and_self
descendants
descendants_and_self
direct_progenitors
progenitor_siblings
```
