process AMAS_CONCAT {

    tag "${meta.id}"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/53/5359419994a581120d222bcc1817a11388d24ea91e0218c0eec0b82d0a3396f9/data'
        : 'community.wave.seqera.io/library/amas:1.0--1c161158ce5ca9f5'}"
            
    input:
    tuple val(meta), path(alignments, stageAs: "?/*")
    val input_format
    val data_type

    output:
    tuple val(meta), path("*.concatenated.fasta"),  emit: fasta,  optional: true
    tuple val(meta), path("*.concatenated.phylip"), emit: phylip, optional: true
    tuple val(meta), path("*.concatenated.nexus"),  emit: nexus,  optional: true
    // No version subcommand availablefor AMAS.py
    tuple val("${task.process}"), val('AMAS'), val('1.0'), topic: versions, emit: versions_amas
    
    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def outputExtension = input_format.tokenize('.')[0]
    """
    AMAS.py concat \\
        ${args} \\
        --in-files ${alignments} \\
        --in-format ${input_format} \\
        --data-type ${data_type} \\
        --concat-part ${prefix}.partitions.txt \\
        --concat-out ${prefix}.concatenated.${outputExtension} \\
        --cores ${task.cpus}
    """
}
