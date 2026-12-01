include { getAnalysisSettings ; validateTraitColumns } from './manifest_contracts'

def resolveAnalyses(analysis_rows, analysis_columns, analysis_manifest, cohort_manifest, cohorts_by_id, errors) {
    def analyses_by_id = [:]
    def line_by_analysis_id = [:]
    def validated_analyses = []
    analysis_rows.eachWithIndex { row, index ->
        def line = index + 2
        def analysis_meta = row[0]
        def cells = [analysis_columns, row[1..-1]].transpose().collectEntries()
        def analysis_id = analysis_meta.id
        def cohort_id = analysis_meta.cohort
        def reject = { field, message ->
            def named = field instanceof List ? field : [field]
            def label = named.size() > 1
                ? "fields ${named.collect { name -> "'${name}'" }.join(', ')}"
                : "field '${named.first()}'"
            errors << "  - ${analysis_manifest} row ${line} (analysis_id '${analysis_id}'), ${label}: ${message}"
        }

        if (line_by_analysis_id.containsKey(analysis_id)) {
            reject.call('analysis_id', "duplicate analysis_id '${analysis_id}', already declared on row ${line_by_analysis_id[analysis_id]}")
        }
        else {
            line_by_analysis_id[analysis_id] = line
        }
        def cohort = cohorts_by_id[cohort_id]
        if (!cohort) {
            reject.call('cohort_id', "undefined cohort_id '${cohort_id}', not declared in cohort manifest '${cohort_manifest}'")
        }

        def settings = getAnalysisSettings(analysis_meta)
        def is_binary = analysis_meta.trait_type == 'binary'
        validateTraitColumns(is_binary, settings, reject)

        if (cohort) {
            // The declared genotype view identity is added as a key only when the cohort declared one, and is
            // never added as a `null`.
            def resolved_meta = analysis_meta + [
                build: cohort.meta.build,
                ancestry: cohort.meta.ancestry,
                genotype_format: cohort.genotype_format,
                is_binary: is_binary,
                case_value: settings.case_value == null ? null : settings.case_value.toString(),
                control_value: settings.control_value == null ? null : settings.control_value.toString(),
            ] + (cohort.genotype_view_id ? [genotype_view_id: cohort.genotype_view_id] : [:])
            def validated = [
                resolved_meta,
                cohort.genotype_files,
                cells.phenotype,
                cells.quant_covariates,
                cells.cat_covariates,
            ]
            validated_analyses << validated
            analyses_by_id[analysis_id] = validated
        }
    }
    return [
        analyses: validated_analyses,
        analyses_by_id: analyses_by_id,
        line_by_analysis_id: line_by_analysis_id,
    ]
}
