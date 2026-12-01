// Manifest rules that the JSON schemas in assets/ cannot express.

def getGenotypeGroups() {
    return [
        plink2: ['pgen', 'psam', 'pvar'],
        plink1: ['bed', 'bim', 'fam'],
    ]
}

// samplesheetToList returns the non-meta columns positionally, in schema property order.
def getSamplesheetPositionalColumns(schema) {
    def properties = new groovy.json.JsonSlurper().parseText(file(schema).text).items.properties
    return properties.findAll { _column, definition -> !definition.containsKey('meta') }.keySet().toList()
}

// nf-schema reads each row into a map, so a repeated header column silently keeps only one of its values.
def validateUniqueSamplesheetHeaders(samplesheet, role) {
    def header = file(samplesheet).splitCsv(limit: 1, strip: true, quote: '"').find() ?: []
    def repeated = header.countBy { column -> column }.findAll { _column, count -> count > 1 }.keySet().toList()

    if (repeated) {
        error("[nf-core/gwas] ERROR: ${role} '${samplesheet}' header row 1 repeats column${repeated.size() > 1 ? 's' : ''} ${repeated.collect { name -> "'${name}'" }.join(', ')}.\n")
    }
}

// nf-schema represents an absent positional cell as an empty list; legal falsey values such as zero remain.
def normaliseCellValue(value) {
    if (value == null || (value instanceof Collection && value.isEmpty())) {
        return null
    }
    return value.toString().trim() ? value : null
}

// The schema guarantees exactly one complete group per row.
def getGenotypeFormat(cells) {
    return getGenotypeGroups().find { _name, columns -> cells[columns.first()] }?.key
}

// Genotype consumers address a fileset by one prefix, so the members of a group must share one basename stem.
def validateGenotypeBasenameStem(genotype_format, cells, reject) {
    def columns = getGenotypeGroups()[genotype_format]
    def stems = columns.collectEntries { column -> [(column): file(cells[column].toString()).baseName] }
    if (stems.values().toList().unique().size() > 1) {
        reject.call(
            columns,
            "genotype group '${genotype_format}' members do not share one basename stem (${columns.collect { column -> "${column}='${stems[column]}'" }.join(', ')}); name them <stem>.${columns.join(', <stem>.')}",
        )
    }
}

// The schema requires both values on a binary trait; it cannot compare them.
def validateCaseControlValues(meta, reject) {
    def case_value = normaliseCellValue(meta.case_value)
    def control_value = normaliseCellValue(meta.control_value)
    if (case_value != null && control_value != null && case_value.toString() == control_value.toString()) {
        reject.call(['case_value', 'control_value'], 'binary case_value and control_value must be distinct source codes')
    }
}
