# Random merger trees in the standard format of L-HaloTree, together with their structure, from which the
# results of the traversal functions follow directly.

using Random: AbstractRNG, shuffle!

# The structure of a tree with halos 1 to n: the snapshot number and descendant (0 for none) of each halo, the
# progenitors of each halo from the first one on, and the FoF groups from their first halo on.
struct SyntheticTree
    snapnum::Vector{Int}
    descendant::Vector{Int}
    progenitors::Vector{Vector{Int}}
    fof_groups::Vector{Vector{Int}}
end

function SyntheticTree(rng::AbstractRNG, nsnap, maxhalos)
    snapnum = [nsnap]
    descendant = [0]
    i = 1
    while i <= length(snapnum) && length(snapnum) < maxhalos
        if snapnum[i] > 1
            # halos skip a snapshot now and then
            for _ in 1:rand(rng, (0, 1, 1, 1, 2, 3))
                push!(snapnum, snapnum[i] - (snapnum[i] > 2 && rand(rng) < 0.1 ? 2 : 1))
                push!(descendant, i)
            end
        end
        i += 1
    end
    progenitors = [Int[] for _ in snapnum]
    for j in eachindex(descendant)
        descendant[j] == 0 || push!(progenitors[descendant[j]], j)
    end
    fof_groups = Vector{Int}[]
    for s in unique(snapnum)
        halos = shuffle!(rng, findall(==(s), snapnum))
        while !isempty(halos)
            push!(fof_groups, splice!(halos, 1:min(length(halos), rand(rng, 1:3))))
        end
    end
    return SyntheticTree(snapnum, descendant, progenitors, fof_groups)
end

Base.length(t::SyntheticTree) = length(t.snapnum)

# The halo data of the tree with 0-based indices within the tree, as stored in the files.
function halo_data(t::SyntheticTree)
    first_progenitor = [isempty(p) ? 0 : p[1] for p in t.progenitors]
    next_progenitor = zeros(Int, length(t))
    for p in t.progenitors, k in 1:(length(p) - 1)
        next_progenitor[p[k]] = p[k + 1]
    end
    first_in_fof = zeros(Int, length(t))
    next_in_fof = zeros(Int, length(t))
    for g in t.fof_groups, (k, j) in pairs(g)
        first_in_fof[j] = g[1]
        next_in_fof[j] = k < length(g) ? g[k + 1] : 0
    end
    stored(j) = Int32(j - 1)
    return map(1:length(t)) do j
        LHaloTreeReader.LHaloNodeData(
            stored(t.descendant[j]),
            stored(first_progenitor[j]),
            stored(next_progenitor[j]),
            stored(first_in_fof[j]),
            stored(next_in_fof[j]),
            Int32(10),
            1.0f0,
            1.0f0,
            1.0f0,
            SVector{3,Float32}(j, 0, 0),
            SVector{3,Float32}(0, 0, 0),
            1.0f0,
            1.0f0,
            SVector{3,Float32}(0, 0, 0),
            UInt64(j),
            Int32(t.snapnum[j]),
            Int32(0),
            Int32(j - 1),
            1.0f0,
        )
    end
end

function write_synthetic_treefile(file, trees)
    open(file, "w") do f
        write(f, Int32(length(trees)), Int32(sum(length, trees)), Int32[length(t) for t in trees])
        for t in trees
            write(f, halo_data(t))
        end
    end
    return file
end

# The expected results of the traversal functions for halo `j` of the tree, as halo numbers within the tree,
# or `nothing`.
function expected_relations(t::SyntheticTree, j)
    desc = t.descendant[j]
    siblings = desc == 0 ? Int[] : t.progenitors[desc]
    k = findfirst(==(j), siblings)
    group = t.fof_groups[findfirst(g -> j in g, t.fof_groups)]
    l = findfirst(==(j), group)
    # the halos that follow halo `j` through `next` until it returns `nothing`
    function chain(next)
        c = Int[]
        i = next(j)
        while !isnothing(i)
            push!(c, i)
            i = next(i)
        end
        return c
    end
    first_prog(i) = isempty(t.progenitors[i]) ? nothing : t.progenitors[i][1]
    desc_of(i) = t.descendant[i] == 0 ? nothing : t.descendant[i]
    return (
        first_progenitor=first_prog(j),
        descendant=desc_of(j),
        next_progenitor_sibling=isnothing(k) || k == length(siblings) ? nothing : siblings[k + 1],
        prev_progenitor_sibling=isnothing(k) || k == 1 ? nothing : siblings[k - 1],
        first_progenitor_sibling=isempty(siblings) ? nothing : siblings[1],
        first_halo_in_fof=group[1],
        next_halo_in_fof=l == length(group) ? nothing : group[l + 1],
        prev_halo_in_fof=l == 1 ? nothing : group[l - 1],
        first_progenitors=chain(first_prog),
        first_progenitors_and_self=[j; chain(first_prog)],
        descendants=chain(desc_of),
        descendants_and_self=[j; chain(desc_of)],
        direct_progenitors=t.progenitors[j],
        progenitor_siblings=isnothing(k) ? Int[] : siblings[(k + 1):end],
    )
end
