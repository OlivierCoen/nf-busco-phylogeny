nextflow.enable.types = true

process GET_SINGLE_COPY_BUSCO_PROTEINS {

    label 'process_high'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/34/34e3d0b75e02d6720bc18fed7bc98c3e7adbb11efe1ad67f21b7d44b8a3e9747/data':
        'community.wave.seqera.io/library/pandas_python:bd455598328e4f8d' }"

    input:
        full_tables: List<Path>
        min_presence_threshold: Number?

    stage:
        stageAs full_tables, '?/*'

    output:
        filtered_list = file("filtered_single_copy_proteins.txt")
        distribution  = file("busco_fraction_presence_distribution.tsv")

    topic:
        tuple("${task.process}", 'python', eval("python3 --version | sed 's/Python //'"))                 >> 'versions'
        tuple("${task.process}", 'pandas', eval('python3 -c "import pandas; print(pandas.__version__)"')) >> 'versions'

    script:
    def min_presence_threshold_arg = min_presence_threshold ? "--presence-threshold $min_presence_threshold" : ""
    """
    get_single_copy_busco_proteins.py \\
        --full-tables ${full_tables.join(' ')} \\
        $min_presence_threshold_arg
    """

}
