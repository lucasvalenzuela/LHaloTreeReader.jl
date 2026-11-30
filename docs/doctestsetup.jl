# Setup of the doctests, included by docs/make.jl and by the doctests in CI, so that both run with the same
# setup.
using Documenter: DocMeta
using LHaloTreeReader

# A directory with the file treedata/trees_005.0 in the standard format of L-HaloTree with two merger trees.
# The doctests run in this directory, so that their examples read the file like users read their own files.
# The first tree has 11 halos from snapshot 5 back to snapshot 1, the second one 3 halos from snapshot 5 back
# to snapshot 3. The indices are 0-based within the trees, with -1 for none.
const DOCTEST_DIR = let
    # descendant, first progenitor, next progenitor, first and next halo in FoF group, snapshot, subhalo index
    trees = [
        [
            (-1, 1, -1, 0, -1, 5, 0),
            (0, 4, 2, 1, 2, 4, 0),
            (0, 7, 3, 1, -1, 4, 1),
            (0, -1, -1, 3, -1, 4, 2),
            (1, 9, 5, 4, 5, 3, 0),
            (1, -1, 6, 4, 6, 3, 1),
            (1, -1, -1, 4, -1, 3, 2),
            (2, -1, 8, 7, 8, 3, 3),
            (2, -1, -1, 7, -1, 3, 4),
            (4, 10, -1, 9, -1, 2, 0),
            (9, -1, -1, 10, -1, 1, 0),
        ],
        [(-1, 1, -1, 0, -1, 5, 1), (0, 2, -1, 1, -1, 4, 3), (1, -1, -1, 2, -1, 3, 5)],
    ]
    dir = mktempdir()
    mkpath(joinpath(dir, "treedata"))
    open(joinpath(dir, "treedata", "trees_005.0"), "w") do f
        write(f, Int32(length(trees)), Int32(sum(length, trees)), Int32[length(t) for t in trees])
        for t in trees, (desc, fprog, nprog, ffof, nfof, snapnum, subhalo_index) in t
            write(f, Int32[desc, fprog, nprog, ffof, nfof, 100])  # indices and number of particles
            write(f, Float32[1e10, 1e10, 1e10])                   # masses
            write(f, Float32[1, 2, 3], Float32[0, 0, 0])          # position and velocity
            write(f, Float32[100, 200], Float32[0, 0, 0])         # velocity dispersion, vmax, spin
            write(f, UInt64(1))                                   # most bound ID
            write(f, Int32[snapnum, 0, subhalo_index], 5.0f9)     # snapshot, file, subhalo index, SubHalfMass
        end
    end
    dir
end

# The setup changes into the directory of the tree file, and the teardown changes back.
const DOCTEST_SETUP = :(using LHaloTreeReader; _doctest_cwd = pwd(); cd($DOCTEST_DIR))
const DOCTEST_TEARDOWN = :(cd(_doctest_cwd))

DocMeta.setdocmeta!(LHaloTreeReader, :DocTestSetup, DOCTEST_SETUP; recursive=true)
DocMeta.setdocmeta!(LHaloTreeReader, :DocTestTeardown, DOCTEST_TEARDOWN; recursive=true)
