```@meta
CurrentModule = LHaloTreeReader
```

# Getting Started

## Reading a Tree

The first thing to do is read in a merger tree. The easiest way is to simply specify the tree file:

```julia
tree = read_tree(treefile)
# OR
tree = read_tree(simulation_directory, snapnum; ifile=0)
```

For both cases, `global_indices=false` can be passed as a keyword argument to accelerate the read-in process
(see [`read_tree`](@ref)).
This keeps the original 0-based indexing per tree and also means that indexing into the tree cannot be done
directly by using the indices given in the `LHaloNodeDataMasstab` structs.

The object `tree` is now of the type [`LHaloTree`](@ref).


## Finding Halo Nodes and HaloIDs

By using [`GadgetIO`](https://github.com/LudwigBoess/GadgetIO.jl), you can get the halo node data from the merger
tree from a `HaloID` object:

```julia
haloid = HaloID(0, 20)
node, treeind = get_halonode(tree, snapnum, haloid)
```

Note that the index of the tree that the halo node is in, `treeind`, is needed for traversing the tree. It can
also be obtained by `tree.tree[i]`, where `i` is the index of `node` in the array `tree.halos`.

The reverse operation, getting a `HaloID` from a `LHaloNodeDataMasstab` object, is done as follows:

```julia
haloid = get_haloid(node)
```


## Traversing Trees

This package provides a number of different functions to traverse the tree step by step or through performant
iterations.

To get the main progenitor of a halo (i.e., the halo node one step back in time), do the following:

```julia
prevnode = first_progenitor(node, treeind, tree)
```

The exact same syntax can be used for all of these functions:
- [`first_progenitor`](@ref): main progenitor, the halo node one step back in time
- [`descendant`](@ref): the halo node one step forward in time
- [`first_sibling`](@ref): the largest halo that a halo merged with in the next time step
- [`next_sibling`](@ref): the next-largest halo that a halo merged with in the next time step
- [`prev_sibling`](@ref): same as `next_sibling`, just that it returns a halo one step larger instead of smaller
- [`first_halo_in_fof`](@ref): the largest halo in the Friends-of-Friends group (not necessarily part of the
  merger history of the given halo itself)
- [`next_halo_in_fof`](@ref): the next-largest halo in the FoF group
- [`prev_halo_in_fof`](@ref): the previous-largest halo in the FoF group (i.e., returns a larger halo)

Lazy iterators for traversing the trees are also provided. For example, to obtain all main progenitors of a
given halo, one can print their snapshot numbers as follows:

```julia
for node in first_progenitors(node, treeind, tree)
    println(node.snapnum)
end
```

The exact same syntax can be used for all of these functions:
- [`first_progenitors`](@ref): main progenitors
- [`first_progenitors_and_self`](@ref): main progenitors, starting with the passed halo itself
- [`descendants`](@ref): descendants
- [`descendants_and_self`](@ref): descendants, starting with the passed halo itself
- [`direct_progenitors`](@ref): iterates over all halos that merged in the previous snapshot into the given halo
- [`progenitor_siblings`](@ref): iterates over all smaller halos that the given halo merged with

Finally, to traverse the whole tree, you can use the structure of the following recursive function:

```julia
function traverse_tree(node, treeind, tree)
    # do something with the node
    println(node.snapnum)

    # traverse the node's progenitors
    for prevnode in first_progenitors(node, treeind, tree)
        traverse_tree(prevnode, treeind, tree)
    end

    # traverse the node's siblings
    for prevnode in progenitor_siblings(node, treeind, tree)
        traverse_tree(prevnode, treeind, tree)
    end
end
```
