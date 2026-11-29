"""
    abstract type AbstractLHaloNodeData end

Abstract type for the data of a halo in a merger tree of `L-HaloTree`.
"""
abstract type AbstractLHaloNodeData end

for (H, field) in zip([:LHaloNodeData, :LHaloNodeDataMasstab], [:(), :(submasstab::SVector{6,Float32})])
    quote
        struct $H <: AbstractLHaloNodeData
            descendant::Int32
            first_progenitor::Int32
            next_progenitor::Int32
            first_halo_in_fof_group::Int32
            next_halo_in_fof_group::Int32
            len::Int32
            m_mean200::Float32
            m_crit200::Float32
            m_tophat::Float32
            pos::SVector{3,Float32}
            vel::SVector{3,Float32}
            veldisp::Float32
            vmax::Float32
            spin::SVector{3,Float32}
            most_bound_id::UInt64
            snapnum::Int32
            filenr::Int32
            subhalo_index::Int32
            subhalf_mass::Float32
            $field
        end
    end |> eval
end

@doc """
    struct LHaloNodeData <: AbstractLHaloNodeData
        descendant::Int32
        first_progenitor::Int32
        next_progenitor::Int32
        first_halo_in_fof_group::Int32
        next_halo_in_fof_group::Int32
        len::Int32
        m_mean200::Float32
        m_crit200::Float32
        m_tophat::Float32
        pos::SVector{3,Float32}
        vel::SVector{3,Float32}
        veldisp::Float32
        vmax::Float32
        spin::SVector{3,Float32}
        most_bound_id::UInt64
        snapnum::Int32
        filenr::Int32
        subhalo_index::Int32
        subhalf_mass::Float32
    end

Data of a halo in the standard format of `L-HaloTree`.

The first five fields are indices into a vector of halo nodes, which is generally read through
[`read_tree`](@ref).
""" LHaloNodeData

@doc """
    struct LHaloNodeDataMasstab <: AbstractLHaloNodeData
        ...
        submasstab::SVector{6,Float32}
    end

Same as [`LHaloNodeData`](@ref), with the additional last field `submasstab`, the masses of the subhalo by
particle type.
""" LHaloNodeDataMasstab

"""
    struct LHaloTree{H<:AbstractLHaloNodeData}
        ntrees::Int32
        tot_nhalos::Int32
        tree_halostart::Vector{Int32}
        tree::Vector{Int32}
        tree_nhalos::Vector{Int32}
        halos::Vector{H}
        global_indices::Bool
    end

Container of the merger trees of a file created by `L-HaloTree`.

# Fields
| Name              | Type            | Meaning                                                                     |
| :---------------- | :-------------- | :-------------------------------------------------------------------------- |
| `ntrees`          | `Int32`         | number of merger trees available                                            |
| `tot_nhalos`      | `Int32`         | number of halos across all merger trees                                     |
| `tree_halostart`  | `Vector{Int32}` | Vector of length `ntrees` with indices where in `halos` the nth tree starts |
| `tree`            | `Vector{Int32}` | Vector of length `tot_nhalos` with indices which tree a halo belongs to     |
| `tree_nhalos`     | `Vector{Int32}` | Vector of length `ntrees` with number of halos per tree                     |
| `halos`           | `Vector{H}`     | Vector of length `tot_nhalos` containing the halos themselves               |
| `global_indices`  | `Bool`          | `false` if the indices are within the respective trees and 1-indexed        |
"""
struct LHaloTree{H<:AbstractLHaloNodeData}
    ntrees::Int32
    tot_nhalos::Int32
    tree_halostart::Vector{Int32}
    tree::Vector{Int32}
    tree_nhalos::Vector{Int32}
    halos::Vector{H}
    global_indices::Bool
end


Base.broadcastable(h::AbstractLHaloNodeData) = Ref(h)


function Base.show(io::IO, h::AbstractLHaloNodeData)
    print(io, "$(_stringtypeof(h)) $(get_haloid(h)) at snap $(h.snapnum)")
end

function Base.show(io::IO, mime::MIME"text/plain", h::AbstractLHaloNodeData)
    printstyled(io, _stringtypeof(h); bold=true)
    print(io, " $(get_haloid(h)) at snap $(h.snapnum)")
end

_stringtypeof(h::LHaloNodeDataMasstab) = "LHaloNodeDataMasstab"
_stringtypeof(h::LHaloNodeData) = "LHaloNodeData"


Base.broadcastable(tree::LHaloTree) = Ref(tree)

function Base.show(io::IO, mime::MIME"text/plain", tree::LHaloTree)
    printstyled(io, "LHaloTree"; bold=true)
    print(io, "\n with $(tree.ntrees) trees and $(tree.tot_nhalos) subhalos")
end
