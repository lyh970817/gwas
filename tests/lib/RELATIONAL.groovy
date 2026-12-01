// Linked-manifest builders for pipeline-level tests.
//
// Fixture cells name the published nf-core/test-datasets `gwas` branch, exactly as the published manifests do.
class RELATIONAL {

    // The same location `params.pipelines_testdata_base_path` names in tests/nextflow.config. nf-test does not
    // expose config params to Groovy test code, so the manifests written here carry the URL literally.
    static final String TESTDATA = 'https://raw.githubusercontent.com/nf-core/test-datasets/gwas/results/fixtures/'

    static String cohorts(Object outputDir, String name, Closure mutate = null) {
        def header = ['cohort_id', 'genome_build', 'ancestry', 'pgen', 'psam', 'pvar', 'bed', 'bim', 'fam', 'genotype_view_id']
        def rows = [cohort('example_pgen')]
        if (mutate) {
            mutate(rows)
        }
        return materialise(outputDir, name, 'cohorts', header, rows)
    }

    static Map cohort(String cohortId) {
        def fixture = { path -> "${TESTDATA}${path}" }
        def cohorts = [
            example_pgen: [
                cohort_id: 'example_pgen',
                genome_build: 'GRCh37',
                ancestry: 'EUR',
                pgen: fixture('genotypes/example_all.pgen'),
                psam: fixture('genotypes/example_all.psam'),
                pvar: fixture('genotypes/example_all.pvar'),
                bed: '',
                bim: '',
                fam: '',
                genotype_view_id: '',
            ],
            example_bfile: [
                cohort_id: 'example_bfile',
                genome_build: 'GRCh37',
                ancestry: 'EUR',
                pgen: '',
                psam: '',
                pvar: '',
                bed: fixture('genotypes/example_all.bed'),
                bim: fixture('genotypes/example_all.bim'),
                fam: fixture('genotypes/example_all.fam'),
                genotype_view_id: '',
            ],
        ]
        if (!cohorts.containsKey(cohortId)) {
            throw new IllegalArgumentException("No shipped cohort fixture '${cohortId}'")
        }
        return new LinkedHashMap(cohorts[cohortId])
    }

    static String appendColumn(String manifestPath, String column, Object value) {
        def manifest = new File(manifestPath)
        def lines = manifest.readLines()
        manifest.text = (["${lines.first()},${column}"] + lines.tail().collect { line -> "${line},${quote(value)}" }).join('\n') + '\n'
        return manifestPath
    }

    static String retainColumns(String manifestPath, List<String> columns) {
        def manifest = new File(manifestPath)
        def rows = manifest.readLines().collect { line -> line.split(',', -1).toList() }
        def indices = columns.collect { column -> rows.first().indexOf(column) }
        manifest.text = rows.collect { row -> indices.collect { index -> row[index] }.join(',') }.join('\n') + '\n'
        return manifestPath
    }

    static String quoteHeaders(String manifestPath) {
        def manifest = new File(manifestPath)
        def lines = manifest.readLines()
        manifest.text = ([lines.first().split(',', -1).collect { column -> quote(column) }.join(',')] + lines.tail()).join('\n') + '\n'
        return manifestPath
    }

    static String analyses(Object outputDir, String name, Closure mutate = null) {
        def header = [
            'analysis_id',
            'cohort_id',
            'trait_id',
            'trait_type',
            'phenotype',
            'phenotype_column',
            'control_value',
            'case_value',
            'quant_covariates',
            'cat_covariates',
            'association_methods',
            'heritability_methods',
            'population_prevalence',
            'sample_prevalence',
        ]
        def rows = [analysis('example_pgen_qt')]
        if (mutate) {
            mutate(rows)
        }
        return materialise(outputDir, name, 'analyses', header, rows)
    }

    static Map analysis(String analysisId) {
        def fixture = { path -> "${TESTDATA}${path}" }
        def common = [
            cohort_id: 'example_pgen',
            phenotype: fixture('pheno_cov/example.pheno'),
            quant_covariates: fixture('pheno_cov/example.qcovar'),
            cat_covariates: fixture('pheno_cov/example.catcovar'),
            association_methods: '',
            heritability_methods: '',
            population_prevalence: '',
            sample_prevalence: '',
        ]
        def analyses = [
            example_pgen_qt: common + [
                analysis_id: 'example_pgen_qt',
                trait_id: 'QT',
                trait_type: 'quantitative',
                phenotype_column: 'QT',
                control_value: '',
                case_value: '',
            ],
            example_pgen_bt: common + [
                analysis_id: 'example_pgen_bt',
                trait_id: 'BT',
                trait_type: 'binary',
                phenotype_column: 'BT',
                control_value: '1',
                case_value: '2',
            ],
            example_bfile_qt: common + [
                analysis_id: 'example_bfile_qt',
                cohort_id: 'example_bfile',
                trait_id: 'QT',
                trait_type: 'quantitative',
                phenotype_column: 'QT',
                control_value: '',
                case_value: '',
            ],
        ]
        if (!analyses.containsKey(analysisId)) {
            throw new IllegalArgumentException("No shipped analysis fixture '${analysisId}'")
        }
        return new LinkedHashMap(analyses[analysisId])
    }

    // A byte-for-byte local copy of a published fixture under a new name. `resource` writes text, which corrupts
    // a binary member such as a `.pgen`, so a test that needs a renamed-but-identical bundle uses this.
    static String copyResource(Object outputDir, String name, String url) {
        def directory = new File(new File(outputDir.toString()).parentFile, 'resources')
        directory.mkdirs()
        def target = new File(directory, name)
        target.parentFile.mkdirs()
        target.bytes = new URL(url).bytes
        return target.absolutePath
    }

    static String resource(Object outputDir, String name, String content) {
        def directory = new File(new File(outputDir.toString()).parentFile, 'resources')
        directory.mkdirs()
        def resource = new File(directory, name)
        resource.parentFile.mkdirs()
        resource.text = content
        return resource.absolutePath
    }

    static String methodOptions(Object outputDir, String name, Object options) {
        def directory = new File(new File(outputDir.toString()).parentFile, "manifests/${name}")
        directory.mkdirs()
        def document = new File(directory, 'method_options.json')
        document.text = options instanceof String
            ? options
            : groovy.json.JsonOutput.prettyPrint(groovy.json.JsonOutput.toJson(options)) + '\n'
        return document.absolutePath
    }

    private static String materialise(Object outputDir, String name, String role, List<String> header, List<Map> rows) {
        def directory = new File(new File(outputDir.toString()).parentFile, "manifests/${name}")
        directory.mkdirs()
        def manifest = new File(directory, "${role}.csv")
        def body = rows.collect { row -> header.collect { column -> quote(row[column]) }.join(',') }
        manifest.text = ([header.join(',')] + body).join('\n') + '\n'
        return manifest.absolutePath
    }

    private static String quote(Object value) {
        def text = value == null ? '' : value.toString()
        return text.contains(',') ? "\"${text}\"" : text
    }
}
