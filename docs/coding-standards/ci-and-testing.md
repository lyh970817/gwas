# Pipeline testing, CI, and tooling standards

Applies to pipeline-level `nf-test.config`, `tests/**`, `.github/**`, and repository tooling. Component
submission tests use
[`component-fixtures-and-testing.md`](component-fixtures-and-testing.md) and the component submission skills.

## Mechanism ownership

`nf-test.config`, `tests/nextflow.config`, `.github/workflows/**`, `.github/actions/**`, `.prettierrc.yml`,
`.prettierignore`, `.pre-commit-config.yaml`, `.gitattributes`, `.gitignore`, the devcontainer, and editor settings
own their exact commands, versions, matrices, formatting, excludes, and file contents. Inspect those live files;
do not duplicate their complete configuration in prose.

Pipeline tests, component tests, and test profiles read fixtures only from the published nf-core/test-datasets
`gwas` branch: configuration and test scripts through `params.pipelines_testdata_base_path`, and Groovy test
helpers, which cannot see config params, through the same URL spelled out. Do not add a local fixture copy,
resolver, or override variable.

Run the configured formatter, pre-commit hooks, Nextflow lint, and pipeline lint as applicable. Report missing or
failed mechanism evidence rather than hand-policing mechanically repairable formatting.

## Pipeline nf-test layout

- **[MUST]** Pipeline tests live flat in `tests/` and are named by scenario, not `main.nf.test`. A snapshot sits
  beside its matching test and is committed.
- **[MUST]** `tests/.nftignore` excludes nondeterministic output from content snapshots. Test data and anonymous
  object-store access are configured centrally in `tests/nextflow.config`.
- **[SHOULD]** Pipeline CI may discover tests colocated with local modules/subworkflows as regression coverage;
  that result does not replace component-submission validation.

## Test anatomy and scenario configuration

- **[MUST]** Order the header as `name`, `script`, workflow/process selector, optional `config`, tags, then test
  cases. Pipeline cases carry `tag "pipeline"` plus a scenario/profile tag.
- **[MUST]** Assert success before snapshots and group independent assertions with `assertAll(...)`.
- **[MUST]** Set `outdir = "$outputDir"` in the test and keep ordinary scenario configuration in a named test
  profile. A relational-input test may override cohort/analysis manifests and method options when the invalid or
  edge-case relationship is itself the subject.
- **[SHOULD]** Centralize repeated scenario wiring in `tests/lib/*.groovy` once a declarative helper makes the
  suite clearer.

## Pipeline snapshots and stubs

- **[MUST]** Capture both output paths and stable content, excluding ignored nondeterminism. Remove the
  Nextflow/pipeline version key from version artifacts before snapshotting.
- **[MUST]** Snapshot named output areas separately. Use semantic extraction for formats with unstable bytes;
  do not leave a superseded snapshot strategy commented beside the active one.
- **[MUST]** Choose one explicit pipeline stub strategy and apply it consistently: either duplicate scenarios
  with full stub snapshots or drive stubs from scenario data with deliberately narrowed file-tree assertions.
- **[MUST]** The download-pipeline workflow independently exercises the packaged pipeline stub path with its
  configured non-stub fallback.

## Local suite scope

- **[MUST]** Validate each package with focused behavioral evidence, including native command and output
  contracts and cache-boundary evidence where relevant. Add targeted broader tests for identified cross-package
  interactions; do not run the complete suite automatically after each wave.
- **[SHOULD]** Select the smallest sufficient test type and explicit paths or cases. A narrowed branch tier may
  select by declared test type. If using diff-based selection, verify the discovered test set against the
  intended scope. Narrowing execution must not remove or weaken coverage.
- **[MUST]** Intermediate local programme merges may proceed with the focused evidence above while the final
  gate is explicitly pending. For a programme with an explicit final-integration gate, freeze the implementation
  after all waves and run one complete unsharded suite covering the combined changes and any deliberately
  deferred snapshot owners. A focused pass does not close this final gate.
- **[SHOULD]** Use sharding for independently warranted broad verification. The final gate does not require a
  duplicate complete sharded run before the complete unsharded run.
- **[MUST]** When tests, snapshot labels, or snapshot-producing assertions are removed or renamed, run the
  affected test files unsharded with all their tests passing and no skipped cases, and check for obsolete
  snapshot entries. Covering every affected owner this way suffices for bounded snapshot-staleness checks.
- **[SHOULD]** Generate or update snapshots during necessary focused runs; generation also works in shards
  and does not require a complete sequential suite. Reuse existing validation evidence for the same candidate
  and scope. Do not run complete suites before and after purely snapshot maintenance.
- **[MUST]** Run the complete unsharded suite only for unbounded snapshot scope, an explicit release or
  final-integration gate, or behavior the shards cannot adequately cover. Rerun affected failures or changes;
  repeat the complete suite only when relevant changes justify global verification or the earlier run was
  incomplete. Cleaning actual obsolete entries does not itself require another complete green run.
- **[MUST]** Mechanical snapshot-only drift, such as removed version entries, may be recorded and consolidated
  at the final gate when focused behavioral coverage is already present. Report the pending snapshot work;
  never claim it is clean or treat unexpected output changes as mechanical drift.

## Cache-boundary refactors

- **[MUST]** A refactor that changes a scientific-stage cache boundary records positive and negative two-run
  evidence. The unchanged rerun must resume the intended work and preserve output cardinality and order; a
  rerun with a changed identity input must rerun the affected work while preserving the required cardinality and
  order of its assembled result.

## CI policy

- **[MUST]** Pipeline nf-test CI shards changed tests across the supported runtime profiles and pinned/current
  Nextflow versions, then uses an explicit fan-in job to fail the workflow when a required shard fails.
- **[MUST]** CI-shaped workflows cancel superseded runs through concurrency. Repository-sensitive publishing,
  cloud, mutation, or cleanup jobs use the appropriate repository guard and least required permissions.
- **[MUST]** Pin third-party actions to immutable commit SHAs with readable version comments; use the same pin
  across sibling workflows and never a mutable `@main` or `@master` ref. An nf-core-maintained action may use
  the project's accepted release-tag policy.
- **[MUST]** Pipeline lint uses the `nf-core` version declared by the repository mechanism and adds release
  validation only for the release base.
