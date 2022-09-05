```@meta
CurrentModule = GadgetTrees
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
directly by using the indices given in the `HaloNode` structs.

The object `tree` is now of the type [`GadgetHaloTree`](@ref).


## Finding Halo Nodes and HaloIDs

By using [`GadgetIO`](https://github.com/LudwigBoess/GadgetIO.jl), you can get the halo node data from the merger
tree from a `HaloID` object:

```julia
haloid = HaloID(0, 20)
node, treeind = get_halonode(tree, snapnum, haloid)
```

Note that the index of the tree that the halo node is in, `treeind`, is needed for traversing the tree. It can
also be obtained by `tree.tree[i]`, where `i` is the index of `node` in the array `tree.halos`.

The reverse operation, getting a `HaloID` from a `HaloNode` object, is done as follows:

```julia
haloid = get_haloid(node)
```
