# Setup of the doctests, included by docs/make.jl and by the doctests in CI, so that both run with the same setup.
using Documenter: DocMeta
using LHaloTreeReader

# A file in the standard format of L-HaloTree with two merger trees, whose path is `treefile` in the doctests.
# The first tree has 11 halos from snapshot 5 back to snapshot 1, the second one 3 halos from snapshot 5 back to
# snapshot 3. The indices are 0-based within the trees, with -1 for none.
const DOCTEST_TREEFILE = let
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
    file = joinpath(mktempdir(), "trees_005.0")
    open(file, "w") do f
        write(f, Int32(length(trees)), Int32(sum(length, trees)), Int32[length(t) for t in trees])
        for t in trees, (desc, fprog, nprog, ffof, nfof, snapnum, subhalo_index) in t
            write(f, Int32[desc, fprog, nprog, ffof, nfof, 100])  # indices and number of particles
            write(f, Float32[1e10, 1e10, 1e10])                   # masses
            write(f, Float32[1, 2, 3], Float32[0, 0, 0])          # position and velocity
            write(f, Float32[100, 200], Float32[0, 0, 0])         # velocity dispersion, vmax, spin
            write(f, UInt64(1), Int32[snapnum, 0, subhalo_index], 5.0f9)
        end
    end
    file
end

DocMeta.setdocmeta!(
    LHaloTreeReader,
    :DocTestSetup,
    :(using LHaloTreeReader; treefile = $DOCTEST_TREEFILE);
    recursive=true,
)
