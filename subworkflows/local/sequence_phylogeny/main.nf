nextflow.enable.types = true

include { ORTHOFINDER                       } from '../../../modules/local/orthofinder'

/*
========================================================================================
    SUBWORKFLOW TO BUILD PHYLOGENY
========================================================================================
*/

record Samplesheet {
    id: String
    fasta: Path
    single_copy_proteins: Path
    full_table: Path
    single_copy_proteins_fasta: Path
}

workflow SEQUENCE_PHYLOGENY {

    take:
    ch_main

    main:

    ORTHOFINDER(
        ch_extracted_sequences.map{ meta, file -> file }.toSortedList(),
        []
    )




}
