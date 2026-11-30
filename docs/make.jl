using LHaloTreeReader
using Documenter
using DocumenterInterLinks

include("doctestsetup.jl")

links = InterLinks(
    "Julia" => "https://docs.julialang.org/en/v1/",
    "MergerTreeInterface" => "https://lucasvalenzuela.github.io/MergerTreeInterface.jl/stable/",
    "GadgetIO" => "https://ludwigboess.github.io/GadgetIO.jl/stable/",
)

makedocs(;
    plugins=[links],
    modules=[LHaloTreeReader],
    authors="Lucas Valenzuela",
    sitename="LHaloTreeReader.jl",
    format=Documenter.HTML(;
        prettyurls=get(ENV, "CI", "false") == "true",
        canonical="https://lucasvalenzuela.github.io/LHaloTreeReader.jl",
        assets=String[],
    ),
    pages=["Home" => "index.md", "Getting Started" => "tutorial.md", "Reference" => "reference.md"],
)

deploydocs(; repo="github.com/lucasvalenzuela/LHaloTreeReader.jl", devbranch="main")
