# nf-core/gwas: Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## v1.0.0dev - [date]

Initial release of nf-core/gwas, created with the [nf-core](https://nf-co.re/) template.

### `Added`

- [#109](https://github.com/nf-core/gwas/pull/109) - Linked analysis (`--input`) and cohort (`--cohort_manifest`) manifests in place of the template samplesheet; cohorts are PLINK 2 or PLINK 1 filesets.
- [#109](https://github.com/nf-core/gwas/pull/109) - Per-cohort genotype view record under `genotypes/`.
- [#109](https://github.com/nf-core/gwas/pull/109) - Phenotype and covariate preparation, published with `--save_normalised_phenotypes`.
- [#109](https://github.com/nf-core/gwas/pull/109) - Analysis plan section in the MultiQC report.
- [#95](https://github.com/nf-core/gwas/pull/95) - Add the `regenie/runl1` module, completing the REGENIE Step 1 module set (`runl0`, `splitl0`, `runl1`, `step1`, `step2`).
- [#93](https://github.com/nf-core/gwas/pull/93) - Added LDAK local modules (addgrms, adjustgrm, calcgenotypeerrort2, calcinflation, calckins, createthinweights, filterrelatedness, he, kvikstep1, kvikstep2, pcgc, reml, thinpredictors) under `modules/local/ldak/`.

### `Fixed`

- [#96](https://github.com/nf-core/gwas/pull/96) - Bump the `nft-utils` nf-test plugin to `0.0.9` for nf-test 0.9.4 compatibility (fixes `sanitizeOutput()` `MissingMethodException` in module tests after the 4.0.2 template merge).

### `Dependencies`

- [#109](https://github.com/nf-core/gwas/pull/109) - Removed the `plink/gwas` and `plink/vcf` modules; VCF input is no longer accepted.
- [#109](https://github.com/nf-core/gwas/pull/109) - Bumped `nf-schema` to `2.8.0` and the minimum Nextflow version to `26.04.6`.

### `Deprecated`
