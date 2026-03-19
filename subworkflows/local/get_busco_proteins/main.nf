include { BUSCO_DOWNLOAD as DOWNLOAD_BUSCO_PROTEINS     } from '../../../modules/local/busco/download'
include { BUSCO_BUSCO as BUSCO                          } from '../../../modules/local/busco/busco'

/*
========================================================================================
    SUBWORKFLOW TO DOWNLOAD EXPRESSIONATLAS ACCESSIONS AND DATASETS
========================================================================================
*/

workflow GET_BUSCO_PROTEINS {

    take:
    ch_proteome
    busco_lineage

    main:

    DOWNLOAD_BUSCO_PROTEINS( busco_lineage )
    ch_download_proteins = DOWNLOAD_BUSCO_PROTEINS.out.downloads

    BUSCO(
        ch_proteome,
        'proteins',
        busco_lineage,
        ch_download_proteins.collect(),
        []
    )

    emit:
    single_copy_proteins = BUSCO.out.single_copy_proteins


}
