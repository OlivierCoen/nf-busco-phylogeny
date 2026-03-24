process ORTHOFINDER {

    label 'process_high'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/orthofinder:3.1.3--hdfd78af_0':
        'biocontainers/orthofinder:3.1.3--hdfd78af_0' }"

    input:
    path(fastas, stageAs: 'input/')
    path(prior_run)

    output:
    path("$prefix")                     , emit: orthofinder
    path("$prefix/WorkingDirectory")    , emit: working
    tuple val("${task.process}"), val('orthofinder'), eval("NO_COLOR=1 orthofinder --version | cut -d 'v' -f2 | perl -pe 's/\\e\\[[0-9;]*m//g'"), topic: versions

    script:
    def args   = task.ext.args   ?: ''
    prefix = task.ext.prefix ?: "all_sequences"
    def include_command = prior_run   ? "-b $prior_run" : ''

    """
    orthofinder \\
        -t $task.cpus \\
        -a $task.cpus \\
        -f input \\
        -n $prefix \\
        $include_command \\
        $args

    if [ -e input/OrthoFinder/Results_$prefix ]; then
        mv input/OrthoFinder/Results_$prefix $prefix
    fi

    if [ -e ${prior_run}/OrthoFinder/Results_$prefix ]; then
        mv ${prior_run}/OrthoFinder/Results_$prefix $prefix
    fi
    """
}
