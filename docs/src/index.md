```@meta
CurrentModule = LHaloTreeReader
```

# LHaloTreeReader

[`LHaloTreeReader`](https://github.com/lucasvalenzuela/LHaloTreeReader.jl) reads the merger trees that
`L-HaloTree` creates for cosmological simulations and traverses them.


## Installation

This package is available through the public registry
[CosmoAnalysisRegistry](https://github.com/lucasvalenzuela/CosmoAnalysisRegistry). Add the registry once per
Julia installation, together with the General registry, which provides the dependencies:
```julia
using Pkg
Pkg.Registry.add("General")
Pkg.Registry.add(url="https://github.com/lucasvalenzuela/CosmoAnalysisRegistry")
```

The package requires Julia 1.12 or newer and can then be installed with:
```julia
Pkg.add("LHaloTreeReader")
```


## Usage

```julia
using LHaloTreeReader

trees = read_tree(LHaloTree, "treedata/trees_063.0")   # all merger trees of the file
node = trees[1]                             # the node of the first halo of the file
node.snapnum                                # its snapshot number

# the snapshot numbers along the main branch of the halo
[prog.snapnum for prog in first_progenitors_and_self(node)]

# all direct progenitors of the halo, starting with its main progenitor
for prog in direct_progenitors(node)
    println(prog.len)
end

single = read_tree(LHaloTree, "treedata/trees_063.0"; itree=3)    # only the third tree of the file
```

[Getting Started](@ref) describes the traversal in more detail, and the [Reference](@ref) lists all functions.
