nextflow.enable.types = true

include { SEQKIT_CONCAT                        } from '../../../modules/nf-core/seqkit/concat'
include { GET_SINGLE_COPY_BUSCO_PROTEINS                      } from '../../../modules/local/get_single_copy_busco_proteins'
include { EXTRACT_SEQUENCES                                   } from '../../../modules/local/extract_sequences'

/*
========================================================================================
    SUBWORKFLOW TO EXTRACT SINGLE COPY SEQUENCES FROM EACH FASTA FILE USING BUSCO RESULTS
========================================================================================
*/

record Input {
    id: String
    fasta: Path
}

record BuscoOutput {
    single_copy_proteins: Path
    full_table: Path
}

workflow EXTRACT_SINGLE_COPY_SEQUENCES {

    take:
    ch_main: Channel<Input>
    ch_busco_out: Channel<BuscoOutput>
    min_presence_threshold

    main:

    // -----------------------------------------------
    // CONCATENATE SINGLE COPY BUSCO PROTEINS 
    // -----------------------------------------------

    ch_concat_out = SEQKIT_CONCAT( 
        ch_busco_out.map { rec -> [[id: rec.id], rec.single_copy_faa.toSorted() ] }
    )

    ch_main = ch_main.join(
        ch_concat_out.fastx.map { meta, fasta -> record(id: meta.id, single_copy_proteins: fasta)},
        by: 'id'
    )

    // -----------------------------------------------
    // GET LIST OF SINGLE COPY PROTEINS PRESENT IN AT LEAST min_presence_threshold %
    // -----------------------------------------------

    ch_filtered_table = GET_SINGLE_COPY_BUSCO_PROTEINS(
        ch_busco_out.map { rec -> rec.full_table }.toSortedList(),
        min_presence_threshold
    )

    ch_filtered_table = ch_filtered_table.map { rec -> rec.table } // one item

    // -----------------------------------------------
    // EXTRACT SEQUENCES CORRESPONDING TO SELECTED SINGLE COPY PROTEINS FOR EACH FASTA
    // -----------------------------------------------

    ch_extracted_sequences = EXTRACT_SEQUENCES(
        ch_main.map { rec -> record(id: rec.id, fasta: rec.single_copy_proteins) }, 
        ch_filtered_table
    )

    emit:
    results = ch_main.join(
        ch_extracted_sequences.map { rec -> record(id: rec.id, filtered_single_copy_proteins: rec.fasta)},
        by: 'id'
    )
    filtered_table = ch_filtered_table




}
