nextflow.enable.types = true

include { BUSCO_DOWNLOAD             } from '../../../modules/local/busco/download'
include { BUSCO_BUSCO as RUN_BUSCO   } from '../../../modules/local/busco/busco'

/*
========================================================================================
    SUBWORKFLOW TO DOWNLOAD BUSCO DATASET AND RUN BUSCO ON FASTA FILES
========================================================================================
*/

record Samplesheet {
    id: String
    fasta: Path
}

workflow BUSCO {

    take:
    ch_main: Channel<Samplesheet>
    busco_lineage: String

    main:

    ch_downloaded_dataset = BUSCO_DOWNLOAD( busco_lineage )

    ch_busco_input = ch_main.combine(ch_downloaded_dataset).view()

    def mode = "proteins"
    ch_busco_out = RUN_BUSCO(
        ch_busco_input,
        mode
    )

    emit:
    ch_busco_out

}
