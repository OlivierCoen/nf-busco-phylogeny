nextflow.enable.types = true

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT MODULES / SUBWORKFLOWS / FUNCTIONS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { BUSCO                                 } from '../subworkflows/local/busco'
include { EXTRACT_SINGLE_COPY_SEQUENCES         } from '../subworkflows/local/extract_single_copy_sequences'
include { SEQUENCE_PHYLOGENY                    } from '../subworkflows/local/sequence_phylogeny'
include { REPORTING                             } from '../subworkflows/local/reporting'

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

record Samplesheet {
    id: String
    fasta: Path
}

workflow BUSCO_PHYLOGENY {

    take:
    ch_main: Channel<Samplesheet>

    main:

    // -----------------------------------------------
    // DOWNLOAD BUSCO DATASET (ONCE FOR ALL FASTA FILES) AND RUN BUSCO ON EACH GENOME / PROTEOME
    // -----------------------------------------------
    
    ch_busco_out = BUSCO(
        ch_main,
        params.busco_lineage
    )

    ch_main = ch_main.join(ch_busco_out, by :'id')

    // -----------------------------------------------
    // EXTRACT SINGLE COPY SEQUENCES FROM EACH FASTA
    // -----------------------------------------------

    ch_extracted_single_copy_fasta_sequences = EXTRACT_SINGLE_COPY_SEQUENCES(
        ch_main,
        ch_full_table,
        params.min_presence_threshold
    )

    // -----------------------------------------------
    // BUILD PHYLOGENY
    // -----------------------------------------------

    ch_phylogeny = SEQUENCE_PHYLOGENY(
        ch_extracted_single_copy_fasta_sequences
    )

    // -----------------------------------------------
    // MULTIQC
    // -----------------------------------------------

    REPORTING(
        params.multiqc_config,
        params.multiqc_logo,
        params.multiqc_methods_description,
        params.outdir
    )

    emit:
    full_table = ch_full_table
    extracted_single_copy_fasta_sequences = ch_extracted_single_copy_fasta_sequences
    phylogeny = ch_phylogeny
    multiqc_report = REPORTING.out.report.toList() // channel: /path/to/multiqc_report.html

}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
