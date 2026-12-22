nextflow.enable.types = true

include { SEQKIT_SEQ          } from '../../../modules/nf-core/seqkit/seq'
include { SEQKIT_STATS        } from '../../../modules/nf-core/seqkit/stats'

/*
========================================================================================
    SUBWORKFLOW TO CHECK FASTA FILES AND DETERMINE THE SEQUENCE TYPE
========================================================================================
*/

record Input {
    id: String
    fasta: Path
}

workflow FASTA_PREPARATION {

    take:
    ch_main: Channel<Input>

    main:

    // -----------------------------------------------
    // CLEANING FASTA FILES
    // -----------------------------------------------
    
    ch_seq_out = SEQKIT_SEQ( 
        ch_main.map{ rec -> [[id: rec.id], rec.fasta] } 
    )

    // REPLACING ORIGINAL FASTA BY CLEANED FASTA
    ch_main = ch_main.join(
        ch_seq_out.fastx.map{ meta, fasta -> record(id: meta.id, fasta: fasta) },
        by: 'id'
    )

    // -----------------------------------------------
    // CHECK SEQUENCE TYPE (PROTEINS OR GENOME) OF EACH FASTA
    // -----------------------------------------------

    ch_stats_out = SEQKIT_STATS(
        ch_main.map{ rec -> [[id: rec.id], rec.fasta] } 
    )

    ch_seqtype = ch_stats_out.stats.map { meta, tsv ->
        def stat_map = tsv.splitCsv(sep: "\t", header: true)
        def busco_mode = stat_map["type"][0] == "Protein" ? "proteins" : "genome"
        record(id: meta.id, mode: busco_mode)
    }

    ch_main = ch_main.join(ch_seqtype, by: 'id')

    emit:
    prepared = ch_main
    stats = ch_stats_out.stats.map { meta, file -> file }
    
}