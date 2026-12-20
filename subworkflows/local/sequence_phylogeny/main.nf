nextflow.enable.types = true

include { MAFFT_ALIGN                       } from '../../../modules/nf-core/mafft/align'
include { MUSCLE5_SUPER5                    } from '../../../modules/nf-core/muscle5/super5'
include { TRIMAL                            } from '../../../modules/nf-core/trimal'
include { IQTREE                            } from '../../../modules/nf-core/iqtree'
include { FASTTREE                          } from '../../../modules/nf-core/fasttree'

/*
========================================================================================
    SUBWORKFLOW TO BUILD PHYLOGENY
========================================================================================
*/

record Input {
    id: String
    fasta: Path
}

workflow SEQUENCE_PHYLOGENY {

    take:
    ch_main: Channel<Input>
    sequence_aligner: String

    main:

    // -----------------------------------------------
    // SEQUENCE ALIGNMENT
    // -----------------------------------------------

    def compress = false
    
    if (sequence_aligner == "mafft") {
        
        ch_mafft_out = MAFFT_ALIGN(
            ch_main.map { rec -> [[id: rec.id], rec.fasta] },
            [[:], []],
            [[:], []],
            [[:], []],
            [[:], []],
            [[:], []],
            compress
        )

        ch_aln = ch_mafft_out.fas
        
    } else { // muscle_super5
    
        ch_muscle_out = MUSCLE5_SUPER5(
            ch_main.map { rec -> [[id: rec.id], rec.fasta] },
            compress
        )

        ch_aln = ch_muscle_out.aln
        
    }

    // -----------------------------------------------
    // TRIMMING OF SPURIOUS ALIGNMENTS
    // -----------------------------------------------

    ch_trimal_out = TRIMAL( ch_aln, [] )

    // -----------------------------------------------
    // BUILDING TREE
    // -----------------------------------------------

    ch_iqtree_out = IQTREE(
        ,
        [],
        [],
        [],
        [],
        [],
        [],
        [],
        [],
        [],
        [],
        [],
        [],
    )

    
    emit:
    channel.empty()


}
