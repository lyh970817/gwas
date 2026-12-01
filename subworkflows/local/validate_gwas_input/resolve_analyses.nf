include { normaliseCellValue ; validateCaseControlValues } from './manifest_contracts'

def resolveAnalyses(analysis_rows, analysis_columns, analysis_manifest, cohort_manifest, cohorts_by_id, errors) {
    def analyses = []
    analysis_rows.eachWithIndex { row, index ->
        def line = index + 2
        def analysis_meta = row[0]
        def cells = [analysis_columns, row[1..-1]].transpose().collectEntries()
        def reject = { fields, message ->
            def named = fields instanceof List ? fields : [fields]
            def label = named.size() > 1
                ? "fields ${named.collect { name -> "'${name}'" }.join(', ')}"
                : "field '${named.first()}'"
            errors << "  - ${analysis_manifest} row ${line} (analysis_id '${analysis_meta.id}'), ${label}: ${message}"
        }

        validateCaseControlValues(analysis_meta, reject)

        def cohort = cohorts_by_id[analysis_meta.cohort]
        if (!cohort) {
            reject.call('cohort_id', "undefined cohort_id '${analysis_meta.cohort}', not declared in cohort manifest '${cohort_manifest}'")
            return
        }

        // genotype_view_id is added only when the cohort declares one.
        def case_value = normaliseCellValue(analysis_meta.case_value)
        def control_value = normaliseCellValue(analysis_meta.control_value)
        def resolved_meta = analysis_meta + [
            build: cohort.meta.build,
            ancestry: cohort.meta.ancestry,
            genotype_format: cohort.genotype_format,
            is_binary: analysis_meta.trait_type == 'binary',
            case_value: case_value == null ? null : case_value.toString(),
            control_value: control_value == null ? null : control_value.toString(),
        ] + (cohort.genotype_view_id ? [genotype_view_id: cohort.genotype_view_id] : [:])
        analyses << [
            resolved_meta,
            cohort.genotype_files,
            cells.phenotype,
            cells.quant_covariates,
            cells.cat_covariates,
        ]
    }
    return analyses
}
