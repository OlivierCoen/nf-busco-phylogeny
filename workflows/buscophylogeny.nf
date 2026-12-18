nextflow.enable.types = true

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT MODULES / SUBWORKFLOWS / FUNCTIONS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { FASTA_PREPARATION                     } from '../subworkflows/local/fasta_preparation'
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
    // CLEAN FASTA FILES AND DETERMINE SEQUENCE TYPE
    // -----------------------------------------------

    ch_fasta_prep = FASTA_PREPARATION( ch_main )

    ch_main = ch_fasta_prep.prepared

    // -----------------------------------------------
    // DOWNLOAD BUSCO DATASET (ONCE FOR ALL FASTA FILES) AND RUN BUSCO ON EACH GENOME / PROTEOME
    // -----------------------------------------------
    
    ch_busco_out = BUSCO(
        ch_main,
        params.busco_lineage
    )

    // -----------------------------------------------
    // EXTRACT SINGLE COPY SEQUENCES FROM EACH FASTA
    // -----------------------------------------------

    ch_extracted_filtered_single_copy_sequences = EXTRACT_SINGLE_COPY_SEQUENCES(
        ch_main,
        ch_busco_out,
        params.min_presence_threshold
    )

    ch_main = ch_main.join(ch_extracted_filtered_single_copy_sequences.results, by :'id')

    // -----------------------------------------------
    // BUILD PHYLOGENY
    // -----------------------------------------------

    ch_phylogeny = SEQUENCE_PHYLOGENY(
        ch_main
    )

    // -----------------------------------------------
    // MULTIQC
    // -----------------------------------------------

    ch_report = REPORTING(
        params.multiqc_config,
        params.multiqc_logo,
        params.multiqc_methods_description,
        params.outdir
    )

    emit:
    results = ch_main
    filtered_table = ch_extracted_filtered_single_copy_sequences.filtered_table
    phylogeny = ch_phylogeny
    multiqc_report = ch_report.toList() // channel: /path/to/multiqc_report.html

}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
