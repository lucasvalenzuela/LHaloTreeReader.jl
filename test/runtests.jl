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
    halos = reinterpret(LHaloTreeReader.LHaloNodeData, vcat(a...)) |> collect
    tree = LHaloTreeReader.LHaloTree(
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

    @testset "Reading" begin
        @test sizeof(LHaloTreeReader.LHaloNodeData) == 104
        @test sizeof(LHaloTreeReader.LHaloNodeDataMasstab) == 128

        # adds `n` to the five index fields of the halo node that are not -1
        function shift_indices(h::T, n) where {T}
            v = collect(reinterpret(Int32, [h]))
            for k in 1:5
                v[k] == -1 || (v[k] += n)
            end
            return only(reinterpret(T, v))
        end
        add_masstab(h) =
            only(reinterpret(LHaloTreeReader.LHaloNodeDataMasstab, [reinterpret(Int32, [h]); Int32.(1:6)]))

        # the halos of the test tree with tree-local 0-based indices, as in the files
        local_halos = shift_indices.(halos, -1)
        n = length(halos)
        function write_treefile(file, halos; ntrees=2, tot_nhalos=2length(halos), tree_nhalos=Int32[n, n])
            open(file, "w") do f
                write(f, Int32(ntrees), Int32(tot_nhalos), tree_nhalos, halos, halos)
            end
            return file
        end

        dir = mktempdir()
        mkpath(joinpath(dir, "treedata"))
        for (H, file_halos) in [
            (LHaloTreeReader.LHaloNodeData, local_halos),
            (LHaloTreeReader.LHaloNodeDataMasstab, add_masstab.(local_halos)),
        ]
            file = write_treefile(joinpath(dir, "treedata", "trees_005.0"), file_halos)

            t = read_tree(file)
            @test t isa LHaloTreeReader.LHaloTree{H}
            @test t.ntrees == 2
            @test t.tot_nhalos == 2n
            @test t.tree_nhalos == [n, n]
            @test t.tree_halostart == [1, n + 1]
            @test t.tree == [fill(1, n); fill(2, n)]
            @test t.halos == [shift_indices.(file_halos, 1); shift_indices.(file_halos, n + 1)]
            @test first_progenitor(t.halos[n + 1], 2, t) == t.halos[n + 2]

            t = read_tree(file; global_indices=false)
            @test t isa LHaloTreeReader.LHaloTree{H}
            @test t.tree_halostart == [1, n + 1]
            @test t.halos == [file_halos; file_halos]
            @test first_progenitor(t.halos[n + 1], 2, t) == t.halos[n + 2]

            @test read_tree(dir, 5).halos == read_tree(file).halos
        end

        file = joinpath(dir, "trees.0")
        write_treefile(file, local_halos; ntrees=0, tot_nhalos=0, tree_nhalos=Int32[])
        open(f -> truncate(f, 8), file, "r+")
        t = read_tree(file)
        @test t.ntrees == 0
        @test isempty(t.halos)

        write_treefile(file, local_halos)
        open(f -> truncate(f, filesize(file) - 4), file, "r+")
        @test_throws "do not hold 22 halos of 104 bytes (LHaloNodeData) or 128 bytes (LHaloNodeDataMasstab)" read_tree(
            file,
        )

        write_treefile(file, local_halos; tree_nhalos=Int32[n, n - 1])
        @test_throws "the numbers of halos per tree add up to 21 instead of the total number of halos 22" read_tree(
            file,
        )

        write_treefile(file, local_halos; ntrees=2, tot_nhalos=-1)
        @test_throws "invalid header with 2 trees and -1 halos" read_tree(file)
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
