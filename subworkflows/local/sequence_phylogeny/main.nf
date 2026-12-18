nextflow.enable.types = true

include { ORTHOFINDER                       } from '../../../modules/local/orthofinder'

/*
========================================================================================
    SUBWORKFLOW TO BUILD PHYLOGENY
========================================================================================
*/

record Input {
    id: String
    fasta: Path
    single_copy_proteins: Path
    full_table: Path
    filtered_single_copy_proteins: Path
}

workflow SEQUENCE_PHYLOGENY {

    take:
    ch_main

    main:

    ORTHOFINDER(
        ch_main.map{ rec -> rec.filtered_single_copy_proteins }.toSortedList(),
        []
    )




}
