include { GET_SINGLE_COPY_BUSCO_PROTEINS                      } from '../../../modules/local/get_single_copy_busco_proteins'
include { EXTRACT_SEQUENCES                                   } from '../../../modules/local/extract_sequences'




/*
========================================================================================
    SUBWORKFLOW TO DOWNLOAD EXPRESSIONATLAS ACCESSIONS AND DATASETS
========================================================================================
*/

workflow EXTRACT_SINGLE_COPY_SEQUENCES {

    take:
    ch_proteome
    ch_full_table
    min_presence_threshold

    main:

    GET_SINGLE_COPY_BUSCO_PROTEINS(
        ch_full_table.map{ meta, file -> file }.toSortedList(),
        min_presence_threshold
    )

    EXTRACT_SEQUENCES(
        ch_proteome,
        GET_SINGLE_COPY_BUSCO_PROTEINS.out.table
    )

    emit:
    fasta = EXTRACT_SEQUENCES.out.fasta




}
