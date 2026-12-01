// Record each distinct cohort's supplied genotypes once: the representation it was supplied in and the identity
// of its bytes, either declared in the cohort manifest or digested in a task. Every process reports on the
// run-wide versions topic, so this subworkflow emits no versions.

// MODULE: Local to the pipeline
include { PREPARE_GENOTYPE_SOURCE } from '../../../modules/local/prepare_genotype_source/main'

workflow PREPARE_COHORT_GENOTYPES {
    take:
    ch_requests // channel: [ val(meta), [ path(genotype_file), ... ] ], one element per analysis

    main:

    //
    // Collapsing on the cohort key alone is safe because input validation has already refused any manifest
    // whose rows share a `cohort_id` while naming different genotype files or declaring different view
    // identities, so every discarded repeat is known to be identical to the one kept.
    //
    def ch_cohorts = ch_requests
        .map { meta, genotype_files ->
            [meta.cohort, [id: meta.cohort, genotype_format: meta.genotype_format, genotype_view_id: meta.genotype_view_id], genotype_files]
        }
        .unique { cohort_id, _cohort_meta, _genotype_files -> cohort_id }
        .map { _cohort_id, cohort_meta, genotype_files -> [cohort_meta, genotype_files] }

    //
    // MODULE: Digest a supplied bundle whose identity the researcher did not declare
    //
    // A cohort that declares its identity is never opened here.
    //
    def ch_by_identity = ch_cohorts.branch { cohort_meta, _genotype_files ->
        declared: cohort_meta.genotype_view_id
        digested: true
    }

    PREPARE_GENOTYPE_SOURCE(
        ch_by_identity.digested.map { cohort_meta, genotype_files -> [cohort_meta.subMap(['id', 'genotype_format']), genotype_files] }
    )

    def ch_cohort_views = ch_by_identity.declared
        .map { cohort_meta, _genotype_files -> [cohort_meta, [mode: 'declared', value: cohort_meta.genotype_view_id], null] }
        .mix(
            ch_by_identity.digested
                .map { cohort_meta, _genotype_files -> [cohort_meta.id, cohort_meta] }
                .join(PREPARE_GENOTYPE_SOURCE.out.source_identity.map { source_meta, digest -> [source_meta.id, digest] }, failOnDuplicate: true, failOnMismatch: true)
                .join(PREPARE_GENOTYPE_SOURCE.out.source_members.map { source_meta, members -> [source_meta.id, members] }, failOnDuplicate: true, failOnMismatch: true)
                .map { cohort_id, cohort_meta, digest, members ->
                    [cohort_meta, [mode: 'sha256', value: readSourceIdentity(cohort_id, digest)], readSourceMembers(cohort_id, members)]
                }
        )
        .map { cohort_meta, identity, members -> [[id: cohort_meta.id], buildViewRecord(cohort_meta, identity, members)] }

    emit:
    cohort_views = ch_cohort_views // channel: [ val(cohort_meta), val(view_record) ], one per cohort
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    FUNCTIONS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

def readSourceIdentity(cohort_id, digest_file) {
    def value = digest_file.text.trim()
    if (!(value ==~ /^[0-9a-f]{64}$/)) {
        error("[nf-core/gwas] ERROR: cohort '${cohort_id}': PREPARE_GENOTYPE_SOURCE wrote no 64-character hexadecimal digest to ${digest_file}.")
    }
    return value
}

def readSourceMembers(cohort_id, members_file) {
    return members_file
        .readLines()
        .findAll { line -> line.trim() }
        .collect { line ->
            def fields = line.split('\t', -1)
            if (fields.size() != 4) {
                error("[nf-core/gwas] ERROR: cohort '${cohort_id}': PREPARE_GENOTYPE_SOURCE wrote a malformed member row in ${members_file}: '${line}'.")
            }
            [role: fields[0], name: fields[1], size: fields[2] as Long, sha256: fields[3]]
        }
}

// A declared-identity cohort has no member table because its bytes are never digested.
def buildViewRecord(cohort_meta, identity, members) {
    return [
        cohort: cohort_meta.id,
        source: [format: cohort_meta.genotype_format, identity: identity, members: members],
    ]
}
