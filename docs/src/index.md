```@meta
CurrentModule = LHaloTreeReader
```

# LHaloTreeReader

[`LHaloTreeReader`](https://github.com/lucasvalenzuela/LHaloTreeReader.jl) provides functions to read merger trees created
by `L-BaseTree` and `L-HaloTree` for a cosmological simulation.


## Installation

This package is available through the public registry
[CosmoAnalysisRegistry](https://github.com/lucasvalenzuela/CosmoAnalysisRegistry). Add the registry
once per Julia installation, together with the General registry, which provides the dependencies:
```julia
using Pkg
Pkg.Registry.add("General")
Pkg.Registry.add(url="https://github.com/lucasvalenzuela/CosmoAnalysisRegistry")
```

The package requires Julia 1.12 or newer and can then be installed with:
```julia
Pkg.add("LHaloTreeReader")
```
