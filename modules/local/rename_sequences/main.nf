nextflow.enable.types = true

process RENAME_SEQUENCES {
    tag "$id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/48/48aca9e13883f7726cf3450f3871fc24d05f2c4b96ec581fd51f212a7ea3b655/data'
        : 'community.wave.seqera.io/library/biopython:1.86--8226dfbd8a9def1a'}"

    input:
        record(
            id: String,  
            fasta_files: List<Path>
        )

    output:
        record(
            id: id,
            renamed_fasta_files: files("renamed/*.faa")
        )

    topic:
        tuple("${task.process}", 'biopython', eval('python3 -c "import Bio; print(Bio.__version__)"')) >> 'versions'

    script:
    """
    mkdir renamed
    rename_sequences.py \\
        --fastas ${fasta_files.join(' ')} \\
        --new-id ${id} \\
        --outdir renamed
    """
}
