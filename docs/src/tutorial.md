```@meta
CurrentModule = LHaloTreeReader
DocTestSetup = Main.DOCTEST_SETUP
DocTestTeardown = Main.DOCTEST_TEARDOWN
```

# Getting Started

## Terms

- A **halo** is an entry of a merger tree: a subhalo that the subhalo finder identified at a snapshot.
  `L-HaloTree` connects the subhalos of the snapshots to merger trees.
- A **FoF group** consists of the halos of a friends-of-friends group at one snapshot. Its first halo is its
  main subhalo.
- A **merger tree** consists of halos connected by descendants and progenitors, and of the FoF groups of these
  halos. A file of `L-HaloTree` holds many trees.
- An [`LHaloTree`](@ref) holds all trees of a file, or a single tree of it. The examples call it `trees`.
- The **halo data** are the values of a halo as stored in the file, e.g., its snapshot number and mass (see
  [`LHaloNodeData`](@ref)).
- A **node** ([`LHaloNode`](@ref)) refers to a halo in an `LHaloTree`. Its properties are the halo data, and
  the traversal functions find the related halos from it.

A halo is not necessarily identified in every snapshot, so related halos can be more than one snapshot apart.


## Reading Trees

[`read_tree`](@ref) reads all trees of a file:

```jldoctest tutorial
julia> using LHaloTreeReader

julia> trees = read_tree(LHaloTree, "treedata/trees_005.0")
LHaloTree with 2 trees and 14 nodes

julia> ntrees(trees)
2
```

Alternatively, it reads the file `treedata/trees_<snapnum>.<ifile>` of a simulation directory, e.g., of the
current directory:

```jldoctest tutorial
julia> read_tree(LHaloTree, ".", 5; ifile=0)
LHaloTree with 2 trees and 14 nodes
```

With the keyword argument `itree`, it reads only that tree of the file, counted from 1:

```jldoctest tutorial
julia> read_tree(LHaloTree, "treedata/trees_005.0"; itree=2)
LHaloTree with 1 tree and 3 nodes
```


## Halos and Their Data

Indexing into an `LHaloTree` returns the node of a halo, whose properties are the halo data:

```jldoctest tutorial
julia> node = trees[2];

julia> node.snapnum
4

julia> node.subhalo_index
0
```

[`keys`](@extref Base.keys) returns the indices of all halos of the `LHaloTree`, e.g., to find the halos at a
snapshot:

```jldoctest tutorial
julia> [i for i in keys(trees) if trees[i].snapnum == 3]
6-element Vector{Int64}:
  5
  6
  7
  8
  9
 14
```

Iterating over an `LHaloTree` gives the nodes of all its halos:

```jldoctest tutorial
julia> count(node -> node.snapnum == 3, trees)
6
```

The halo data include the indices of related halos, e.g., `node.first_progenitor`. Their meaning depends on
whether all trees or a single tree were read (see [`LHaloNodeData`](@ref)); to navigate between halos, use the
traversal functions below.

[`check_tree`](@ref) checks that the trees are consistent, e.g., once for a file of unknown origin. If the
trees pass, the traversal functions stay within the tree of a halo and end; otherwise, it throws an error that
describes the first problem:

```jldoctest tutorial
julia> check_tree(trees)
```


## Finding Halos from HaloIDs

