nextflow.enable.types = true

process BUSCO_BUSCO {

    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
            ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/54/541932735559672d1f3e588126b044b579d484f98cc70b4903234801b45af193/data'
            : 'community.wave.seqera.io/library/busco_gzip:6a1dc614c447962e'}"
    // Note: one test had to be disabled when switching to Busco 6.0.0, cf https://github.com/nf-core/modules/pull/8781/files
    // Try to restore it when upgrading Busco to a later version

    input:
        record(
            id: String,
            fasta: Path,
            lineage: String,
            download_path: Path,
        )
        mode: String

    stage:
        stageAs fasta, 'tmp_input/*'

    output:
        record(
            id: id,
            full_table: file("${prefix}.full_table.tsv")
        )

    topic:
        tuple(id, files("short_summary/*.busco.txt"))                                  >> 'busco_multiqc'
        tuple('busco', id, file("*-busco.batch_summary.txt"))                          >> 'additional_results'
        tuple('busco', id, file('*-busco.log'))                                        >> 'logs'
        tuple("${task.process}", 'busco', eval('busco --version | sed "s/^BUSCO //"')) >> 'versions'

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "$id"
    def intermediate_files = [
        './*-busco/*/auto_lineage',
        './*-busco/*/**/{miniprot,hmmer,.bbtools}_output',
        './*-busco/*/prodigal_output/predicted_genes/tmp/',
    ]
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
            cp -P "\$FASTA" .
        fi
    done
    cd ..

    busco \\
        --cpu ${task.cpus} \\
        --in "\$INPUT_SEQS" \\
        --out ${prefix}-busco \\
        --mode ${mode} \\
        $busco_lineage_arg \\
        --download_path $download_path \\
        ${args}

    # clean up
    rm -rf "\$INPUT_SEQS"
    rm -fr ${intermediate_files.join(' ')}

    # Move files to avoid staging/publishing issues
    mv ${prefix}-busco/batch_summary.txt ${prefix}-busco.batch_summary.txt
    
    mkdir short_summary
    mv ${prefix}-busco/short_summary.*.txt short_summary/${prefix}.busco.txt || echo "Short summary was not available: No genes were found."

    # putting all single copy proteins in one file
    single_copy_sequence_folder="${prefix}-busco/run_${lineage}/busco_sequences/single_copy_busco_sequences"
    if [ -d \$single_copy_sequence_folder ]; then
        cat \${single_copy_sequence_folder}/*.faa > single_copy_proteins.faa
    else
        echo "No single copy proteins found"
    fi

    # renaming full_table
    if [ -f ${prefix}-busco/run_${lineage}/full_table.tsv ]; then
        mv ${prefix}-busco/run_${lineage}/full_table.tsv ${prefix}.full_table.tsv
    fi

    mv ${prefix}-busco/logs/busco.log ${prefix}-busco.log

    if grep 'Run failed; check logs' ${prefix}-busco.batch_summary.txt > /dev/null
    then
        echo "Busco run failed"
        exit 1
    fi
    """
}
