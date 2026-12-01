// Read the cohort and analysis manifests and emit one analysis tuple per analysis row.
// Row-level rules live in the manifest schemas; this adds the analysis-to-cohort join and the rules a schema
// cannot express. It runs no tasks, so it emits no versions.

include { samplesheetToList                } from 'plugin/nf-schema'
include { validateUniqueSamplesheetHeaders } from './manifest_contracts'
include { validateRelationalInput          } from './resolve_input'

workflow VALIDATE_GWAS_INPUT {
    take:
    cohort_manifest   // string: path to the cohort manifest
    analysis_manifest // string: path to the analysis manifest

    main:
    def cohort_schema = "${projectDir}/assets/schema_cohort_manifest.json"
    def analysis_schema = "${projectDir}/assets/schema_analysis_manifest.json"
    validateUniqueSamplesheetHeaders(cohort_manifest, 'Cohort manifest')
    validateUniqueSamplesheetHeaders(analysis_manifest, 'Analysis manifest')

    def validated = validateRelationalInput(
        samplesheetToList(cohort_manifest, cohort_schema),
        samplesheetToList(analysis_manifest, analysis_schema),
        cohort_manifest,
        analysis_manifest,
        cohort_schema,
        analysis_schema,
    )

    emit:
    analyses = channel.fromList(validated.analyses) // channel: [ val(meta), [ path(genotype_file), ... ], path(phenotype), path(quant_covariates), path(cat_covariates) ]
}
