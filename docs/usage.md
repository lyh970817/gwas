# nf-core/gwas: Usage

## :warning: Please read this documentation on the nf-core website: [https://nf-co.re/gwas/usage](https://nf-co.re/gwas/usage)

> _Documentation of pipeline parameters is generated automatically from the pipeline schema and can no longer be found in markdown files._

## Introduction

nf-core/gwas takes genotyped cohorts and the traits to analyse on them as two linked manifests. A cohort manifest owns genotype facts; an analysis manifest links each individual-level trait analysis to one cohort. This release validates the two manifests, records each cohort's supplied genotypes once, prepares each analysis's phenotype and covariates once, and reports the run plan.

> [!IMPORTANT]
> Genotypes must be prepared before you run the pipeline. The pipeline does not perform genotype quality
> control.

## Relational manifest input

Every run supplies the analysis manifest as `--input` together with the cohort manifest it links to as `--cohort_manifest`.

The JSON schemas own column names, required fields, types, enumerations, file existence, unique identifiers, the genotype-group rules and the binary-trait coding rules. Schema-optional columns may be omitted entirely or supplied with blank cells. Unexpected and repeated column names are rejected; quoted CSV headers and values are supported, and column order is not significant.

```bash
nextflow run nf-core/gwas \
    -r <VERSION> \
    -profile docker \
    --input ./analyses.csv \
    --cohort_manifest ./cohorts.csv \
    --outdir ./results
```

The cohort manifest owns reusable genotype facts. The analysis manifest owns one cohort–trait analysis and joins to exactly one cohort through `cohort_id`. Each `cohort_id` and each `analysis_id` is unique, and every analysis references a declared cohort. Cohort preparation is shared by every analysis on the cohort, while outputs retain `analysis_id`.

### Cohort manifest fields

| Column             | Required | Description                                                                                                                                                                                                                 |
| ------------------ | -------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `cohort_id`        | Yes      | Unique, whitespace-free cohort identifier and analysis-manifest foreign key.                                                                                                                                                |
| `genome_build`     | Yes      | `GRCh37` or `GRCh38`; recorded in provenance and shown in the analysis plan.                                                                                                                                                |
| `ancestry`         | Yes      | Case-sensitive provenance label beginning with a letter or digit and containing only letters, digits, `_`, `.`, or `-`.                                                                                                     |
| `pgen`             | By group | PLINK 2 genotype file; supply the complete `pgen`/`psam`/`pvar` group.                                                                                                                                                      |
| `psam`             | By group | PLINK 2 sample file.                                                                                                                                                                                                        |
| `pvar`             | By group | PLINK 2 variant file ending in `.pvar`. A Zstandard-compressed `.pvar.zst` is not accepted: genotype consumers that address a PLINK 2 fileset by a single prefix read only an uncompressed `<prefix>.pvar`.                 |
| `bed`              | By group | PLINK 1 genotype file; supply the complete `bed`/`bim`/`fam` group.                                                                                                                                                         |
| `bim`              | By group | PLINK 1 variant file.                                                                                                                                                                                                       |
| `fam`              | By group | PLINK 1 sample file.                                                                                                                                                                                                        |
| `genotype_view_id` | No       | Identity of the supplied genotype files: 16–64 lowercase hexadecimal characters, recorded in the cohort's view record in place of a digest. When absent, the pipeline digests the supplied bytes once per cohort in a task. |

Populate exactly one complete genotype representation on each row, and give the members of a multi-file group one shared basename stem — genotype consumers that address a fileset by a single prefix require it. VCF input is not accepted; convert a VCF to PGEN or BED with PLINK 2 before declaring the cohort.

The supplied representation is preserved: a PLINK 1 or PLINK 2 cohort is used exactly as given and nothing is converted for it. Every cohort's `genotypes/<cohort_id>/<cohort_id>.genotype_view.json` records its format and the identity of its bytes.

### Analysis manifest fields

| Column             | Required | Description                                                                                                                 |
| ------------------ | -------- | --------------------------------------------------------------------------------------------------------------------------- |
| `analysis_id`      | Yes      | Unique, whitespace-free result identifier.                                                                                  |
| `cohort_id`        | Yes      | A `cohort_id` declared in the cohort manifest.                                                                              |
| `trait_id`         | Yes      | Whitespace-free trait identifier retained in provenance.                                                                    |
| `trait_type`       | Yes      | `quantitative` or `binary`; never inferred from values.                                                                     |
| `phenotype`        | Yes      | Existing headered phenotype file containing the selected trait.                                                             |
| `phenotype_column` | Yes      | Header name of the selected trait column.                                                                                   |
| `control_value`    | Binary   | Source value recoded to `0`; required for binary traits, forbidden for quantitative traits, and distinct from `case_value`. |
| `case_value`       | Binary   | Source value recoded to `1`; required for binary traits and forbidden for quantitative traits.                              |
| `quant_covariates` | No       | Existing headered quantitative-covariate file.                                                                              |
| `cat_covariates`   | No       | Existing headered categorical-covariate file.                                                                               |

### Examples

