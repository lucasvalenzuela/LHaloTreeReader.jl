"""
    abstract type AbstractHaloNode end

Abstract type for a halo node in a merger tree.
"""
abstract type AbstractHaloNode end

for (H, field) in zip([:HaloNodeNoMasstab, :HaloNode], [:(), :(submasstab::SVector{6,Float32})])
    quote
        struct $H <: AbstractHaloNode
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
    struct HaloNode <: AbstractHaloNode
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
        submasstab::SVector{6,Float32}
    end

Halo node of a Gadget merger tree.

The first five fields are indices into a vector of halo nodes, which is generally read through
[`read_tree`](@ref).
""" HaloNode

@doc """
    struct HaloNodeNoMasstab <: AbstractHaloNode
        ...
    end

Same as [`HaloNode`](@ref), but without the last field `submasstab`.
""" HaloNodeNoMasstab

"""
    struct GadgetHaloTree{H<:AbstractHaloNode}
        ntrees::Int32
        tot_nhalos::Int32
        tree_halostart::Vector{Int32}
        tree::Vector{Int32}
        tree_nhalos::Vector{Int32}
        halos::Vector{H}
        global_indices::Bool
    end

Container of a Gadget merger tree.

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
struct GadgetHaloTree{H<:AbstractHaloNode}
    ntrees::Int32
    tot_nhalos::Int32
    tree_halostart::Vector{Int32}
    tree::Vector{Int32}
    tree_nhalos::Vector{Int32}
    halos::Vector{H}
    global_indices::Bool
end


Base.broadcastable(h::AbstractHaloNode) = Ref(h)


function Base.show(io::IO, h::AbstractHaloNode)
    print(io, "$(_stringtypeof(h)) $(get_haloid(h)) at snap $(h.snapnum)")
end

function Base.show(io::IO, mime::MIME"text/plain", h::AbstractHaloNode)
    printstyled(io, _stringtypeof(h); bold=true)
    print(io, " $(get_haloid(h)) at snap $(h.snapnum)")
end

_stringtypeof(h::HaloNode) = "HaloNode"
_stringtypeof(h::HaloNodeNoMasstab) = "HaloNodeNoMasstab"


Base.broadcastable(tree::GadgetHaloTree) = Ref(tree)

function Base.show(io::IO, mime::MIME"text/plain", tree::GadgetHaloTree)
    printstyled(io, "GadgetHaloTree"; bold=true)
    print(io, "\n with $(tree.ntrees) trees and $(tree.tot_nhalos) subhalos")
end
