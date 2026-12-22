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
    ch_input: Channel<Samplesheet>

    main:

    // -----------------------------------------------
    // CLEAN FASTA FILES AND DETERMINE SEQUENCE TYPE
    // -----------------------------------------------

    ch_fasta_prep = FASTA_PREPARATION( ch_input )

    ch_prepared_fasta = ch_fasta_prep.prepared

    // -----------------------------------------------
    // DOWNLOAD BUSCO DATASET (ONCE FOR ALL FASTA FILES) AND RUN BUSCO ON EACH GENOME / PROTEOME
    // -----------------------------------------------
    
    ch_busco_out = BUSCO(
        ch_prepared_fasta,
        params.busco_lineage
    )

    ch_busco_results = ch_busco_out.results

    // -----------------------------------------------
    // EXTRACT SINGLE COPY SEQUENCES FROM EACH FASTA
    // -----------------------------------------------

    ch_single_copy_sequences_out = EXTRACT_SINGLE_COPY_SEQUENCES(
        ch_prepared_fasta,
        ch_busco_results,
        params.min_presence_threshold
    )

    // -----------------------------------------------
    // BUILD PHYLOGENY
    // -----------------------------------------------

    ch_phylogeny = SEQUENCE_PHYLOGENY(
        ch_single_copy_sequences_out.concatenated_sequences,
        params.aligner,
        params.skip_alignment_trimming,
        params.tree_builder
    )
    
    // -----------------------------------------------
    // MULTIQC
    // -----------------------------------------------

    ch_report = REPORTING(
        ch_fasta_prep.stats,
        ch_busco_out.short_summary,
        ch_single_copy_sequences_out.busco_frac_presence_distrib,
        params.multiqc_config,
        params.multiqc_logo,
        params.multiqc_methods_description,
        params.outdir
    )

    emit:
    busco_results       = ch_busco_results.map { rec -> rec.subMap(['id', 'full_table']) }
    busco_short_summary = ch_busco_out.short_summary
    phylogeny           = ch_phylogeny
    multiqc_report      = ch_report

}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
