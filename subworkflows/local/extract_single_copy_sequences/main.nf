nextflow.enable.types = true

include { GET_SINGLE_COPY_BUSCO_PROTEINS                      } from '../../../modules/local/get_single_copy_busco_proteins'
include { EXTRACT_SEQUENCES                                   } from '../../../modules/local/extract_sequences'

/*
========================================================================================
    SUBWORKFLOW TO EXTRACT SINGLE COPY SEQUENCES FROM EACH FASTA FILE USING BUSCO RESULTS
========================================================================================
*/

record Samplesheet {
    id: String
    fasta: Path
    single_copy_proteins: Path
    full_table: Path
}

workflow EXTRACT_SINGLE_COPY_SEQUENCES {

    take:
    ch_main: Channel<Samplesheet>
    min_presence_threshold

    main:

    // -----------------------------------------------
    // GET LIST OF SINGLE COPY PROTEINS PRESENT IN AT LEAST min_presence_threshold %
    // -----------------------------------------------

    ch_filtered_table = GET_SINGLE_COPY_BUSCO_PROTEINS(
        ch_main.map { rec -> rec.full_table }.toSortedList(),
        min_presence_threshold
    )

    // -----------------------------------------------
    // EXTRACT SEQUENCES CORRESPONDING TO SELECTED SINGLE COPY PROTEINS FOR EACH FASTA
    // -----------------------------------------------

    ch_extracted_sequences = EXTRACT_SEQUENCES(
        ch_main.map { rec -> record(id: rec.id, fasta: rec.single_copy_proteins) }, 
        ch_filtered_table.map { rec -> rec.table }.first() // one item
    )

    emit:
    ch_main.join(
        ch_extracted_sequences.map { rec -> record(id: rec.id, single_copy_proteins_fasta: rec.fasta)},
        by: 'id'
    )




}
