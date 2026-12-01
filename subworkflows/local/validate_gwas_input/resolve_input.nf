include { getSamplesheetPositionalColumns } from './manifest_contracts'
include { resolveAnalyses                 } from './resolve_analyses'
include { resolveCohorts                  } from './resolve_cohorts'

// Validate the lists as a linked contract and construct the canonical tuple consumed by GWAS.
def validateRelationalInput(cohort_rows, analysis_rows, cohort_manifest, analysis_manifest, cohort_schema, analysis_schema) {
    def errors = []

    def cohorts = resolveCohorts(
        cohort_rows,
        getSamplesheetPositionalColumns(cohort_schema),
        cohort_manifest,
        errors,
    )
    def analyses = resolveAnalyses(
        analysis_rows,
        getSamplesheetPositionalColumns(analysis_schema),
        analysis_manifest,
        cohort_manifest,
        cohorts.cohorts_by_id,
        errors,
    )
    if (errors) {
        error("[nf-core/gwas] ERROR: Validation of linked manifests failed!\n\n${errors.join('\n')}\n")
    }

    return [
        analyses: analyses.analyses,
    ]
}
