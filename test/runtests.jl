using Aqua
using ExplicitImports
using GadgetIO
using JET
using LHaloTreeReader
using MergerTreeInterface: MergerTreeInterface
using Random: Xoshiro
using StaticArrays
using Test

include("synthetic.jl")

@testset "LHaloTreeReader.jl" begin
    @testset "Code quality" begin
        ext = Base.get_extension(LHaloTreeReader, :LHaloTreeReaderGadgetIOExt)
        Aqua.test_all(LHaloTreeReader)
        @test check_no_stale_explicit_imports(LHaloTreeReader) === nothing
        @test check_no_self_qualified_accesses(LHaloTreeReader) === nothing
        @test check_no_stale_explicit_imports(ext) === nothing
        @test check_no_self_qualified_accesses(ext) === nothing
        if JET.JET_AVAILABLE
            JET.test_package(LHaloTreeReader; target_modules=(LHaloTreeReader,))
            # the package analysis does not include the extensions
            JET.test_package(ext; target_modules=(ext,))
        end
    end

    # a tree with 11 halos from snapshot 5 back to snapshot 1, with 1-based indices into its halos and -1 for
    # none: descendant, first progenitor, next progenitor, first and next halo in FoF group, snapshot, subhalo
    # index
    tree_table = [
        (-1, 2, -1, 1, -1, 5, 0),
        (1, 5, 3, 2, 3, 4, 0),
        (1, 8, 4, 2, -1, 4, 1),
        (1, -1, -1, 4, -1, 4, 2),
        (2, 10, 6, 5, 6, 3, 0),
        (2, -1, 7, 5, 7, 3, 1),
        (2, -1, -1, 5, -1, 3, 2),
        (3, -1, 9, 8, 9, 3, 3),
        (3, -1, -1, 8, -1, 3, 4),
        (5, 11, -1, 10, -1, 2, 0),
        (10, -1, -1, 11, -1, 1, 0),
    ]
    halos = [
        LHaloTreeReader.LHaloNodeData(
            Int32.((desc, fprog, nprog, ffof, nfof, 100))...,
            1.0f10,
            1.0f10,
            1.0f10,
            SVector{3,Float32}(1, 2, 3),
            zero(SVector{3,Float32}),
            100.0f0,
            200.0f0,
            zero(SVector{3,Float32}),
            UInt64(i),
            Int32(snapnum),
            Int32(0),
            Int32(subhalo_index),
            5.0f9,
        ) for (i, (desc, fprog, nprog, ffof, nfof, snapnum, subhalo_index)) in pairs(tree_table)
    ]
    tree = LHaloTreeReader.LHaloTree{LHaloTreeReader.LHaloNodeData}(halos, Int32[1], Int32[length(halos)])

    # adds `n` to the five indices of the halo data `h` that are not -1
    function shift_indices(h::T, n) where {T}
        v = collect(reinterpret(Int32, [h]))
        for k in 1:5
            v[k] == -1 || (v[k] += n)
        end
        return only(reinterpret(T, v))
    end

    # the halos of the tree with 0-based indices within the tree, as stored in the files
    local_halos = shift_indices.(halos, -1)
    n = length(halos)


    # the halo data with the additional subhalo mass table
    add_masstab(h) =
        only(reinterpret(LHaloTreeReader.LHaloNodeDataMasstab, [reinterpret(Int32, [h]); Int32.(1:6)]))

    # writes the halos twice as two trees to `file`
    function write_treefile(file, halos; ntrees=2, tot_nhalos=2length(halos), tree_nhalos=Int32[n, n])
        open(file, "w") do f
            write(f, Int32(ntrees), Int32(tot_nhalos), tree_nhalos, halos, halos)
        end
        return file
    end

    # the halo data `h` with the field `name` set to `value`
    with_field(h, name, value) =
        typeof(h)((f == name ? value : getfield(h, f) for f in fieldnames(typeof(h)))...)

    # a single tree with the halo data `data`, with the field `name` of halo `i` set to `value`
    function broken_tree(data, i, name, value)
        broken = copy(data)
        broken[i] = with_field(broken[i], name, value)
        return LHaloTreeReader.LHaloTree{eltype(data)}(broken, Int32[1], Int32[length(data)])
    end


    @testset "Traversal functions" begin
        @test isnothing(check_tree(tree))

        @test first_halo_in_fof(tree[3]) == tree[2]
        @test first_halo_in_fof(tree[2]) == tree[2]
        @test next_halo_in_fof(tree[2]) == tree[3]
        @test next_halo_in_fof(tree[3]) |> isnothing
        @test prev_halo_in_fof(tree[3]) == tree[2]
        @test prev_halo_in_fof(tree[2]) |> isnothing
        @test prev_halo_in_fof(tree[7]) == tree[6]

        @test first_progenitor(tree[1]) == tree[2]
        @test first_progenitor(tree[2]) == tree[5]
        @test first_progenitor(tree[4]) |> isnothing

        @test descendant(tree[1]) |> isnothing
        @test first_progenitor(descendant(tree[2])) == tree[2]
        @test descendant(first_progenitor(tree[2])) == tree[2]

        @test next_progenitor_sibling(tree[1]) |> isnothing
        @test first_progenitor_sibling(tree[1]) |> isnothing
        @test first_progenitor_sibling(tree[2]) == tree[2]
        @test prev_progenitor_sibling(tree[1]) |> isnothing
        @test prev_progenitor_sibling(tree[2]) |> isnothing
        @test next_progenitor_sibling(tree[2]) == tree[3]
        @test prev_progenitor_sibling(next_progenitor_sibling(tree[2])) == tree[2]
        @test first_progenitor_sibling(next_progenitor_sibling(tree[2])) == tree[2]
        @test first_progenitor_sibling(next_progenitor_sibling(next_progenitor_sibling(tree[2]))) == tree[2]
    end

    @testset "Iterators" begin
        @test [node.snapnum for node in first_progenitors(tree[1])] == [4, 3, 2, 1]
        @test [node.snapnum for node in first_progenitors(tree[end])] == []
        @test [node.snapnum for node in first_progenitors_and_self(tree[1])] == [5, 4, 3, 2, 1]
        @test [node.snapnum for node in first_progenitors_and_self(tree[end])] == [1]
        @test [node.snapnum for node in descendants(tree[end])] == [2, 3, 4, 5]
        @test [node.snapnum for node in descendants(tree[1])] == []
        @test [node.snapnum for node in descendants_and_self(tree[end])] == [1, 2, 3, 4, 5]
        @test [node.snapnum for node in descendants_and_self(tree[1])] == [5]
        @test [node.snapnum for node in direct_progenitors(tree[1])] == [4, 4, 4]
        @test [node.snapnum for node in direct_progenitors(tree[end])] == []
        @test [node.snapnum for node in progenitor_siblings(tree[2])] == [4, 4]
        @test [node.snapnum for node in progenitor_siblings(tree[1])] == []
        @test [node.subhalo_index for node in halos_in_fof(tree[6])] == [0, 1, 2]
        @test [node.snapnum for node in main_branch(tree[5])] == [1, 2, 3, 4, 5]
        # the nodes of the tree that contains the halo, in the order of the halo data
        treenodes = nodes_in_tree(tree[3])
        @test treenodes isa AbstractVector{eltype(tree)}
        @test treenodes ==
              collect(tree)[tree.tree_halostart[1]:(tree.tree_halostart[1] + tree.tree_nhalos[1] - 1)]
        @test_throws BoundsError treenodes[0]
        @test_throws BoundsError treenodes[length(treenodes) + 1]
    end

    @testset "Merger tree interface" begin
        @test LHaloTreeReader.LHaloNode <: MergerTreeInterface.AbstractMergerTreeNode
        @test get_tree(tree[3]) === tree
        MergerTreeInterface.test_interface(collect(tree))
    end

    @testset "Nodes" begin
        node = tree[3]
        @test node isa LHaloTreeReader.LHaloNode{typeof(tree)}
        @test getfield(node, :tree) === tree
        @test getfield(node, :index) == 3
        @test node.snapnum == 4
        @test node.subhalo_index == 1
        @test propertynames(node) == fieldnames(LHaloTreeReader.LHaloNodeData)
        @test node == tree[3]
        @test node != tree[4]
        @test_throws BoundsError tree[0]
        @test_throws BoundsError tree[length(halos) + 1]
        @test length(tree) == length(halos)
        @test ntrees(tree) == 1
        @test keys(tree) == 1:length(halos)
        @test firstindex(tree) == 1
        @test eltype(tree) == typeof(node)
        @test collect(tree) == [tree[i] for i in keys(tree)]
        @test count(n -> n.snapnum == 3, tree) == 5
        @test Base.infer_return_type(iterate, (typeof(tree), Int)) == Union{Nothing,Tuple{typeof(node),Int}}
        @test lastindex(tree) == length(halos)

        @test sprint(show, node) == "LHaloNode 3 (snapnum 4, filenr 0, subhalo_index 1)"
        @test startswith(
            sprint(show, MIME"text/plain"(), node),
            """
            LHaloNode 3 of LHaloTree with 1 tree and 11 nodes:
              descendant              = 1
              first_progenitor        = 8
            """,
        )
        @test endswith(sprint(show, MIME"text/plain"(), node), "\n  subhalf_mass            = 5.0f9")
        @test startswith(sprint(show, halos[3]), "LHaloTreeReader.LHaloNodeData(1, 8, 4, 2, -1, 100, ")
        @test startswith(
            sprint(show, MIME"text/plain"(), halos[3]),
            "LHaloNodeData:\n  descendant              = 1\n",
        )
        @test sprint(show, tree) == "LHaloTree with 1 tree and 11 nodes"
        @test sprint(show, MIME"text/plain"(), tree) == "LHaloTree with 1 tree and 11 nodes"
        @test sprint(
            show,
            LHaloTreeReader.LHaloTree{LHaloTreeReader.LHaloNodeData}(halos[1:1], Int32[1, 2], Int32[1, 0]),
        ) == "LHaloTree with 2 trees and 1 node"
        @test sprint(show, first_progenitors(node)) ==
              "first_progenitors(LHaloNode 3 (snapnum 4, filenr 0, subhalo_index 1))"
        @test sprint(show, descendants_and_self(node)) ==
              "descendants_and_self(LHaloNode 3 (snapnum 4, filenr 0, subhalo_index 1))"
        @test sprint(show, direct_progenitors(node)) ==
              "direct_progenitors(LHaloNode 3 (snapnum 4, filenr 0, subhalo_index 1))"
        @test sprint(show, progenitor_siblings(node)) ==
              "progenitor_siblings(LHaloNode 3 (snapnum 4, filenr 0, subhalo_index 1))"

        # nodes, trees, and halo data are scalars in broadcasting
        @test (n -> n.snapnum).(node) == 4
        @test getindex.(tree, [3, 4]) == [tree[3], tree[4]]
        @test (h -> h.snapnum).(halos[3]) == 4
    end

    @testset "Inconsistent trees" begin
        cases = [
            (
                first_progenitor_sibling,
                (1, :first_progenitor, -1),
                3,
                "the descendant of the halo has no progenitors",
            ),
            (
                prev_progenitor_sibling,
                (3, :next_progenitor, -1),
                4,
                "the halo is not a progenitor of its descendant",
            ),
            (
                first_halo_in_fof,
                (2, :first_halo_in_fof_group, -1),
                2,
                "the halo has no first halo in its FoF group",
            ),
            (
                prev_halo_in_fof,
                (2, :next_halo_in_fof_group, -1),
                3,
                "the halo is not in the FoF group of its first halo in FoF",
            ),
        ]
        @testset "$(nameof(f))" for (f, (i, name, value), j, msg) in cases
            node = broken_tree(halos, i, name, value)[j]
            @test_throws "inconsistent merger tree at $(repr(node)): $msg" f(node)
        end
    end

    @testset "Type stability and allocations" begin
        function sum_snapnums(f, tree)
            s = 0
            for i in keys(tree), node in f(tree[i])
                s += node.snapnum
            end
            return s
        end
        @testset for tree in (tree,)
            N = typeof(tree[1])
            @test Base.infer_return_type(n -> n.snapnum, (N,)) == Int32
            @test Base.infer_return_type(n -> n.pos, (N,)) == SVector{3,Float32}
            for f in (
                first_progenitor,
                descendant,
                next_progenitor_sibling,
                first_progenitor_sibling,
                prev_progenitor_sibling,
                next_halo_in_fof,
            )
                @test Base.infer_return_type(f, (N,)) == Union{Nothing,N}
            end
            @test Base.infer_return_type(first_halo_in_fof, (N,)) == N
            @test Base.infer_return_type(prev_halo_in_fof, (N,)) == Union{Nothing,N}
            for f in (
                first_progenitors,
                first_progenitors_and_self,
                descendants,
                descendants_and_self,
                direct_progenitors,
                progenitor_siblings,
                halos_in_fof,
            )
                I = Base.infer_return_type(f, (N,))
                @test isconcretetype(I)
                @test eltype(I) == N
                @test Base.infer_return_type(iterate, (I,)) <: Union{Nothing,Tuple{N,N}}
                @test Base.infer_return_type(iterate, (I, N)) == Union{Nothing,Tuple{N,N}}
            end
            @test Base.infer_return_type(main_branch, (N,)) == Vector{N}
            T = Base.infer_return_type(nodes_in_tree, (N,))
            @test isconcretetype(T) && T <: AbstractVector{N}

            # the instrumentation for code coverage allocates
            if Base.JLOptions().code_coverage == 0
                for f in (
                    first_progenitors,
                    descendants_and_self,
                    direct_progenitors,
                    progenitor_siblings,
                    halos_in_fof,
                    nodes_in_tree,
                )
                    sum_snapnums(f, tree)
                    @test (@allocated sum_snapnums(f, tree)) == 0
                end
            end
        end
    end

    @testset "Reading" begin
        @test sizeof(LHaloTreeReader.LHaloNodeData) == 104
        @test sizeof(LHaloTreeReader.LHaloNodeDataMasstab) == 128
        # the conversion of the stored indices takes the first five fields as the indices
        for H in (LHaloTreeReader.LHaloNodeData, LHaloTreeReader.LHaloNodeDataMasstab)
            @test fieldnames(H)[1:5] == (
                :descendant,
                :first_progenitor,
                :next_progenitor,
                :first_halo_in_fof_group,
                :next_halo_in_fof_group,
            )
            @test all(k -> fieldtype(H, k) == Int32, 1:5)
        end
        for h in (halos[3], add_masstab(halos[3]))
            @test typeof(h)((getfield(h, name) for name in fieldnames(typeof(h)))...) == h
        end


        dir = mktempdir()
        mkpath(joinpath(dir, "treedata"))
        for (H, file_halos) in [
            (LHaloTreeReader.LHaloNodeData, local_halos),
            (LHaloTreeReader.LHaloNodeDataMasstab, add_masstab.(local_halos)),
        ]
            file = write_treefile(joinpath(dir, "treedata", "trees_005.0"), file_halos)

            t = read_tree(LHaloTree, file)
            @test t isa LHaloTreeReader.LHaloTree{H}
            @test length(t) == 2n
            @test t.tree_nhalos == [n, n]
            @test ntrees(t) == 2
            @test t.tree_halostart == [1, n + 1]
            @test t.halos == [shift_indices.(file_halos, 1); shift_indices.(file_halos, n + 1)]
            @test first_progenitor(t[n + 1]) == t[n + 2]

            @test read_tree(LHaloTree, dir, 5).halos == read_tree(LHaloTree, file).halos

            t1 = read_tree(LHaloTree, file; itree=2)
            @test t1 isa LHaloTreeReader.LHaloTree{H}
            @test t1.halos == shift_indices.(file_halos, 1)
            @test t1.tree_halostart == [1]
            @test t1.tree_nhalos == [n]
            # the traversal of the single tree gives the same halos as the traversal of the tree in all trees
            indices(f, t, start, offset) =
                [getfield(node, :index) - offset for i in 1:n for node in f(t[start + i])]
            for f in (first_progenitors, descendants_and_self, direct_progenitors, progenitor_siblings)
                @test indices(f, t1, 0, 0) == indices(f, t, n, n)
            end
            @test read_tree(LHaloTree, file; itree=1).halos == shift_indices.(file_halos, 1)
            @test read_tree(LHaloTree, dir, 5; itree=2).halos == shift_indices.(file_halos, 1)
            @test_throws "there is no tree 3 in the file, which has 2 trees" read_tree(
                LHaloTree,
                file;
                itree=3,
            )
            @test_throws "there is no tree 0 in the file, which has 2 trees" read_tree(
                LHaloTree,
                file;
                itree=0,
            )
            @test_throws TypeError read_tree(LHaloTree, file; itree=2.0)
            @test_throws TypeError read_tree(LHaloTree, dir, 5; itree=2.0)
            @test_throws TypeError read_tree(LHaloTree, dir, 5; ifile="0")
            @test_throws TypeError read_tree(LHaloTree, dir, 5; snapdigits=3.0)
            @test_throws TypeError read_tree(LHaloTree, dir, 5; orig=0)
            @test_throws TypeError read_tree(LHaloTree, file; verbose=1)
        end

        file = joinpath(dir, "trees.0")
        write_treefile(file, local_halos; ntrees=0, tot_nhalos=0, tree_nhalos=Int32[])
        open(f -> truncate(f, 8), file, "r+")
        t = read_tree(LHaloTree, file)
        @test isempty(t.tree_nhalos)
        @test isempty(t.halos)

        write_treefile(file, local_halos)
        open(f -> truncate(f, filesize(file) - 4), file, "r+")
        msg = "do not hold 22 halos of 104 bytes (LHaloNodeData) or 128 bytes (LHaloNodeDataMasstab)"
        @test_throws msg read_tree(LHaloTree, file)

        write_treefile(file, local_halos; tree_nhalos=Int32[n, n - 1])
        msg = "the numbers of halos per tree add up to 21 instead of the total number of halos 22"
        @test_throws msg read_tree(LHaloTree, file)

        # check_tree finds negative numbers of halos per tree that read_tree accepts
        write_treefile(file, local_halos; ntrees=3, tree_nhalos=Int32[n, -1, n + 1])
        @test_throws "inconsistent merger tree 2: the number of halos is negative" check_tree(
            read_tree(LHaloTree, file),
        )
        write_treefile(file, local_halos; tree_nhalos=Int32[2n + 1, -1])
        @test_throws BoundsError read_tree(LHaloTree, file)

        write_treefile(file, local_halos; ntrees=2, tot_nhalos=-1)
        @test_throws "invalid header with 2 trees and -1 halos" read_tree(LHaloTree, file)

        # a header with more trees than the file can hold
        open(f -> write(f, Int32(2^30), Int32(0)), file, "w")
        @test_throws "invalid header with 1073741824 trees and 0 halos" read_tree(LHaloTree, file)
        @test (@allocated try
            read_tree(LHaloTree, file)
        catch
        end) < 10^6
    end

    @testset "write_tree" begin
        dir = mktempdir()
        for file_halos in (local_halos, add_masstab.(local_halos))
            file = write_treefile(joinpath(dir, "trees.0"), file_halos)
            trees = read_tree(LHaloTree, file)
            written = joinpath(dir, "written.0")
            @test write_tree(written, trees) == written
            @test read(written) == read(file)
            @test read_tree(LHaloTree, written) == trees
            # a single tree is written as a file with one tree
            @test read_tree(LHaloTree, write_tree(written, read_tree(LHaloTree, file; itree=2))) ==
                  read_tree(LHaloTree, file; itree=2)
        end

        # random trees
        rng = Xoshiro(4)
        trees = [SyntheticTree(rng, 20, rand(rng, (1, 10, 100))) for _ in 1:10]
        file = write_synthetic_treefile(joinpath(dir, "trees_020.0"), trees)
        @test read(write_tree(joinpath(dir, "written.0"), read_tree(LHaloTree, file))) == read(file)

        # a file without halos
        open(f -> write(f, Int32(0), Int32(0)), file, "w")
        @test read(write_tree(joinpath(dir, "written.0"), read_tree(LHaloTree, file))) == read(file)
    end

    @testset "tree_index and extract_tree" begin
        file = joinpath(mktempdir(), "trees_005.0")
        for (H, file_halos) in [
            (LHaloTreeReader.LHaloNodeData, local_halos),
            (LHaloTreeReader.LHaloNodeDataMasstab, add_masstab.(local_halos)),
        ]
            write_treefile(file, file_halos)
            t = read_tree(LHaloTree, file)
            t1 = read_tree(LHaloTree, file; itree=2)
            @test tree_index(t[1]) == 1
            @test tree_index(t[n]) == 1
            @test tree_index(t[n + 1]) == 2
            @test tree_index(t[2n]) == 2
            @test tree_index(t1[n]) == 1
            for i in (1, 5, n, n + 1, n + 7, 2n)
                te = extract_tree(t[i])
                @test te isa LHaloTreeReader.LHaloTree{H}
                @test te == read_tree(LHaloTree, file; itree=tree_index(t[i]))
                @test hash(te) == hash(read_tree(LHaloTree, file; itree=tree_index(t[i])))
                @test te.tree_halostart == [1]
                @test te.tree_nhalos == [n]
            end
            te = extract_tree(t1[3])
            @test te == t1
            @test te.halos !== t1.halos
            @test te[3] != t1[3]
            @test t == read_tree(LHaloTree, file)
            @test t != t1
            @test Base.infer_return_type(extract_tree, (typeof(t[1]),)) == LHaloTreeReader.LHaloTree{H}
            @test Base.infer_return_type(tree_index, (typeof(t[1]),)) == Int
        end

        # random trees
        rng = Xoshiro(3)
        trees = [SyntheticTree(rng, 20, rand(rng, (1, 10, 100))) for _ in 1:10]
        full = read_tree(LHaloTree, write_synthetic_treefile(joinpath(mktempdir(), "trees_020.0"), trees))
        for (k, t) in pairs(trees), j in unique((1, length(t), rand(rng, 1:length(t))))
            node = full[full.tree_halostart[k] + j - 1]
            @test tree_index(node) == k
            @test extract_tree(node).halos == shift_indices.(halo_data(t), 1)
        end
    end

    @testset "Traversal compared with brute force" begin
        rng = Xoshiro(1)
        trees = [SyntheticTree(rng, 20, rand(rng, (1, 10, 100, 1000))) for _ in 1:30]
        file = write_synthetic_treefile(joinpath(mktempdir(), "trees_020.0"), trees)
        full = read_tree(LHaloTree, file)
        @test full.tree_nhalos == length.(trees)

        functions = (
            first_progenitor,
            descendant,
            next_progenitor_sibling,
            prev_progenitor_sibling,
            first_progenitor_sibling,
            first_halo_in_fof,
            next_halo_in_fof,
            prev_halo_in_fof,
            first_progenitors,
            first_progenitors_and_self,
            descendants,
            descendants_and_self,
            direct_progenitors,
            progenitor_siblings,
        )
        # the results of `f` for `node` as halo numbers within the tree that starts at index `start` of `tree`
        local_numbers(node::LHaloTreeReader.LHaloNode, start) = getfield(node, :index) - start + 1
        local_numbers(::Nothing, start) = nothing
        local_numbers(nodes, start) = [local_numbers(node, start) for node in nodes]

        @testset "$(nameof(f))" for f in functions
            mismatches = Tuple{Int,Int,Bool}[]
            for (k, t) in pairs(trees)
                single = read_tree(LHaloTree, file; itree=k)
                for (tree, start, issingle) in ((full, Int(full.tree_halostart[k]), false), (single, 1, true))
                    for j in 1:length(t)
                        result = local_numbers(f(tree[start + j - 1]), start)
                        result == getproperty(expected_relations(t, j), nameof(f)) ||
                            push!(mismatches, (k, j, issingle))
                    end
                end
            end
            @test isempty(mismatches)
        end

        # the nodes of the tree are the halos of the tree, which the default traversal finds as well since each
        # synthetic tree has a single root
        mismatches = Tuple{Int,Int}[]
        for (k, t) in pairs(trees)
            start = Int(full.tree_halostart[k])
            treenodes = [full[start + j - 1] for j in 1:length(t)]
            for j in 1:length(t)
                node = full[start + j - 1]
                default = invoke(nodes_in_tree, Tuple{MergerTreeInterface.AbstractMergerTreeNode}, node)
                nodes_in_tree(node) == treenodes && Set(default) == Set(treenodes) ||
                    push!(mismatches, (k, j))
            end
        end
        @test isempty(mismatches)

        MergerTreeInterface.test_interface(collect(full))
        MergerTreeInterface.test_interface(collect(read_tree(LHaloTree, file; itree=length(trees))))
    end

    @testset "check_tree" begin
        rng = Xoshiro(2)
        trees = [SyntheticTree(rng, 20, 300) for _ in 1:3]
        file = write_synthetic_treefile(joinpath(mktempdir(), "trees_020.0"), trees)
        @test isnothing(check_tree(read_tree(LHaloTree, file)))
        @test isnothing(check_tree(read_tree(LHaloTree, file; itree=2)))
        if Base.JLOptions().code_coverage == 0
            full = read_tree(LHaloTree, file)
            @test (@allocated check_tree(full)) == 0
        end

        # a tree with a halo with at least two progenitors and a FoF group with at least two halos
        t = trees[findfirst(
            t -> any(>=(2) ∘ length, t.progenitors) && any(>=(2) ∘ length, t.fof_groups),
            trees,
        )]
        data = shift_indices.(halo_data(t), 1)
        nt = length(t)
        broken(i, name, value) = broken_tree(data, i, name, value)
        @test isnothing(check_tree(broken(1, :len, 1)))
        H = LHaloTreeReader.LHaloNodeData
        @test_throws "inconsistent merger tree 2: the number of halos is negative" check_tree(
            LHaloTreeReader.LHaloTree{H}(data, Int32[1, nt + 1], Int32[nt, -1]),
        )
        @test_throws "inconsistent merger tree 2: the tree starts at halo 3 instead of halo 2" check_tree(
            LHaloTreeReader.LHaloTree{H}(data, Int32[1, 3], Int32[1, nt - 1]),
        )
        msg = "inconsistent merger trees: there are 1 starts of trees, but 2 numbers of halos of trees"
        @test_throws msg check_tree(LHaloTreeReader.LHaloTree{H}(data, Int32[1], Int32[nt, 0]))
        msg = "the numbers of halos of the trees add up to $(nt - 1) instead of the number of halos $nt"
        @test_throws msg check_tree(LHaloTreeReader.LHaloTree{H}(data, Int32[1], Int32[nt - 1]))

        d = findfirst(p -> length(p) >= 2, t.progenitors)  # halo with several progenitors
        p1, p2 = t.progenitors[d][1], t.progenitors[d][end]
        g = t.fof_groups[findfirst(g -> length(g) >= 2, t.fof_groups)]  # FoF group with several halos
        # a halo without progenitors in a FoF group, but not its first halo
        gm = t.fof_groups[findfirst(g -> any(m -> isempty(t.progenitors[m]), g[2:end]), t.fof_groups)]
        m = gm[findlast(m -> isempty(t.progenitors[m]), gm)]

        cases = [
            (
                (2, :descendant, nt + 1),
                "halo 2 refers to halo $(nt + 1) in the field descendant, which is outside of its tree",
            ),
            ((g[2], :first_halo_in_fof_group, -1), "halo $(g[2]) has no first halo in its FoF group"),
            ((1, :descendant, 1), "the descendant 1 of halo 1 is not at a later snapshot"),
            ((1, :next_progenitor, 1), "halo 1 has a next progenitor, but no descendant"),
            (
                (p2, :first_progenitor, p1),
                "halo $p1 is a progenitor of halo $p2, but its descendant is not halo $p2",
            ),
            (
                (p2, :next_progenitor, p1),
                "the progenitors of halo $d form a cycle through their next progenitors",
            ),
            (
                (p1, :next_progenitor, -1),
                "not every halo with a descendant is among the progenitors of its descendant",
            ),
            ((g[2], :first_halo_in_fof_group, g[2]), "but its first halo in FoF is not halo"),
            (
                (m, :snapnum, t.snapnum[m] - 1),
                "halo $m is in the FoF group of halo $(gm[1]), but at a different snapshot",
            ),
            (
                (g[end], :next_halo_in_fof_group, g[1]),
                "the halos of the FoF group of halo $(g[1]) form a cycle through their next halos",
            ),
            (
                (g[1], :next_halo_in_fof_group, -1),
                "not every halo is in the FoF group of its first halo in FoF",
            ),
        ]
        for ((i, name, value), msg) in cases
            @test_throws msg check_tree(broken(i, name, value))
        end
        @test_throws "inconsistent merger tree 1: halo 2 refers to halo" check_tree(
            broken(2, :descendant, nt + 1),
        )
    end

    @testset "GadgetIO" begin
        ind = 9
        halonode = halos[ind]
        snapnum = halonode.snapnum
        haloid = HaloID(halonode.filenr, halonode.subhalo_index + 1)
        @test get_halonode(tree, snapnum, haloid) == tree[ind]
        @test_throws "there is no halo with HaloID(0, 5) at snapshot 4 in the merger trees" get_halonode(
            tree,
            snapnum + 1,
            haloid,
        )

        @test get_haloid(halonode) == haloid
        @test get_haloid(tree[ind]) == haloid
    end
end