When [`GadgetIO`](https://github.com/LudwigBoess/GadgetIO.jl) is loaded, [`get_halonode`](@ref) finds the node
of a halo from its snapshot number and its [`HaloID`](@extref GadgetIO.HaloID), which holds the number of the
file of the subhalo catalog and the 1-based index of the subhalo in it. [`get_haloid`](@ref) returns the
`HaloID` of a node:

```jldoctest tutorial
julia> using GadgetIO

julia> node = get_halonode(trees, 3, HaloID(0, 4));

julia> node == trees[8]
true

julia> get_haloid(node)
HaloID(0, 4)
```


## Traversing Trees

The traversal functions take a node and return the node of a related halo, or `nothing` if there is none. For
example, the main progenitor of a halo is

```jldoctest tutorial
julia> first_progenitor(trees[2]) == trees[5]
true

julia> isnothing(first_progenitor(trees[4]))
true
```

The functions are:
- [`first_progenitor`](@extref MergerTreeInterface.first_progenitor): the first or main progenitor
- [`descendant`](@extref MergerTreeInterface.descendant): the descendant
- [`first_progenitor_sibling`](@extref MergerTreeInterface.first_progenitor_sibling): the main progenitor of
  the descendant, i.e., the main progenitor on the branch that the halo merges into, which is the halo itself
  for the main progenitor
- [`next_progenitor_sibling`](@extref MergerTreeInterface.next_progenitor_sibling): the next progenitor of the
  descendant, in the order given by the tree, which is not necessarily an order by mass
- [`prev_progenitor_sibling`](@extref MergerTreeInterface.prev_progenitor_sibling): the previous progenitor of
  the descendant, in the order given by the tree
- [`first_halo_in_fof`](@extref MergerTreeInterface.first_halo_in_fof): the main subhalo of the FoF group,
  which is not necessarily part of the merger history of the halo; it always exists
- [`next_halo_in_fof`](@extref MergerTreeInterface.next_halo_in_fof): the next halo of the FoF group, in the
  order given by the tree
- [`prev_halo_in_fof`](@extref MergerTreeInterface.prev_halo_in_fof): the previous halo of the FoF group, in
  the order given by the tree
- [`get_tree`](@extref MergerTreeInterface.get_tree): the [`LHaloTree`](@ref) of the node

Lazy iterators follow these relations over several steps. For example, the snapshot numbers along the main
branch of a halo are

```jldoctest tutorial
julia> [prog.snapnum for prog in first_progenitors_and_self(trees[1])]
5-element Vector{Int32}:
 5
 4
 3
 2
 1
```

The iterators are:
- [`first_progenitors`](@extref MergerTreeInterface.first_progenitors): the main progenitors, back to the
  first snapshot in which the halo was identified
- [`first_progenitors_and_self`](@extref MergerTreeInterface.first_progenitors_and_self): the halo and its
  main progenitors
- [`descendants`](@extref MergerTreeInterface.descendants): the descendants
- [`descendants_and_self`](@extref MergerTreeInterface.descendants_and_self): the halo and its descendants
- [`direct_progenitors`](@extref MergerTreeInterface.direct_progenitors): all progenitors of the halo,
  starting with its main progenitor
- [`progenitor_siblings`](@extref MergerTreeInterface.progenitor_siblings): the progenitors of the descendant
  that follow the halo, from its next progenitor sibling on
- [`halos_in_fof`](@extref MergerTreeInterface.halos_in_fof): all halos of the FoF group, from its main
  subhalo on

[`main_branch`](@extref MergerTreeInterface.main_branch) returns the main progenitors, the halo, and its
descendants at once, as a vector.

These functions are defined by
[MergerTreeInterface](https://lucasvalenzuela.github.io/MergerTreeInterface.jl/stable/), which LHaloTreeReader
implements, so they work the same way for other merger tree readers that implement it.

The following recursive function visits a halo and all its progenitors, each one once:

```jldoctest tutorial
julia> function visit(node)
           println(getfield(node, :index), " at snapshot ", node.snapnum)
           for prog in direct_progenitors(node)
               visit(prog)
           end
       end;

julia> visit(trees[2])
2 at snapshot 4
5 at snapshot 3
10 at snapshot 2
11 at snapshot 1
6 at snapshot 3
7 at snapshot 3
```


## Single Trees

[`tree_index`](@ref) returns the index of the tree that contains a node, and [`extract_tree`](@ref) returns a
copy of that tree, the same as reading only that tree from the file:

```jldoctest tutorial
julia> tree_index(trees[13])
2

julia> extract_tree(trees[13])
LHaloTree with 1 tree and 3 nodes
```
