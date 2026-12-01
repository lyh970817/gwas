---
name: gwas-pipeline-test
description: Run or debug this nf-core/gwas pipeline's fixture-backed nf-test routes or full local suite, or mirror its PR checks locally. Use for tests under tests/, nf-test-parallel, ci-local, native sharding, snapshot-staleness, or pipeline-behavior validation. Do not use for upstream component submission tests.
---

# Test the GWAS pipeline

Read the root fixture-safety boundary, `tests/AGENTS.md`, and
[`ci-and-testing.md`](../../../docs/coding-standards/ci-and-testing.md).

## Fixtures

Every fixture-backed test reads the published `nf-core/test-datasets` `gwas` branch over its URLs, as other
nf-core pipelines do: `conf/test*.config` and component tests through `params.pipelines_testdata_base_path`,
and `tests/lib/RELATIONAL.groovy` through the same URL spelled out in `RELATIONAL.TESTDATA`, because config
params are not visible to Groovy test code. The suite keeps no local fixture copy, checksum manifest or source
variable, so every run needs network access to `raw.githubusercontent.com`; an unreachable branch shows up as
`checkIfExists`, schema `exists` or staging failures. A fixture a new test needs must already be published on
that branch.

## Invocation environment and durations

The dev shell's `nf-test` wrapper execs the jar directly with pinned Nextflow; do not export `NXF_VER` or
hard-code `/nix/store` paths. That wrapper also carries the tuning the suite's wall clock depends on — a
C1-only JIT and a capped heap through `NXF_JVM_ARGS`, and `NXF_OFFLINE=true` once the Nextflow plugin cache is
warm — so route every run through it rather than invoking a jar directly. The `NXF_OFFLINE` probe reads `nextflow.config` from the working directory, so
it only applies when you run from the repository root; from anywhere else the wrapper says so and leaves the
variable alone. `NXF_OFFLINE` aborts a run
instead of downloading when a plugin is missing, so the wrapper probes the cache first and falls back to an
online run, announcing `Nextflow plugin cache cold, running online to warm it`. On a cold cache the first
run is that slower online one and warms the cache for the rest; treat a single unexplained slow run after a
wiped `~/.nextflow/plugins` as expected rather than a regression.

From a linked worktree, which has no direnv activation, run `nix-shell shell.nix --run '<command>'` from the
worktree root. A full sharded suite takes tens of minutes; launch shards with `run_in_background: true` and
act on completion notifications rather than sleep-waiting — Bash `timeout` caps at 10 minutes.

## Run the requested scope

Choose the smallest sufficient test type and discover the current filenames and cases before a focused run.
Record the selected paths or cases and the behavior they cover, including native command/output contracts and
positive/negative cache evidence where relevant. Add broader coverage for identified cross-package interactions.
For example:

```console
nf-test test tests/<route>.nf.test --profile +docker
```

Reuse an owned warm `NFT_WORKDIR` across serial commands when they use the same checkout. Keep concurrent runs isolated; do not share a live work directory. Coordinate
one heavy test or build job at a time on this host; a sharded invocation is one coordinated job.

For independently warranted broad validation, use `nf-test-parallel --verbose` when the development shell
provides it. Select another
profile with `NFT_PROFILE`, and `NFT_SHARD_ROOT` to put the shard work dirs and logs outside the synced
repository folder (default `.nf-test-shards`). The shard count defaults to `min(6, max(1, floor(MemTotal_GB / 4)))` read from
`/proc/meminfo`, because the ceiling is the box's memory rather than its cores: each shard runs a heap-capped
nf-test JVM, a Nextflow head JVM and their Docker tasks. Six shards therefore need at least 24 GB, and this
machine (12.5 GB) derives 3 — running six here exhausted memory and froze the box mid-suite. The wrapper
announces a derived count as `nf-test-parallel: N shards (memory-derived; pass an explicit count to
override)`; an explicit first argument wins in either direction. nf-test installs the plugins
`nf-test.config` loads into `.nf-test/plugins` under the launch directory, not under `NFT_WORKDIR`, so every
shard shares that directory; when a declared plugin is missing there, as in a fresh worktree, the wrapper
runs `nf-test update-plugins` once before starting any shard, announcing it, instead of letting the shards
race on the download. Without the wrapper, run the native shards with
`nf-test test --profile=+docker --shard i/N`, distinct `NFT_WORKDIR` values, and aggregated exit statuses,
after one single-process nf-test command has installed the plugins.

## Select a broader tier when needed

A declared-type tier can cover interactions spanning several packages without selecting every pipeline case:

```console
nf-test-parallel --filter=process,workflow,function --verbose
```

`--filter` selects on the test type each file declares, so the same command selects the same cases on any
checkout and a mistake shows up as a changed count rather than as silence. Counted by `--dry-run` discovery,
which is the authoritative figure, the suite was 810 cases on 2026-09-25: 701 selected by
`process,workflow,function` (function 404, process 176, workflow 121) and 109 by `pipeline`, summing
exactly. Do not confuse that with the `test(` blocks in the sources — many are generated in `.each` loops,
so one block yields several cases — nor with counts measured on older commits: the suite was 828 cases
before the validation-rejection and stub-twin collapse, 777 when issue #113 first measured it, and 700
when this paragraph was first written. Re-measure with `--dry-run` rather than quoting any of
them. `--related-tests` and `--changed-since` narrow further but choose from a diff, so a wrong
base quietly selects nothing and still reports success. If using them, inspect `--dry-run` discovery and verify
the selected cases against the intended scope before treating the result as evidence.

