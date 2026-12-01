process PREPARE_GENOTYPE_SOURCE {
    tag "${meta.id}"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/18/1841daa69f98a0b0ffcb8f545070c8350a75febb167202136eab0990131d31c0/data'
        : 'community.wave.seqera.io/library/python:3.14.5--dc8358b3c5eeb927'}"

    input:
    // Staged under `source/` so that no output can be written through a staged symlink onto an input.
    tuple val(meta), path(genotype_files, stageAs: 'source/*')

    output:
    // One row per member, in input order: role, basename, byte size, SHA-256.
    tuple val(meta), path("${prefix}.genotype_source.tsv"), emit: source_members
    // One SHA-256 over the role and digest columns, so it does not depend on the file names.
    tuple val(meta), path("${prefix}.genotype_source.sha256"), emit: source_identity
    // Written by the template: an `eval` output requires a Bash script.
    path 'versions.yml', emit: versions, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    prefix = task.ext.prefix ?: "${meta.id}"
    // JSON-encoded twice: the template decodes it with `json.loads`.
    members_literal = groovy.json.JsonOutput.toJson(groovy.json.JsonOutput.toJson((genotype_files instanceof List ? genotype_files : [genotype_files]).collect { member -> member.toString() }))
    prefix_literal = groovy.json.JsonOutput.toJson(prefix.toString())
    task_process_literal = groovy.json.JsonOutput.toJson(task.process.toString())
    template('prepare_genotype_source.py')

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    printf 'bed\\tstub.bed\\t0\\t%064d\\n' 0 > "${prefix}.genotype_source.tsv"
    printf '%064d\\n' 0 > "${prefix}.genotype_source.sha256"
    printf '"%s":\\n    python: %s\\n' \\
        '${task.process}' \\
        "\$(python3 --version | sed 's/^Python //')" \\
        > versions.yml
    """
}
