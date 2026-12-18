nextflow.enable.types = true

include { BUSCO_DOWNLOAD                       } from '../../../modules/local/busco/download'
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

    ch_downloaded_dataset = BUSCO_DOWNLOAD( busco_lineage )

    

    // -----------------------------------------------
    // RUN BUSCO ON EACH FASTA FILE
    // -----------------------------------------------
    
    ch_busco_input = ch_main
                        .combine(ch_downloaded_dataset)
                        .map { rec1, rec2 -> rec1 + rec2 }
                        .map { rec -> record(
                            id: rec.id,
                            fasta: rec.fasta,
                            mode: rec.mode,
                            lineage: rec.busco_lineage,
                            download_path: rec.busco_download_path
                        )}

    ch_busco_out = RUN_BUSCO( ch_busco_input )


    emit:
    ch_busco_out

}
