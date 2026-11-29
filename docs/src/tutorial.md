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


[`keys`](@extref Base.keys) returns the indices of all halos of the file, e.g., to find all halos at a snapshot:

```julia
halos_at_snapshot = [tree[i] for i in keys(tree) if tree[i].snapnum == 63]
```

[`check_tree`](@ref) checks that the trees are consistent, e.g., once for a file of unknown origin. It throws an
error that describes the first problem it finds, so that the traversal of checked trees always stays within the
tree of a halo and ends:

```julia
check_tree(tree)
```


## Single Trees

[`tree_number`](@ref) returns the number of the tree that contains a node, and [`extract_tree`](@ref) returns a
copy of that tree, the same as reading only that tree from the file:

```julia
k = tree_number(node)
single = extract_tree(node)   # the same as read_tree(treefile; itree=k)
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

The functions for traversing a tree take a node and return the related node, or `nothing` if there is none. For
example, the main progenitor of a halo is

```julia
prevnode = first_progenitor(node)
```

A halo is not necessarily identified in every snapshot, so the related halos can be more than one snapshot apart.
The functions are:
- [`first_progenitor`](@ref): the first or main progenitor
- [`descendant`](@ref): the descendant
- [`first_progenitor_sibling`](@ref): the main progenitor of the descendant, i.e., the halo that a halo merges into,
  which is the halo itself for the main progenitor
- [`next_progenitor_sibling`](@ref): the next progenitor of the descendant, in the order given by the tree, which is
  not necessarily an order by mass
- [`prev_progenitor_sibling`](@ref): the previous progenitor of the descendant, in the order given by the tree
- [`first_halo_in_fof`](@ref): the main subhalo of the friends-of-friends (FoF) group, which is not necessarily part
  of the merger history of the halo
- [`next_halo_in_fof`](@ref): the next subhalo of the FoF group, in the order given by the tree
- [`prev_halo_in_fof`](@ref): the previous subhalo of the FoF group, in the order given by the tree

Lazy iterators follow these relations over several steps. For example, the snapshot numbers along the main branch
of a halo are printed with

```julia
for prevnode in first_progenitors(node)
    println(prevnode.snapnum)
end
```

The iterators are:
- [`first_progenitors`](@ref): the main progenitors, back to the first snapshot in which the halo was identified
- [`first_progenitors_and_self`](@ref): the halo and its main progenitors
- [`descendants`](@ref): the descendants
- [`descendants_and_self`](@ref): the halo and its descendants
- [`direct_progenitors`](@ref): all progenitors of the halo, starting with its main progenitor
- [`progenitor_siblings`](@ref): the progenitors of the descendant that follow the halo, from its next progenitor
  sibling on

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