The type filter omits route-level and `-resume` coverage supplied by pipeline tests. Select those cases
explicitly when they cover the changed behavior; a tier pass alone does not establish that coverage. Follow
the canonical local-suite policy for intermediate merges and keep the final gate visibly pending.

## Mirror the PR checks before pushing

The dev shell's `ci-local` runs what GitHub runs on a pipeline PR to `dev`, against the checkout in the
current directory, reading each pin from the file CI reads it from:

| Stage              | Mirrors                                                                               |
| ------------------ | ------------------------------------------------------------------------------------- |
| `pre-commit`       | `linting.yml` pre-commit job: `prek run --all-files`, every hook but `nextflow-lint`  |
| `nextflow-lint`    | the same job's `nextflow-lint` hook, split out so a failure names it                  |
| `nf-core-lint`     | `linting.yml` nf-core job at `.nf-core.yml`'s `nf_core_version`, in a private uvx env |
| `template-version` | `template-version-comment.yml`; informational, never fails                            |
| `nf-test`          | `nf-test.yml`: `--ci --changed-since <merge base>` through `nf-test-parallel`         |

```console
ci-local lint                                        # every stage but nf-test
ci-local nf-test                                     # changed since upstream/dev, docker
ci-local --shards 1 nf-test -- tests/<route>.nf.test # explicit paths
ci-local --all nf-test                               # every case
ci-local --rev <sha> lint                            # lint a given commit, as the pre-push hook does
```

`--base` (or `CI_LOCAL_BASE`) names the PR target; a `master`/`main` target switches on CI's release mode
(`lint --release`, conda/docker/singularity). `--profile`, `--shards` and `--tag` shape the nf-test stage. Every selected stage runs,
the summary prints PASS/FAIL/WARN/SKIP, and any FAIL exits nonzero; logs go under `~/.cache/gwas-ci-local/`.
The three lint stages run in a temporary copy under `~/.cache/gwas-ci-local/`, removed on exit, never in the
checkout: a local checkout carries ignored content CI never sees -- `nf-core pipelines lint` walks
`.references/modules` and fails `plugin_includes` on its `nf-validation` imports. The copy is `HEAD` by
default, which is what CI lints, and the run prints which tree it linted; `--worktree` lints the uncommitted
working tree instead (tracked files as edited, plus untracked files that are not ignored), `--rev <sha>` a
given commit, and `--staged` the index, with the two prek stages checking only the staged paths. The hooks' and
lint's auto-fixes land in the copy only: the summary names them as "would rewrite" and saves them as
`lint-rewrites.patch` in the log directory, to apply with `git apply` if wanted. A changed-since run on
the PR branch selects nearly the whole suite: treat it as one heavy job. The PR branch carries no
`shell.nix`, so from its worktree run `nix-shell <personal checkout>/shell.nix --run ci-local`.

The git hooks under `.githooks/` call the lint stages through those two modes on every commit and push; the
dev shell installs them (`ci-hooks`), and root `AGENTS.md` says when they may be bypassed. nf-test stays out
of the hooks: the PR push procedure in `nf-core-pipeline-contribute` decides which `ci-local nf-test` run a
push needs.

Not mirrored: the non-blocking `latest-everything` Nextflow leg (the shell's pinned Nextflow stands in for
setup-nextflow's latest-stable), the jobs that only act on GitHub state (branch protection, PR comments,
fix-linting, stale clean-up), and the release-only download, AWS and announcement workflows.

## Close the final integration and snapshot gate

For an explicit final-integration gate, freeze the combined implementation and run the complete suite
unsharded through the dev-shell wrapper:

```console
nf-test test --profile=+docker --verbose
```

This gate covers the combined changes and deliberately deferred snapshot owners; it does not depend on first
running a duplicate complete sharded suite. Snapshot generation and updates work during focused runs, including
shards, and do not require a complete sequential run. Sharding skips tests and can suppress obsolete-snapshot
detection: for bounded removal/rename checks, run every affected file unsharded with all its tests passing and
no skips. That covers the affected owners without an extra global run. Inspect generated or changed snapshots
and reconcile recorded mechanical drift. Investigate unexpected output changes before accepting snapshots.

Use `--clean-snapshot` only when actual obsolete entries need removal, scoped to the affected files where
possible; do not use `--wipe-snapshot` for routine validation. Rerun affected failures or changes and inspect
the resulting diff. Apply the canonical repeat-run criteria rather than automatically repeating a green
complete suite after cleanup. Reuse evidence for the same candidate and scope rather than duplicating
validation; do not bracket purely snapshot maintenance with complete suites. Ordinary bounded changes need
only the focused scope unless a canonical complete-suite trigger applies.

Report exact scope, profile, commands, pass/fail counts, snapshot warnings, environment
blockers, and whether the final gate is pending or complete. List any mechanical snapshot drift awaiting the
final gate separately from successful behavioral evidence.
