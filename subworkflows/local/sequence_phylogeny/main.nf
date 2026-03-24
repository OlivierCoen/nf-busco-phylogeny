include { ORTHOFINDER                       } from '../../../modules/local/orthofinder'




/*
========================================================================================
    SUBWORKFLOW TO DOWNLOAD EXPRESSIONATLAS ACCESSIONS AND DATASETS
========================================================================================
*/

workflow SEQUENCE_PHYLOGENY {

    take:
    ch_extracted_sequences

    main:

    ORTHOFINDER(
        ch_extracted_sequences.map{ meta, file -> file }.toSortedList(),
        []
    )




}
