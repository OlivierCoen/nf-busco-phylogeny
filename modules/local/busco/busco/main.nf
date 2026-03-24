process BUSCO_BUSCO {

    tag "${meta.id}"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['apptainer', 'singularity'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/c6/c607f319867d96a38c8502f751458aa78bbd18fe4c7c4fa6b9d8350e6ba11ebe/data'
        : 'community.wave.seqera.io/library/busco_sepp:f2dbc18a2f7a5b64'}"

    input:
    tuple val(meta), path(fasta)
    val mode
    val lineage
    path busco_lineages_path
    path config_file

    output:
    tuple val(meta), path("single_copy_proteins.faa"),                                       emit: single_copy_proteins, optional: true
    tuple val(meta), path("${prefix}_full_table.tsv"),                                       emit: full_table, optional: true
    path("short_summary/${prefix}.busco.txt"),                                               topic: mqc_busco_short_summaries_txt, optional: true
    tuple val("${task.process}"), val('busco'), eval('busco --version | sed "s/^BUSCO //"'), topic: versions


    script:
    if (mode !in ['genome', 'proteins', 'transcriptome']) {
        error("Mode must be one of 'genome', 'proteins', or 'transcriptome'.")
    }
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"

    def is_compressed = fasta.getExtension() == "gz" ? true : false
    def fasta_name = is_compressed ? fasta.getBaseName() : fasta

    def busco_config = config_file ? "--config ${config_file}" : ''
    def busco_lineage = lineage in ['auto', 'auto_prok', 'auto_euk']
        ? lineage.replaceFirst('auto', '--auto-lineage').replaceAll('_', '-')
        : "--lineage_dataset ${lineage}"
    def busco_lineage_dir = busco_lineages_path ? "--download_path ${busco_lineages_path}" : ''
    def intermediate_files = [
        './*-busco/*/auto_lineage',
        './*-busco/*/**/{miniprot,hmmer,.bbtools}_output',
        './*-busco/*/prodigal_output/predicted_genes/tmp/',
    ]
    def clean_cmd = "rm -fr ${intermediate_files.join(' ')}"
    """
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

    if [ "${is_compressed}" == "true" ]; then
        gzip -cdk ${fasta} > ${fasta_name}
    fi

    busco \\
        --cpu ${task.cpus} \\
        --in ${fasta_name} \\
        --out ${prefix}-busco \\
        --mode ${mode} \\
        ${busco_lineage} \\
        ${busco_lineage_dir} \\
        ${busco_config} \\
        ${args}

    # find and remove broken symlinks from the cleanup
    find . -xtype l -delete
    ${clean_cmd}

    # Move files to avoid staging/publishing issues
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
        mv ${prefix}-busco/run_${lineage}/full_table.tsv ${prefix}_full_table.tsv
    fi
    """
}
