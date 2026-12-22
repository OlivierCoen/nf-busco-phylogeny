nextflow.enable.types = true

include { BUSCO_DOWNLOAD                       } from '../../../modules/nf-core/busco/download'
include { BUSCO_BUSCO as RUN_BUSCO             } from '../../../modules/local/busco/busco'

/*
========================================================================================
    SUBWORKFLOW TO DOWNLOAD BUSCO DATASET AND RUN BUSCO ON FASTA FILES
========================================================================================
*/

record Samplesheet {
    id: String
    fasta: Path
    mode: String
}

workflow BUSCO {

    take:
    ch_main: Channel<Samplesheet>
    busco_lineage: String

    main:

    // -----------------------------------------------
    // DOWNLOAD BUSCO DATASET (SPECIFIC TO LINEAGE)
    // -----------------------------------------------

    ch_busco_download_out = BUSCO_DOWNLOAD( busco_lineage )

    ch_busco_dataset = ch_busco_download_out.download_dir

    // -----------------------------------------------
    // RUN BUSCO ON EACH FASTA FILE
    // -----------------------------------------------
    
    ch_busco_input = ch_main
                        .combine(ch_busco_dataset)
                        .map { rec, busco_dataset -> record(
                            id: rec.id,
                            fasta: rec.fasta,
                            mode: rec.mode,
                            lineage: busco_lineage,
                            download_path: busco_dataset
                        )}

    ch_busco_out = RUN_BUSCO( ch_busco_input )

    emit:
    results        = ch_busco_out.results
    short_summary  = ch_busco_out.short_summary

}
