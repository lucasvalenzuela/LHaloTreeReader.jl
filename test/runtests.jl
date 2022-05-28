import Pkg; Pkg.add("GadgetIO")
using GagdetIO
using GadgetTrees
using StaticArrays
using Test

@testset "GadgetTrees.jl" begin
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
    halos = reinterpret(GadgetTrees.HaloNode, vcat(a...))


    @testset "Direct neighbors" begin
        @test first_progenitor(halos[1], halos) == halos[2]
        @test first_progenitor(halos[2], halos) == halos[5]
        @test first_progenitor(halos[4], halos) |> isnothing

        @test descendant(halos[1], halos) |> isnothing
        @test first_progenitor(descendant(halos[2], halos), halos) == halos[2]
        @test descendant(first_progenitor(halos[2], halos), halos) == halos[2]

        @test next_sibling(halos[1], halos) |> isnothing
        @test first_sibling(halos[1], halos) |> isnothing
        @test first_sibling(halos[2], halos) == halos[2]
        @test prev_sibling(halos[2], halos) |> isnothing
        @test next_sibling(halos[2], halos) == halos[3]
        @test prev_sibling(next_sibling(halos[2], halos), halos) == halos[2]
        @test first_sibling(next_sibling(halos[2], halos), halos) == halos[2]
        @test first_sibling(next_sibling(next_sibling(halos[2], halos), halos), halos) == halos[2]
    end

    @testset "Traversing" begin
        @test [node.snapnum for node in first_progenitors(halos[1], halos)] == [4, 3, 2, 1]
        @test [node.snapnum for node in first_progenitors(halos[end], halos)] == []
        @test [node.snapnum for node in first_progenitors_and_self(halos[1], halos)] == [5, 4, 3, 2, 1]
        @test [node.snapnum for node in first_progenitors_and_self(halos[end], halos)] == [1]
        @test [node.snapnum for node in descendants(halos[end], halos)] == [2, 3, 4, 5]
        @test [node.snapnum for node in descendants(halos[1], halos)] == []
        @test [node.snapnum for node in descendants_and_self(halos[end], halos)] == [1, 2, 3, 4, 5]
        @test [node.snapnum for node in descendants_and_self(halos[1], halos)] == [5]
        @test [node.snapnum for node in direct_progenitors(halos[1], halos)] == [4, 4, 4]
        @test [node.snapnum for node in direct_progenitors(halos[end], halos)] == []
        @test [node.snapnum for node in progenitor_siblings(halos[2], halos)] == [4, 4]
        @test [node.snapnum for node in progenitor_siblings(halos[1], halos)] == []
    end

    @testset "GadgetIO" begin
        ind = 9
        halonode = halos[ind]
        snapnum = halonode.snapnum
        haloid = HaloID(halonode.filenr, halonode.subhalo_index + 1)
        @test get_halonode(halos, snapnum, haloid) == halonode

        @test get_haloid(halonode) == haloid
    end
end
