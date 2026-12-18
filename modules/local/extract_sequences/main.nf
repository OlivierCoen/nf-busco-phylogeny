nextflow.enable.types = true

process EXTRACT_SEQUENCES{
    tag "$id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/d2/d263d31424ef73c4bbc8dd5379a8942d482e6f6ac4a36692ce22ee3b3573983a/data' :
        'community.wave.seqera.io/library/biopython_pandas:9f044b03016e1761' }"

    input:
        record(id: String, fasta: Path)
        valid_busco_full_table: Path

    output:
        record(
            id: id,
            fasta: file("out/*.fa")
        )

    topic:
        tuple("${task.process}", 'pandas',    eval('python3 -c "import pandas; print(pandas.__version__)"')) >> 'versions'
        tuple("${task.process}", 'biopython', eval('python3 -c "import Bio; print(Bio.__version__)"'))       >> 'versions'

    script:
    def args   = task.ext.args   ?: ''
    def prefix = task.ext.prefix ?: "$id"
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
