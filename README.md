# HVP-nextflow

> Human Virome Project workflows in Nextflow: an orchestrator over pluggable
> read-based and assembly-based virome components, built on
> [biobakery-nextflow](https://github.com/biobakery/biobakery-nextflow).

This repository carries only what HVP needs from biobakery-nextflow: KneadData,
MetaPhlAn, HUMAnN, BAQLaVa and the assembly pipeline. On top of those it adds an
orchestrator that runs **components** stage by stage, so new HVP tools can be
added one component at a time (see
[docs/architecture.md](docs/architecture.md#adding-a-component)).

## Architecture

<!-- generated:architecture -->
<!-- written by bin/make_diagrams.py from conf/components.json; do not edit by hand -->
```mermaid
%%{init: {"flowchart": {"curve": "basis", "nodeSpacing": 24, "rankSpacing": 44, "padding": 10}}}%%
flowchart TB
    entry(["<b>main.nf</b> → orchestrator<br/><i>--components</i> · <i>--only</i>"])
    subgraph st_preprocess["<b>1 · Read QC & host removal</b> &nbsp;<i>in order</i>"]
        direction LR
        kneaddata["<b>kneaddata</b><br/><i>KneadData</i><br/>▣ local modules"]
    end
    subgraph st_read_profiling["<b>2 · Read-based profiling</b> &nbsp;<i>side by side</i>"]
        direction LR
        baqlava["<b>baqlava</b><br/><i>MetaPhlAn, HUMAnN, BAQLaVa</i><br/>▣ local modules"]
    end
    subgraph st_assembly["<b>3 · De novo assembly</b> &nbsp;<i>side by side</i>"]
        direction LR
        assembly["<b>assembly</b><br/><i>MEGAHIT, MetaBAT2, CheckM2, PhyloPhlAn, Mash</i><br/>▣ local modules"]
    end
    entry -- "raw reads (fastq)" --> st_preprocess
    st_preprocess -- "clean reads (fastq)" --> st_read_profiling
    st_preprocess -- "clean reads (fastq)" --> st_assembly
    st_read_profiling --> out_read_profiles[("read-based profiles (tsv)")]
    st_assembly --> out_contigs[("contigs (fasta)")]
    subgraph legend[" "]
        direction LR
        l_module["<b>module component</b><br/>▣ runs local or nf-core modules"]
        l_plugin{{"<b>plugin component</b><br/>⧉ built on a Nextflow plugin"}}
    end

    classDef ready fill:#dbeafe,stroke:#2563eb,stroke-width:1.5px,color:#0f172a
    classDef skeleton fill:#ffffff,stroke:#94a3b8,stroke-width:1px,stroke-dasharray:4 3,color:#64748b
    classDef entry fill:#e2e8f0,stroke:#475569,stroke-width:1.5px,color:#0f172a
    classDef output fill:#dcfce7,stroke:#16a34a,stroke-width:1.5px,color:#14532d
    class kneaddata,baqlava,assembly,l_module,l_plugin ready
    class entry entry
    class out_read_profiles,out_contigs output
    style st_preprocess fill:#f8fafc,stroke:#cbd5e1,stroke-width:1px,color:#334155
    style st_read_profiling fill:#f8fafc,stroke:#cbd5e1,stroke-width:1px,color:#334155
    style st_assembly fill:#f8fafc,stroke:#cbd5e1,stroke-width:1px,color:#334155
    style legend fill:none,stroke:none
    linkStyle default stroke:#64748b,stroke-width:1.5px
```
<!-- /generated:architecture -->

Rectangles (`▣`) are
module components, built from local or nf-core modules. Hexagons (`⧉`) are
plugin components, built on a Nextflow plugin. The diagram is generated
from `conf/components.json` and the code by `bin/make_diagrams.py`. CI fails if
it is stale. [docs/architecture.md](docs/architecture.md) explains the layers,
the stage contracts and how to add a component.

## Components

<!-- generated:components -->
<!-- written by bin/make_diagrams.py from conf/components.json; do not edit by hand -->
| Stage | Component | Status | Tools | Implemented as | What it does |
|---|---|---|---|---|---|
| 1 · Read QC & host removal | `kneaddata` | ready | KneadData | ▣ local modules: `kneaddata` | Trim reads and remove host reads |
| 2 · Read-based profiling | `baqlava` | ready | MetaPhlAn, HUMAnN, BAQLaVa | ▣ local modules: `baqlava`, `humann`, `humann_merge`, `humann_regroup` +3 | Bacterial depletion, then viral profiling |
| 3 · De novo assembly | `assembly` | ready | MEGAHIT, MetaBAT2, CheckM2, PhyloPhlAn, Mash | ▣ local modules: `abundance`, `align_and_depth`, `checkm2`, `mash` +3 | Contigs, plus MAG binning and SGB clustering |
<!-- /generated:components -->

## Quick start

Harvard FASRC, everything that is integrated (KneadData → BAQLaVa, and
assembly). What is integrated and what is still to come is in
[docs/roadmap.md](docs/roadmap.md).

### As a hutlab module (to run it)

```sh
salloc -p huttenhower --mem 8G -t 0-08:00 -c 2      # the driver must not run on a login node
source /n/lab_storage/huttenhower_lab/tools/hutlab/src/hutlabrc_rocky8.sh
hutlab load rocky8/hvp_nextflow                     # Nextflow 25.10.4 + JDK 25 + the pipeline
cd /path/on/shared/storage                          # .nextflow/ and work/ are written here

hvp demo                                            # bundled sample: KneadData -> BAQLaVa, into ./hvp_demo
hvp --readsdir /path/to/fastqs --outdir /path/to/output
hvp --help                                          # every parameter
```

`hvp` is `nextflow run $HVP_PIPELINE/main.nf -profile harvard_rc`, so every
Nextflow and pipeline option works with it (`-resume`, `-w`, `--components`, …).
Each step is submitted as its own SLURM job with its own tool modules.

### From a checkout (to develop it)

The pipeline needs Nextflow ≥ 25.10.4 (the current nf-core standard), which
runs on FASRC's JDK 25. On FASRC the lab tree has it; in each session:

```sh
module load jdk/25.0.5.0.3-fasrc01
export PATH=/n/lab_storage/huttenhower_lab/tools/nextflow/25.10.4/bin:$PATH
unset NXF_VER
git clone https://github.com/biobakery/HVP-nextflow.git && cd HVP-nextflow

bin/hvp demo                                        # the same demo, from this checkout
nextflow run main.nf -profile harvard_rc \
  --readsdir /path/to/fastqs \
  --outdir   /path/to/output \
  -w         /path/to/output/work
```

Keep the work directory on shared storage: compute nodes cannot see a login
node's `/tmp`. Run the Nextflow driver from an `salloc`/`sbatch` session, not a
login node.
Elsewhere, get the self-contained launcher once (`wget -O ~/bin/nextflow
https://github.com/nextflow-io/nextflow/releases/download/v25.10.4/nextflow-25.10.4-dist`).

Put the work directory and `--outdir` on lab or scratch storage
(`/n/netscratch/huttenhower_lab/...`), not in your home directory: a run
writes several GB of intermediate files, and a full home quota makes tasks
fail with no clear error.

### Choosing components

```sh
# Read-based profiling only
--components kneaddata,baqlava

# Reads already clean: skip KneadData (pairs are concatenated for the profilers)
--components baqlava,assembly

# BAQLaVa without HUMAnN
--baqlava_humann false

# One component on its own (KneadData still runs first)
--only assembly
```

### Demo (bundled single-end sample)

`hvp demo` runs the bundled tutorial sample through KneadData and BAQLaVa in
about 20 minutes (each step is its own Slurm job, so queue time adds to it). It is shorthand for:

```sh
nextflow run main.nf -profile harvard_rc \
  --readsdir tests/data/single_end_rawfastq --single_end true \
  --components kneaddata,baqlava --baqlava_bypass_depletion true \
  --outdir hvp_demo
```

Expect `hvp_demo/baqlava/*/*_BAQLaVa_profile.txt`,
`hvp_demo/metaphlan/merged_metaphlan_profiles.tsv` and
`hvp_demo/pipeline_info/pipeline_log.txt`.

### Assembly and R

The `assembly` component (MEGAHIT → MetaBAT2 → CheckM2 → PhyloPhlAn → Mash →
SGB profile) runs in `rocky8/biobakery_workflows/3.2`, the same stack as
`biobakery_workflows assembly`. Its two R steps (`sgb_cluster`,
`merge_tax_abundance`) need dplyr, tidyr, data.table and friends from a clean
R 4.5.1 library that the module searches first; `bin/scripts/install_r_libs.sh`
rebuilds it if R or the packages ever need updating.

### Help and parameters

```sh
nextflow run main.nf --help                 # every parameter, from nextflow_schema.json
nextflow run main.nf --help components      # one parameter in detail
nextflow run main.nf --version
```

Parameters are validated against `nextflow_schema.json` at launch by the
[nf-schema](https://nextflow-io.github.io/nf-schema/) plugin, through the
standard nf-core utility subworkflows. Turn that off with
`--validate_params false`. Defaults live in `conf/params.config`.

## Adding a tool

Every tool in the plan ([docs/roadmap.md](docs/roadmap.md)) goes in as a
**component**: one subworkflow in `subworkflows/local/components/<name>/main.nf`
plus one entry in `conf/components.json`. The orchestrator then runs it with
`--components ...,<name>`, and nothing else in the pipeline changes. In short:

1. **Bring in the tool as a module.** If nf-core wraps it, `nf-core modules
   install <tool>` (e.g. `genomad/endtoend`, `checkv/endtoend`); otherwise
   write `modules/local/<tool>/main.nf`, one process per command.
2. **Write the component** to its stage's `take:`/`emit:` contract, with the
   header `// Component: <name> · stage: <stage> · status: ready`. Copy
   `components/baqlava/` for a read-based profiler, `components/assembly/` for
   an assembler.
3. **Register it**: an entry in `conf/components.json`, the name in the
   `components`/`only` choices in `nextflow_schema.json`, and an include plus an
   `if (on('<name>'))` block in its stage in `workflows/hvp.nf`. A tool for a
   stage that does not exist yet (virus identification onwards) adds the stage
   here too.
4. **Give it resources and software**: a `withName:` block in
   `conf/base.config`, and its module or container in
   `conf/profiles/harvard_rc.config`; database paths in
   `conf/databases/harvard_rc.config`.
5. **Check and draw**: `bin/make_diagrams.py --check` (CI runs it), then
   `bin/make_diagrams.py --render`, and mark the box blue in
   `docs/diagrams/plan.mmd`. Run it with `hvp --components kneaddata,<name> ...`,
   then `hvp demo` again to see nothing else changed.

A **Nextflow plugin** is not a way to package a tool: plugins add Groovy
functions, channel factories or executors to Nextflow itself. A component can
use one (step 3 of the full guide), but the tool still runs from a module.
[docs/architecture.md](docs/architecture.md#adding-a-component) has the full
guide and the stage contracts.

## nf-core and Nextflow plugins

- **nf-core library.** `subworkflows/nf-core/` holds `utils_nextflow_pipeline`,
  `utils_nfcore_pipeline` and `utils_nfschema_plugin`, installed from
  [nf-core/modules](https://github.com/nf-core/modules) and pinned in
  `modules.json`. Update them with `nf-core subworkflows update`. nf-core tool
  modules go in `modules/nf-core/` (`nf-core modules install <tool>`).
- **Nextflow plugins.** Every plugin the pipeline loads is declared in the
  `plugins { }` block of `nextflow.config`: nf-schema, plus any plugin a
  component is built on. A component lists the plugins it needs in
  `conf/components.json`, and CI checks they're declared. For a one-off plugin,
  use `-plugins nf-<name>@<version>`.

See [docs/architecture.md](docs/architecture.md#adding-a-component) for the
three ways to implement a component: nf-core module, local module or Nextflow
plugin.

## Layout

```
main.nf                                  entry: init → BIOBAKERY_HVP → completion
workflows/hvp.nf                         the orchestrator (three stages)
subworkflows/nf-core/                    nf-core utility subworkflows (pinned in modules.json)
subworkflows/local/
  utils_hvp_pipeline/                    init/completion on the nf-core utils; input channel; component registry
  components/<name>/main.nf              one component each: kneaddata, baqlava, assembly
  read_input/ taxonomic_profiling/ functional_profiling/   shared building blocks
modules/local/<tool>/main.nf             one process per tool invocation
conf/components.json                     the component registry (stages, status, plugins)
modules.json                             nf-core modules/subworkflows and their pinned commits
conf/params.config                       every parameter's default
conf/base.config                         default resources per process
conf/profiles/, conf/databases/          per-site runtime and database paths
nextflow_schema.json                     parameter schema (nf-schema)
bin/hvp                                  launcher: nextflow run main.nf -profile harvard_rc ...; `hvp demo`
bin/make_diagrams.py                     generates the diagram and tables above
docs/roadmap.md, docs/diagrams/plan.*    the plan: tools integrated and tools left
containers/hvp/                          pinned conda envs + Dockerfile, one image per tool stack
```

## Configuration

Settings are layered. Later layers win:

1. `conf/params.config`: every parameter's default
2. `conf/base.config`: default resources, capped by `--max_memory/cpus/time`
3. `conf/profiles/<site>.config`: executor, queue and tool modules (`-profile`)
4. `conf/databases/<site>.config`: database paths for that site (`-profile`)
5. `-params-file my-run.yaml`: this run (`conf/harvard_rc.yaml` is a template)
6. `--param value` on the command line

Profiles: `harvard_rc` (FASRC, SLURM + hutlab modules), `tufts_hpc` (SLURM +
Apptainer), `local`, and `amazon` (incomplete). Where each tool's software comes
from is in [docs/dependencies.md](docs/dependencies.md).

## Requirements and reproducibility

On FASRC everything is in place: `hutlab load rocky8/hvp_nextflow` gives
Nextflow 25.10.4 on JDK 25, and the `harvard_rc` profile loads one hutlab
module per tool stack and points at the lab's databases. Anyone in the lab
gets the same tools and databases, and each run writes the versions it used
to `<outdir>/pipeline_info/pipeline_log.txt`.

Elsewhere, nothing is provided yet: no process declares a container, so the
`local` and `tufts_hpc` profiles run whatever is on `PATH`, and the databases
have to be downloaded and passed with `--host_genome`, `--metaphlan_db`,
`--humann_db` and `--phylophlan_path`. Every tool, library and database, with
the version that runs on FASRC, is listed in
[docs/dependencies.md](docs/dependencies.md#full-requirements-list); that list
and [containers/hvp/](containers/hvp/README.md) builds one image per tool
stack from it (not yet built or wired into a profile). The assembly R library
is pinned to exact versions in `bin/scripts/r_libs.lock`.

## Output

```
<outdir>/
  kneaddata/        clean reads, read count table
  metaphlan/        per-sample and merged taxonomic profiles
  humann/           gene families, pathways, ECs, merged tables
  baqlava/          per-sample viral profiles
  assembly/         contigs and contig depths
  bins/ checkm/ phylophlan/ sgbs/ abundance_*/   MAGs, quality, placement, SGB clusters
  pipeline_info/    pipeline_log.txt (versions, databases, components), timeline, report, trace
```

## Testing

```sh
bin/make_diagrams.py --check         # registry, code and docs agree (Python only)
bin/check_profile_resources.py       # no profile drops a resource request
sbatch tests/submit_tests.sh         # integration suite on FASRC (tools + databases)
```

CI runs the first two plus `nextflow run -preview` for the default, read-only,
no-QC and `--only` selections. That builds the whole graph without running a task.

## History

Forked from biobakery-nextflow 0.0.4; see [HISTORY.md](HISTORY.md).
