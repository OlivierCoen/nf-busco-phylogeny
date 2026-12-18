#!/usr/bin/env nextflow
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    nf-busco-phylogeny
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Github : https://github.com/OlivierCoen/nf-busco-phylogeny
----------------------------------------------------------------------------------------
*/

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT FUNCTIONS / MODULES / SUBWORKFLOWS / WORKFLOWS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { BUSCO_PHYLOGENY         } from './workflows/buscophylogeny'
include { PIPELINE_INITIALISATION } from './subworkflows/local/utils_nfcore_busco_phylogeny_pipeline'
include { PIPELINE_COMPLETION     } from './subworkflows/local/utils_nfcore_busco_phylogeny_pipeline'
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    NAMED WORKFLOWS FOR PIPELINE
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

//
// WORKFLOW: Run main analysis pipeline depending on type of input
//
workflow NF_BUSCO_PHYLOGENY {

    take:
    samplesheet // channel: samplesheet read in from --input

    main:

    //
    // WORKFLOW: Run pipeline
    //
    
    BUSCO_PHYLOGENY (
        samplesheet,
        params.multiqc_config,
        params.multiqc_logo,
        params.multiqc_methods_description,
        params.outdir,
    )
    emit:
    multiqc_report = BUSCO_PHYLOGENY.out.multiqc_report // channel: /path/to/multiqc_report.html
}
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

workflow {

    main:
    //
    // SUBWORKFLOW: Run initialisation tasks
    //
    PIPELINE_INITIALISATION (
        params.version,
        params.validate_params,
        params.monochrome_logs,
        args,
        params.outdir,
        params.input,
        params.folder,
        params.help,
        params.help_full,
        params.show_hidden
    )

    //
    // WORKFLOW: Run main workflow
    //
    NF_BUSCO_PHYLOGENY (
        PIPELINE_INITIALISATION.out.samplesheet
    )
    //
    // SUBWORKFLOW: Run completion tasks
    //
    PIPELINE_COMPLETION (
        params.email,
        params.email_on_fail,
        params.plaintext_email,
        params.outdir,
        params.monochrome_logs,
        NF_BUSCO_PHYLOGENY.out.multiqc_report
    )
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/


output {

    results {
        path { rec ->
            rec.final_annotation >> "${rec.id}/${rec.id}.annotation.gff3"
            rec.proteome         >> "${rec.id}/${rec.id}.proteome.faa"
            rec.masked_genome    >> "${rec.id}/${rec.id}.masked_genome.fna"
            rec.multiqc_report   >> "${rec.id}/${rec.id}.multiqc_report.html"

            rec.structural_annotation    >> "${rec.id}/structural_annotations/final/"
            rec.intermediate_annotations >> "${rec.id}/structural_annotations/partially_cleaned/"
            rec.alternative_annotations  >> "${rec.id}/structural_annotations/alternative/"


            rec.eggnogmapper_output   >> "${rec.id}/functional_annotations/eggnog_mapper/"
            rec.interproscan_output   >> "${rec.id}/functional_annotations/interproscan/"
            rec.functional_annotation >> "${rec.id}/functional_annotations/"

            rec.genome_stats                >> "${rec.id}/quality_controls/"
            rec.structural_annotation_stats >> "${rec.id}/quality_controls/${rec.id}.structural_annotation_stats.yaml"
            rec.functional_annotation_stats >> "${rec.id}/quality_controls/${rec.id}.functional_annotation_stats.yaml"
            rec.omark                       >> "${rec.id}/quality_controls/"
        }
    }

    additional_results {
        path { tool_name, id, files ->
            files >> "${id}/${tool_name}/"
        }
    }

    logs {
        path { tool_name, id, files ->
            files >> "${id}/${tool_name}/"
        }
    }

}

