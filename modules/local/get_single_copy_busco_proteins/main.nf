process GET_SINGLE_COPY_BUSCO_PROTEINS {

    label 'process_high'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/34/34e3d0b75e02d6720bc18fed7bc98c3e7adbb11efe1ad67f21b7d44b8a3e9747/data':
        'community.wave.seqera.io/library/pandas_python:bd455598328e4f8d' }"

    input:
    path(full_tables)
    val(min_presence_threshold)

    output:
    path("filtered_tables.tsv"),                                                                                emit: table
    tuple val("${task.process}"), val('python'), eval("python3 --version | sed 's/Python //'"),                 topic: versions
    tuple val("${task.process}"), val('pandas'), eval('python3 -c "import pandas; print(pandas.__version__)"'), topic: versions

    script:
    """
    get_single_copy_busco_proteins.py \\
        --full-tables $full_tables \\
        --presence-threshold $min_presence_threshold
    """

}
