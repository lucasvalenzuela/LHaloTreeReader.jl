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

[`LHaloNode`](@ref) implements the interface of
[MergerTreeInterface](https://lucasvalenzuela.github.io/MergerTreeInterface.jl/stable/), which defines and
documents the traversal functions, such as [`first_progenitor`](@extref MergerTreeInterface.first_progenitor),
and the iterators, such as [`first_progenitors`](@extref MergerTreeInterface.first_progenitors).
LHaloTreeReader exports all of them.

For [`LHaloNode`](@ref)s, `nodes_in_tree` returns the nodes of the tree that contains a halo without traversing
it:

```@docs
nodes_in_tree(::LHaloNode)
```