[`assets/examples/relational/cohort_manifest.csv`](../assets/examples/relational/cohort_manifest.csv) declares the public two-autosome PGEN cohort from the nf-core/test-datasets `gwas` branch. The [preparation-only analysis manifest](../assets/examples/relational/analysis_manifest_preparation_only.csv) declares one quantitative trait on it, and is what `-profile test` runs:

```bash
nextflow run nf-core/gwas \
    -r <VERSION> \
    -profile docker \
    --input assets/examples/relational/analysis_manifest_preparation_only.csv \
    --cohort_manifest assets/examples/relational/cohort_manifest.csv \
    --save_normalised_phenotypes \
    --outdir results
```

### Validation diagnostics

Schema failures name the manifest, the entry (data row) number and the field: for example an incomplete, missing or second genotype group, a duplicate `cohort_id` or `analysis_id`, or a binary trait without `case_value` and `control_value`. The remaining checks name the CSV row and its `cohort_id` or `analysis_id`: members that do not share one basename stem, an undefined cohort, and identical `case_value` and `control_value`.

### Phenotype input preparation

`PREPARE_PHENOTYPE_INPUTS` prepares each selected phenotype in a shared two-identifier-plus-trait layout. Binary source values matching `control_value` and `case_value` become `0` and `1`; missing values and unmatched binary values become `NA`. Quantitative values must be numeric. Quantitative and categorical covariates are written to separate files, and a merged covariate file is written when either was supplied.

### Run-level defaults

CPU, memory and time requests are not parameters: change them with a custom process configuration passed via `-c`.

| Parameter or behaviour | Default and rationale                                                                                                           |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| Save controls          | Off. Intermediates stay out of the results directory unless explicitly requested, avoiding unexpectedly large published output. |

The one opt-in save control is:

- `--save_normalised_phenotypes`: publish headered prepared phenotype and covariate files under `phenotypes/<analysis_id>/`. The parameter name is retained for compatibility.

Genotypes have no save control: a cohort's supplied files are never copied, and its view record is always published.

See the [output documentation](output.md) for the exact files and publication exceptions.

## Running the pipeline

The typical command for running the pipeline is:

```bash
nextflow run nf-core/gwas \
    -r <VERSION> \
    -profile docker \
    --input ./analyses.csv \
    --cohort_manifest ./cohorts.csv \
    --outdir ./results
```

