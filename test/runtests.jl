using Aqua
using ExplicitImports
using GadgetIO
using JET
using LHaloTreeReader
using StaticArrays
using Test

@testset "LHaloTreeReader.jl" begin
    @testset "Code quality" begin
        Aqua.test_all(LHaloTreeReader)
        @test check_no_stale_explicit_imports(LHaloTreeReader) === nothing
        @test check_no_self_qualified_accesses(LHaloTreeReader) === nothing
        if JET.JET_AVAILABLE
            JET.test_package(LHaloTreeReader; target_modules=(LHaloTreeReader,))
        end
    end

    desc = Int32[-1, 1, 1, 1, 2, 2, 2, 3, 3, 5, 10]
    fprog = Int32[2, 5, 8, -1, 10, -1, -1, -1, -1, 11, -1]
    nprog = Int32[-1, 3, 4, -1, 6, 7, -1, 9, -1, -1, -1]
    snapnum = Int32[5, 4, 4, 4, 3, 3, 3, 3, 3, 2, 1]
    ind = Int32[0, 0, 1, 2, 0, 1, 2, 3, 4, 0, 0]
    a = [
        [
            d,
            f,
            n,
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            Int32(1),
            s,
            Int32(0),
            i,
            Int32(1),
        ] for (d, f, n, s, i) in zip(desc, fprog, nprog, snapnum, ind)
    ]
    halos = reinterpret(LHaloTreeReader.HaloNodeNoMasstab, vcat(a...)) |> collect
    tree = LHaloTreeReader.GadgetHaloTree(
        Int32(1),
        Int32(length(halos)),
        Int32[1],
        fill(Int32(1), length(halos)),
        Int32[length(halos)],
        halos,
        true,
    )
    treeind = 1


    @testset "Direct neighbors" begin
        @test first_progenitor(halos[1], treeind, tree) == halos[2]
        @test first_progenitor(halos[2], treeind, tree) == halos[5]
        @test first_progenitor(halos[4], treeind, tree) |> isnothing

        @test descendant(halos[1], treeind, tree) |> isnothing
        @test first_progenitor(descendant(halos[2], treeind, tree), treeind, tree) == halos[2]
        @test descendant(first_progenitor(halos[2], treeind, tree), treeind, tree) == halos[2]

        @test next_sibling(halos[1], treeind, tree) |> isnothing
        @test first_sibling(halos[1], treeind, tree) |> isnothing
        @test first_sibling(halos[2], treeind, tree) == halos[2]
        @test prev_sibling(halos[1], treeind, tree) |> isnothing
        @test prev_sibling(halos[2], treeind, tree) |> isnothing
        @test next_sibling(halos[2], treeind, tree) == halos[3]
        @test prev_sibling(next_sibling(halos[2], treeind, tree), treeind, tree) == halos[2]
        @test first_sibling(next_sibling(halos[2], treeind, tree), treeind, tree) == halos[2]
        @test first_sibling(
            next_sibling(next_sibling(halos[2], treeind, tree), treeind, tree),
            treeind,
            tree,
        ) == halos[2]
    end

    @testset "Traversing" begin
        @test [node.snapnum for node in first_progenitors(halos[1], treeind, tree)] == [4, 3, 2, 1]
        @test [node.snapnum for node in first_progenitors(halos[end], treeind, tree)] == []
        @test [node.snapnum for node in first_progenitors_and_self(halos[1], treeind, tree)] == [5, 4, 3, 2, 1]
        @test [node.snapnum for node in first_progenitors_and_self(halos[end], treeind, tree)] == [1]
        @test [node.snapnum for node in descendants(halos[end], treeind, tree)] == [2, 3, 4, 5]
        @test [node.snapnum for node in descendants(halos[1], treeind, tree)] == []
        @test [node.snapnum for node in descendants_and_self(halos[end], treeind, tree)] == [1, 2, 3, 4, 5]
        @test [node.snapnum for node in descendants_and_self(halos[1], treeind, tree)] == [5]
        @test [node.snapnum for node in direct_progenitors(halos[1], treeind, tree)] == [4, 4, 4]
        @test [node.snapnum for node in direct_progenitors(halos[end], treeind, tree)] == []
        @test [node.snapnum for node in progenitor_siblings(halos[2], treeind, tree)] == [4, 4]
        @test [node.snapnum for node in progenitor_siblings(halos[1], treeind, tree)] == []
    end

    @testset "GadgetIO" begin
        ind = 9
        halonode = halos[ind]
        snapnum = halonode.snapnum
        haloid = HaloID(halonode.filenr, halonode.subhalo_index + 1)
        @test get_halonode(tree, snapnum, haloid)[1] == halonode

        @test get_haloid(halonode) == haloid
    end
end
