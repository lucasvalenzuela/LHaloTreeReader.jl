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
LHaloNodeDataMasstab
LHaloNodeData
LHaloTree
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
first_sibling
next_sibling
prev_sibling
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

## Helper Functions

```@docs
ind2globalind
get_tree_halostart
```
