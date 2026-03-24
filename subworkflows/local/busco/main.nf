include { BUSCO_DOWNLOAD as DOWNLOAD_BUSCO_PROTEINS     } from '../../../modules/local/busco/download'
include { BUSCO_BUSCO as RUN_BUSCO                      } from '../../../modules/local/busco/busco'

/*
========================================================================================
    SUBWORKFLOW TO DOWNLOAD EXPRESSIONATLAS ACCESSIONS AND DATASETS
========================================================================================
*/

workflow BUSCO {

    take:
    ch_proteome
    busco_lineage

    main:

    DOWNLOAD_BUSCO_PROTEINS( busco_lineage )
    ch_download_proteins = DOWNLOAD_BUSCO_PROTEINS.out.downloads

    RUN_BUSCO(
        ch_proteome,
        'proteins',
        busco_lineage,
        ch_download_proteins.collect(),
        []
    )

    emit:
    full_table           = RUN_BUSCO.out.full_table


}