`-r <VERSION>` is strongly recommended for reproducibility. Choose the software profile appropriate for your system; see [`-profile`](#-profile).

The pipeline creates the following in your launch directory:

```bash
work                # Nextflow task work directories
<OUTDIR>            # Published results selected by --outdir
.nextflow_log       # Nextflow execution log
```

For repeated runs, place pipeline parameters in a YAML or JSON file and supply it with `-params-file`:

```bash
nextflow run nf-core/gwas -r <VERSION> -profile docker -params-file params.yaml
```

```yaml title="params.yaml"
input: "./analyses.csv"
cohort_manifest: "./cohorts.csv"
outdir: "./results/"
```

You can also generate parameter files with [nf-core/launch](https://nf-co.re/launch).

> [!WARNING]
> Do not use `-c <file>` to specify pipeline parameters. Custom configuration files loaded with `-c` are for process resources, infrastructure settings and module arguments; use CLI flags or `-params-file` for parameters.

## Updating

Nextflow caches pipeline code after the first run. Update the cached copy with:

```bash
nextflow pull nf-core/gwas
```

## Reproducibility

Pin the pipeline revision with `-r`, retain the exact supplied manifests and parameter file, and archive `pipeline_info/` with your results. Reusing the same revision, inputs and parameters also lets `-resume` recover cached tasks.

Find published version tags on the [nf-core/gwas versions page](https://github.com/nf-core/gwas/tags). The run's pipeline and tool versions are recorded in the published reports described in [Pipeline information](output.md#pipeline-information).

## Core Nextflow arguments

> [!NOTE]
> Nextflow options use one hyphen; pipeline parameters use two.

### `-profile`

Use `-profile` to select configuration for your software or compute environment. Multiple profiles are comma-separated and applied from left to right, for example `-profile test,docker`.

The generic software profiles include `docker`, `singularity`, `apptainer`, `podman`, `shifter`, `charliecloud`, `conda`, `mamba` and `wave`. Docker or Singularity/Apptainer is recommended for reproducibility. If no profile is supplied, every tool must already be available on `PATH`.

The pipeline also loads institutional profiles from [nf-core/configs](https://github.com/nf-core/configs#documentation).

### `-resume`

Add `-resume` when restarting a run. Nextflow reuses cached tasks whose inputs, code and configuration have not changed. You can resume a named run with `-resume <run-name>`; use `nextflow log` to list run names.

### `-c`

Use `-c <file>` to load a Nextflow configuration file for infrastructure, executors and process resources. See the [nf-core configuration documentation](https://nf-co.re/docs/running/configuration).

## Custom configuration

### Resource requests

The pipeline assigns default CPU, memory and time requests by process label and retries selected resource-related failures once, with doubled requests. Cap every request at what your machine or queue offers with `process.resourceLimits` in a custom configuration file, and [customise individual processes](https://nf-co.re/docs/running/configuration/nextflow-for-your-system#customize-process-resources) with `withName` selectors.

### Custom containers

To override a tool container or Conda environment, follow the nf-core guidance for [updating tool versions](https://nf-co.re/docs/running/configuration/nextflow-for-your-system#update-tool-versions). Record overrides because they change the software provenance of your run.

### Custom tool arguments

Use a custom configuration file to add supported process-specific arguments as described in [customising tool arguments](https://nf-co.re/docs/running/configuration/nextflow-for-your-system#modifying-tool-arguments).

### nf-core/configs

If a configuration is useful across your institution, test it locally and consider contributing it to [nf-core/configs](https://github.com/nf-core/configs). Include the corresponding documentation and profile registration in that repository.

## Running in the background

Nextflow must keep running to submit and supervise jobs. Use `-bg`, a detached `screen` or `tmux` session, or a cluster job appropriate to your infrastructure. With `-bg`, Nextflow writes its console output to a log file.

## Nextflow memory requirements

The Nextflow Java process can require substantial memory when coordinating a large run. Limit its heap with `NXF_OPTS`, for example:

```bash
export NXF_OPTS='-Xms1g -Xmx4g'
```

## Troubleshooting

### Start with the reported phase

| What you see                                            | Meaning                                         | First evidence to inspect                                                                                                |
| ------------------------------------------------------- | ----------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| An error naming a manifest, CSV row, identity and field | Preflight rejected input before task submission | Read the complete grouped error report, fix every listed row and relaunch.                                               |
| `Process ... terminated with an error`                  | A task was submitted and failed                 | Inspect `.nextflow.log` and the task's `.command.err`, `.command.out` and `.command.log` in the reported work directory. |

### Manifest validation failed

Read the reported CSV path, entry or row number, field name and reason from left to right. Each validation pass reports every error it finds, so correct every listed line before rerunning.

| Diagnostic fragment                                                                                           | Supported action                                                                                                                                                                  |
| ------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Validation of pipeline parameters failed` or `Validation of samplesheet failed`                              | Correct each listed schema violation. Required columns must be present; schema-optional columns may be omitted; unexpected columns are rejected. Column order is not significant. |
| `header row 1 repeats column ...`                                                                             | Keep each column name once. Quoted header names are accepted.                                                                                                                     |
| `No genotype group is populated`, `Both genotype groups are populated` or `A genotype group must be complete` | Populate exactly one complete representation: `pgen`/`psam`/`pvar` or `bed`/`bim`/`fam`.                                                                                          |
| `do not share one basename stem`                                                                              | Rename the members of the group so that they share one prefix.                                                                                                                    |
| `Detected duplicate entries`                                                                                  | Keep one row for each `cohort_id` and each `analysis_id`.                                                                                                                         |
| `undefined cohort_id`                                                                                         | Make the analysis row's `cohort_id` match one cohort-manifest identity exactly.                                                                                                   |
| A binary `case_value` or `control_value` diagnostic                                                           | Supply both distinct source codes for a binary trait. Remove both from a quantitative row. The pipeline does not infer `trait_type` from phenotype values.                        |

### A process failed

1. Copy the process name and work-directory hash from the terminal or `.nextflow.log`.
2. Inspect `.command.err`, `.command.out` and `.command.log` in that task directory; `.command.sh` records the executed command.
3. Correct the reported input, configuration, container, filesystem or resource problem.
4. Relaunch the same command with `-resume`; do not delete `work/` or `.nextflow/` first.

Selected resource failures are retried with larger requests, subject to `process.resourceLimits`. See [Resource requests](#resource-requests) and the general [nf-core troubleshooting guide](https://nf-co.re/docs/running/troubleshooting).

### Expected results are missing

- Prepared phenotypes and covariates are unpublished by default; enable `--save_normalised_phenotypes` before expecting `phenotypes/`.
- Every cohort publishes its view record under `genotypes/<cohort_id>/`; the genotype files themselves are never copied.
- Published intermediates are retention outputs, not importable cross-run caches. Supported reuse requires retained Nextflow work and `-resume`.

### `-resume` did not reuse work

Nextflow reuses a task only when its inputs, pipeline code and relevant configuration still match a retained cache entry. Keep the original `work/` directory and `.nextflow/` cache, rerun from the same launch context where practical, and use `nextflow log` to find a run name for `-resume <run-name>`. A changed input file, manifest, pipeline revision, process configuration or missing work directory can require recomputation. See [`-resume`](#-resume).

### Get help

Before requesting help, retain the pipeline version, exact launch command with secrets removed, `.nextflow.log`, the failing process name and relevant `.command.*` files, the reported manifest row or a minimal redacted reproducer, executor/profile and container runtime, and whether the original work directory remains available for `-resume`.

Use the [nf-core troubleshooting guide](https://nf-co.re/docs/running/troubleshooting), open a [GitHub issue](https://github.com/nf-core/gwas/issues) with a reproducible report, or ask in the nf-core [`#gwas` Slack channel](https://nfcore.slack.com/channels/gwas).
