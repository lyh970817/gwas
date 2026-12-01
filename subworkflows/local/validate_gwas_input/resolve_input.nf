include { getSamplesheetPositionalColumns } from './manifest_contracts'
include { resolveAnalyses                 } from './resolve_analyses'
include { resolveCohorts                  } from './resolve_cohorts'

// Join each analysis row to its cohort and build the analysis tuple consumed by GWAS.
def validateRelationalInput(cohort_rows, analysis_rows, cohort_manifest, analysis_manifest, cohort_schema, analysis_schema) {
    def errors = []
    def cohorts_by_id = resolveCohorts(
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
        cohorts_by_id,
        errors,
    )
    if (errors) {
        error("[nf-core/gwas] ERROR: Validation of linked manifests failed!\n\n${errors.join('\n')}\n")
    }
    return [analyses: analyses]
}
