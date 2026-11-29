using LHaloTreeReader
using Documenter

DocMeta.setdocmeta!(LHaloTreeReader, :DocTestSetup, :(using LHaloTreeReader); recursive=true)

makedocs(;
    modules=[LHaloTreeReader],
    authors="Lucas Valenzuela",
    repo="https://gitlab.com/juliacosmosims/LHaloTreeReader.jl/blob/{commit}{path}#{line}",
    sitename="LHaloTreeReader.jl",
    format=Documenter.HTML(;
        prettyurls=get(ENV, "CI", "false") == "true",
        canonical="https://juliacosmosims.gitlab.io/LHaloTreeReader.jl",
        assets=String[],
    ),
    pages=[
        "Home" => "index.md",
        "Trees" => "trees.md",
        "Getting Started" => "tutorial.md",
    ],
)
