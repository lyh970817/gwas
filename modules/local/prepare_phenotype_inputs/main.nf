process PREPARE_PHENOTYPE_INPUTS {
    tag "${meta.id}"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/18/1841daa69f98a0b0ffcb8f545070c8350a75febb167202136eab0990131d31c0/data'
        : 'community.wave.seqera.io/library/python:3.14.5--dc8358b3c5eeb927'}"

    input:
    // Staged under `input/`: an output named like an input (`x.pheno`) would otherwise be written through the
    // staged symlink onto the user's file.
    tuple val(meta), path(phenotype, stageAs: 'input/*'), path(quant_covariates, stageAs: 'input/*'), path(cat_covariates, stageAs: 'input/*')

    output:
    tuple val(meta), path("${prefix}.pheno"), emit: phenotype
    tuple val(meta), path("${prefix}.qcovar"), emit: quant_covariates, optional: true
    tuple val(meta), path("${prefix}.catcovar"), emit: cat_covariates, optional: true
    tuple val(meta), path("${prefix}.covar"), emit: covariates, optional: true
    // Written by the template: an `eval` output requires a Bash script.
    path "versions.yml", emit: versions, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    // JSON string literals, which are also valid Python, for the template.
    prefix = task.ext.prefix ?: "${meta.id}"
    phenotype_literal = groovy.json.JsonOutput.toJson(phenotype.toString())
    quant_covariates_literal = groovy.json.JsonOutput.toJson(quant_covariates ? quant_covariates.toString() : '')
    cat_covariates_literal = groovy.json.JsonOutput.toJson(cat_covariates ? cat_covariates.toString() : '')
    phenotype_column_literal = groovy.json.JsonOutput.toJson(meta.phenotype_column.toString())
    trait_type_literal = groovy.json.JsonOutput.toJson(meta.is_binary ? 'binary' : 'quantitative')
    case_value_literal = groovy.json.JsonOutput.toJson((meta.case_value ?: '').toString())
    control_value_literal = groovy.json.JsonOutput.toJson((meta.control_value ?: '').toString())
    prefix_literal = groovy.json.JsonOutput.toJson(prefix.toString())
    analysis_id_literal = groovy.json.JsonOutput.toJson(meta.id.toString())
    task_process_literal = groovy.json.JsonOutput.toJson(task.process.toString())
    template('prepare_phenotype_inputs.py')

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    def quant_covariates_stub = quant_covariates
        ? """
    touch "${prefix}.qcovar"
    """
        : ''
    def cat_covariates_stub = cat_covariates
        ? """
    touch "${prefix}.catcovar"
    """
        : ''
    def merged_covariates_stub = quant_covariates || cat_covariates ? """touch "${prefix}.covar"\n""" : ''
    """
    printf 'FID\\tIID\\tPHENO\\n' > "${prefix}.pheno"
    ${quant_covariates_stub}
    ${cat_covariates_stub}
    ${merged_covariates_stub}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        python: \$(python3 --version | sed 's/^Python //')
    END_VERSIONS
    """
}
