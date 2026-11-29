# Setup of the doctests, included by docs/make.jl and by the doctests in CI, so that both run with the same setup.
using Documenter: DocMeta
using LHaloTreeReader

DocMeta.setdocmeta!(LHaloTreeReader, :DocTestSetup, :(using LHaloTreeReader); recursive=true)
