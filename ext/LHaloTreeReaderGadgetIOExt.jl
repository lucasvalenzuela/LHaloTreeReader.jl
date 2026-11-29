module LHaloTreeReaderGadgetIOExt

using GadgetIO: HaloID
using LHaloTreeReader: LHaloTreeReader, AbstractLHaloNodeData, LHaloNode, LHaloTree

function LHaloTreeReader.get_halonode(trees::LHaloTree, snapnum::Integer, haloid::HaloID)
    filenr = haloid.file
    idx = haloid.id - 1  # convert 1-index to 0-index

    for (i, h) in pairs(trees.halos)
        h.snapnum == snapnum && h.filenr == filenr && h.subhalo_index == idx && return LHaloNode(trees, i)
    end

    throw(ArgumentError("there is no halo with $haloid at snapshot $snapnum in the merger trees"))
end

LHaloTreeReader.get_haloid(h::Union{LHaloNode,AbstractLHaloNodeData}) = HaloID(h.filenr, h.subhalo_index + 1)

end
