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

A single tree of the file can be read with the keyword argument `itree`, e.g., `read_tree(treefile; itree=3)`
for the third tree, which only reads the halos of that tree from the file.

The object `tree` is now of the type [`LHaloTree`](@ref). Indexing into it returns the node of a halo as an
[`LHaloNode`](@ref), whose properties are the fields of the halo data, e.g., its snapshot number:

```julia
node = tree[1]
node.snapnum
```


## Finding Halo Nodes and HaloIDs

When [`GadgetIO`](https://github.com/LudwigBoess/GadgetIO.jl) is loaded, you can get the node of a halo in the
merger tree from a `HaloID` object:

```julia
using GadgetIO

haloid = HaloID(0, 20)
node = get_halonode(tree, snapnum, haloid)
```

The reverse operation, getting a `HaloID` from a node, is done as follows:

```julia
haloid = get_haloid(node)
```


## Traversing Trees

This package provides a number of different functions to traverse the tree step by step or through performant
iterations.

To get the main progenitor of a halo (i.e., the halo node one step back in time), do the following:

```julia
prevnode = first_progenitor(node)
```

The exact same syntax can be used for all of these functions:
- [`first_progenitor`](@ref): main progenitor, the halo node one step back in time
- [`descendant`](@ref): the halo node one step forward in time
- [`first_progenitor_sibling`](@ref): the largest halo that a halo merged with in the next time step
- [`next_progenitor_sibling`](@ref): the next-largest halo that a halo merged with in the next time step
- [`prev_progenitor_sibling`](@ref): same as `next_progenitor_sibling`, just that it returns a halo one step larger instead of smaller
- [`first_halo_in_fof`](@ref): the largest halo in the Friends-of-Friends group (not necessarily part of the
  merger history of the given halo itself)
- [`next_halo_in_fof`](@ref): the next-largest halo in the FoF group
- [`prev_halo_in_fof`](@ref): the previous-largest halo in the FoF group (i.e., returns a larger halo)

Lazy iterators for traversing the trees are also provided. For example, to obtain all main progenitors of a
given halo, one can print their snapshot numbers as follows:

```julia
for prevnode in first_progenitors(node)
    println(prevnode.snapnum)
end
```

The exact same syntax can be used for all of these functions:
- [`first_progenitors`](@ref): main progenitors
- [`first_progenitors_and_self`](@ref): main progenitors, starting with the passed halo itself
- [`descendants`](@ref): descendants
- [`descendants_and_self`](@ref): descendants, starting with the passed halo itself
- [`direct_progenitors`](@ref): iterates over all halos that merged in the previous snapshot into the given halo
- [`progenitor_siblings`](@ref): iterates over all smaller halos that the given halo merged with

Finally, the following recursive function visits every progenitor of a halo exactly once:

```julia
function traverse_tree(node)
    # do something with the node
    println(node.snapnum)

    for prevnode in direct_progenitors(node)
        traverse_tree(prevnode)
    end
end
```
