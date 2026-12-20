nextflow.enable.types = true

process CONCAT_SEQUENCES {
    tag "$id"
    label 'process_single'

    input:
    record(id: String, fasta_files: List<Path>)

    stage:
        stageAs fasta_files, '?/*'

    output:
        record(
            id: id,
            fasta: file("*.faa")
        )

    script:
    def prefix = task.ext.prefix ?: "$id"
    """
    cat ${fasta_files.join(' ')} > ${prefix}.faa
    """
}
