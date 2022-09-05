using GadgetTrees
using Documenter

DocMeta.setdocmeta!(GadgetTrees, :DocTestSetup, :(using GadgetTrees); recursive=true)

makedocs(;
    modules=[GadgetTrees],
    authors="Lucas Valenzuela",
    repo="https://gitlab.com/juliacosmosims/GadgetTrees.jl/blob/{commit}{path}#{line}",
    sitename="GadgetTrees.jl",
    format=Documenter.HTML(;
        prettyurls=get(ENV, "CI", "false") == "true",
        canonical="https://juliacosmosims.gitlab.io/GadgetTrees.jl",
        assets=String[],
    ),
    pages=[
        "Home" => "index.md",
        "Trees" => "trees.md",
        "Getting Started" => "tutorial.md",
    ],
)
