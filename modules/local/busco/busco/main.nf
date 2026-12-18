nextflow.enable.types = true

process BUSCO_BUSCO {

    tag "$id"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
            ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/fd/fd93359cce52c80ad33d58e18a694f37dc8aee9ccf2530cce8c42f9ade5c1f3f/data'
            : 'community.wave.seqera.io/library/busco:6.1.0--c502c35c2ab05540' }"
    // Note: one test had to be disabled when switching to Busco 6.0.0, cf https://github.com/nf-core/modules/pull/8781/files
    // Try to restore it when upgrading Busco to a later version

    input:
        record(
            id: String,
            fasta: Path,
            mode: String,
            lineage: String,
            download_path: Path,
        )

    stage:
        stageAs fasta, 'tmp_input/*'

    output:
        record(
            id: id,
            full_table: file("*-busco/*/run_*/full_table.tsv", optional: true),
            single_copy_faa: files("*-busco/*/run_*/busco_sequences/single_copy_busco_sequences/*.faa", optional: true)
        )

    topic:
        tuple(id, files("short_summary.*.txt", optional: true))                        >> 'busco_multiqc'
        tuple('busco', id, file("*-busco.batch_summary.no_genes.txt", optional: true)) >> 'additional_results'
        tuple('busco', id, file("*-busco.log", optional: true))                        >> 'logs'
        tuple("${task.process}", 'busco', eval('busco --version | sed "s/^BUSCO //"')) >> 'versions'

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "$id"
    def intermediate_files = [
        './*-busco/*/auto_lineage',
        './*-busco/*/**/{miniprot,hmmer,.bbtools}_output',
        './*-busco/*/prodigal_output/predicted_genes/tmp/',
        './*-busco/*/tmp/',
    ]
    def clean_cmd = "rm -fr ${intermediate_files.join(' ')}"
    def bbtools_memory_preferred = task.memory * 0.25
    def bbtools_memory_minimum = 120.MB
    def bbtools_memory = bbtools_memory_preferred > bbtools_memory_minimum ? "${bbtools_memory_preferred.toGiga()}g" : "${bbtools_memory_minimum.toMega()}m"
    """
    export BUSCO_BBTOOLS_MEMORY=${bbtools_memory}
    
    # Fix Augustus for Apptainer
    ENV_AUGUSTUS=/opt/conda/etc/conda/activate.d/augustus.sh
    set +u
    if [ -z "\${AUGUSTUS_CONFIG_PATH}" ] && [ -f "\${ENV_AUGUSTUS}" ]; then
        source "\${ENV_AUGUSTUS}"
    fi
    set -u

    # If the augustus config directory is not writable, then copy to writeable area
    if [ ! -w "\${AUGUSTUS_CONFIG_PATH}" ]; then
        # Create writable tmp directory for augustus
        AUG_CONF_DIR=\$( mktemp -d -p \$PWD )
        cp -r \$AUGUSTUS_CONFIG_PATH/* \$AUG_CONF_DIR
        export AUGUSTUS_CONFIG_PATH=\$AUG_CONF_DIR
        echo "New AUGUSTUS_CONFIG_PATH=\${AUGUSTUS_CONFIG_PATH}"
    fi

    # Ensure the input is uncompressed
    INPUT_SEQS=input_seqs
    mkdir "\$INPUT_SEQS"
    cd "\$INPUT_SEQS"
    for FASTA in ../tmp_input/*; do
        if [ "\${FASTA##*.}" == 'gz' ]; then
            gzip -cdf "\$FASTA" > \$( basename "\$FASTA" .gz )
        else
            ln -s "\$FASTA" .
        fi
    done
    cd ..

    busco \\
        --cpu ${task.cpus} \\
        --in "\$INPUT_SEQS" \\
        --out ${prefix}-busco \\
        --mode ${mode} \\
        --lineage $lineage \\
        --download_path $download_path \\
        ${args}

    # clean up
    rm -rf "\$INPUT_SEQS"
    ${clean_cmd}
    # find and remove broken symlinks from the cleanup
    find . -xtype l -delete

    # Move files to avoid staging/publishing issues
    # Split rows by status (column 2), since status rows have empty metric columns
    awk -F'\\t' -v p=${prefix}-busco.batch_summary '
        \$2 == "Run failed; check logs" { print > (p ".failed.txt"); next }
        \$2 == "No genes found" { print > (p ".no_genes.txt"); next }
        { print > (p ".txt") }
    ' ${prefix}-busco/batch_summary.txt
    mv ${prefix}-busco/*/short_summary.*.{json,txt} . || echo "Short summaries were not available: No genes were found."
    mv ${prefix}-busco/logs/busco.log ${prefix}-busco.log
    """
}
