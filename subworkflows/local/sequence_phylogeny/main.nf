nextflow.enable.types = true

include { MAFFT_ALIGN                       } from '../../../modules/nf-core/mafft/align'
include { MUSCLE5_SUPER5                    } from '../../../modules/nf-core/muscle5/super5'
include { TRIMAL                            } from '../../../modules/nf-core/trimal'
include { AMAS_CONCAT                       } from '../../../modules/local/amas/concat'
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
    skip_alignment_trimming: Boolean
    tree_builder: String
    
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

        ch_aln = ch_muscle_out.alignment
        
    }

    // -----------------------------------------------
    // TRIMMING OF SPURIOUS ALIGNMENTS
    // -----------------------------------------------

    if ( !skip_alignment_trimming ) {
    
        ch_trimal_out = TRIMAL( ch_aln, [] )

        ch_aln = ch_trimal_out.trimal
        
    }

    // -----------------------------------------------
    // CONCATENATE ALIGNMENTS (SUPERMATRIX)
    // -----------------------------------------------

    def input_format = 'fasta'
    def data_type = 'aa'

    ch_amas_concat_input = ch_aln
                        .map { meta, aln -> aln }
                        .collect(sort: true)
                        .map { alns -> [[id: 'all_alignments'], alns] }
    
    ch_amas_concat_out = AMAS_CONCAT(
        ch_amas_concat_input,
        input_format,
        data_type
    )

    ch_supermatrix = ch_amas_concat_out.fasta
                        .map{ meta, fasta -> [[id: 'supermatrix'], fasta] }

    // -----------------------------------------------
    // BUILDING TREE
    // -----------------------------------------------

    if ( tree_builder == 'iqtree' ) {
    
        ch_iqtree_out = IQTREE(
            ch_supermatrix.map { meta, aln -> [meta, aln, []] },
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

        ch_phylogeny = ch_iqtree_out.phylogeny

    } else {

        ch_fastree_out = FASTTREE( ch_supermatrix )

        ch_phylogeny = ch_fastree_out.phylogeny
    
    }

    
    emit:
    phylogeny = ch_phylogeny.map { meta, file -> file }


}
