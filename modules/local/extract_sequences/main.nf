process EXTRACT_SEQUENCES{
    tag "${meta.id}"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/d2/d263d31424ef73c4bbc8dd5379a8942d482e6f6ac4a36692ce22ee3b3573983a/data' :
        'community.wave.seqera.io/library/biopython_pandas:9f044b03016e1761' }"

    input:
    tuple val(meta), path(fasta)
    path valid_busco_full_table

    output:
    tuple val(meta), path("out/${prefix}.fa"),                                                                         emit: fasta
    tuple val("${task.process}"), val('pandas'),    eval('python3 -c "import pandas; print(pandas.__version__)"'), topic: versions
    tuple val("${task.process}"), val('biopython'), eval('python3 -c "import Bio; print(Bio.__version__)"'),       topic: versions

    script:
    def args   = task.ext.args   ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"
    def is_compressed = fasta.getExtension() == "gz" ? true : false
    def fasta_name = is_compressed ? fasta.getBaseName() : fasta
    """
    if [ "${is_compressed}" == "true" ]; then
        gzip -cdk ${fasta} > ${fasta_name}
    fi

    mkdir -p out

    extract_sequences.py \\
        --fasta ${fasta_name} \\
        --valid-busco-full-table ${valid_busco_full_table} \\
        --out out/${prefix}.fa
    """
}
