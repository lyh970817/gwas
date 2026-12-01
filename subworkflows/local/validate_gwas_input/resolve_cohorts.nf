include { getGenotypeFormat ; getGenotypeGroups ; normaliseCellValue ; validateGenotypeBasenameStem } from './manifest_contracts'

def resolveCohorts(cohort_rows, cohort_columns, cohort_manifest, errors) {
    def cohorts_by_id = [:]
    cohort_rows.eachWithIndex { row, index ->
        def line = index + 2
        def cohort_meta = row[0]
        def cells = [cohort_columns, row[1..-1]].transpose().collectEntries()
        def reject = { fields, message ->
            def named = fields instanceof List ? fields : [fields]
            def label = named.size() > 1
                ? "fields ${named.collect { name -> "'${name}'" }.join(', ')}"
                : "field '${named.first()}'"
            errors << "  - ${cohort_manifest} row ${line} (cohort_id '${cohort_meta.cohort}'), ${label}: ${message}"
        }

        def genotype_format = getGenotypeFormat(cells)
        validateGenotypeBasenameStem(genotype_format, cells, reject)

        cohorts_by_id[cohort_meta.cohort] = [
            meta: cohort_meta,
            genotype_format: genotype_format,
            genotype_files: getGenotypeGroups()[genotype_format].collect { column -> cells[column] },
            genotype_view_id: normaliseCellValue(cells.genotype_view_id)?.toString(),
        ]
    }
    return cohorts_by_id
}
