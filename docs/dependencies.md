# Dependencies

Where every step's software comes from, and which versions are pinned together
on purpose. The companion to [`docs/architecture.md`](architecture.md),
which says how the pipeline is put together; this page says what it needs to run.

The pipeline itself declares no dependencies: a process runs whatever is on
`PATH` when its task starts. What puts it there is site-specific, so it lives in
the profile — `conf/profiles/<site>.config` — and nowhere else.

## How a process gets its software

| Site | `-profile` | Mechanism |
|---|---|---|
| Harvard FASRC (Cannon) | `harvard_rc` | a `beforeScript` per process group, loading hutlab environment modules |
| Tufts HPC | `tufts_hpc` | tools on `PATH`, or Apptainer where a process declares a `container` |
| This machine | `local` | tools on `PATH` |
| AWS Batch | `amazon` | per-process containers — **incomplete**, six processes only |

Harvard is the only site where the whole pipeline is wired up. There, one Groovy
variable per software stack is defined at the top of the profile and referenced
by the process groups, so a version is changed in one line:

| Stack variable | hutlab module | Provides |
|---|---|---|
| `env_kneaddata` | `rocky8/kneaddata/0.12.4-devel` + bowtie2 2.5.5 (`tools/bowtie2/v2.5.5`) | `kneaddata`, `kneaddata_read_count_table`, `bowtie2` |
| `env_metaphlan` | `rocky8/metaphlan/4.0.6_vOct22_fixed` | `metaphlan`, `merge_metaphlan_tables.py` |
| `env_humann` | `rocky8/humann/4.0-alpha-1-final` | `humann` and its `humann_*_table` helpers; auto-loads MetaPhlAn |
| `env_baqlava` | `rocky8/baqlava/1.2.0-devel` | `baqlava`; auto-loads HUMAnN 4, anadama2, MetaPhlAn |
| `env_biobakery` | `rocky8/biobakery_workflows/3.2` | everything below |

`rocky8/biobakery_workflows/3.2` carries two unrelated groups of dependencies,
which is why so many processes load it:

1. **The assembly tools** — MEGAHIT, bowtie2, samtools, MetaBAT2,
   `jgi_summarize_bam_contig_depths`, CheckM2, PhyloPhlAn, Mash, FastANI,
   assembly-stats — plus the `CHECKM2DB` and `PHYLOPHLAN_PATH` variables. Taking
   them all from one module keeps the assembly component on exactly the
   stack `biobakery_workflows assembly` uses.
2. **Scripts that ship with `biobakery_workflows` rather than with a tool**:
   `count_features.py`, `get_counts_from_humann_logs.py`, `humann_join_tables`.

## Full requirements list

Everything a run uses on FASRC, with the versions that ran there on 2026-12-17
(the integration suite and `hvp demo`). This is the list to reproduce
elsewhere, e.g. in containers. A run records the tool versions it used in
`<outdir>/pipeline_info/pipeline_log.txt`.

**Pipeline runtime**

| Requirement | Version | Pinned in |
|---|---|---|
| Nextflow | ≥ 25.10.4 (tested 25.10.4) | `nextflow.config` (`nextflowVersion`) |
| Java | 17–25 (tested 25.0.5) | — |
| nf-schema plugin | 2.7.3 | `nextflow.config` (`plugins`) |
| nf-core utils subworkflows | commits in `modules.json` | `modules.json` |

**Tools, by component**

| Component | Tool | Version | FASRC source |
|---|---|---|---|
| kneaddata | KneadData | 0.12.4 | `rocky8/kneaddata/0.12.4-devel` |
| kneaddata | bowtie2 | 2.5.5 | `tools/bowtie2/v2.5.5`, first on `PATH` |
| kneaddata | Trimmomatic (bundled), FastQC | 0.33, 0.11.4 | `rocky8/kneaddata/0.12.4-devel` |
| baqlava | MetaPhlAn | 4.0.6 | `rocky8/metaphlan/4.0.6_vOct22_fixed` |
| baqlava | HUMAnN | 4.0.0.alpha.1 | `rocky8/humann/4.0-alpha-1-final` |
| baqlava | BAQLaVa | 1.2.0-devel | `rocky8/baqlava/1.2.0-devel` |
| baqlava | `count_features.py`, `get_counts_from_humann_logs.py` | biobakery_workflows 3.2 | `rocky8/biobakery_workflows/3.2` |
| assembly | MEGAHIT | 1.2.9 | `rocky8/biobakery_workflows/3.2` |
| assembly | bowtie2 | 2.5.5 | 〃 |
| assembly | samtools | 1.18 | 〃 |
| assembly | MetaBAT2 (`metabat2`, `jgi_summarize_bam_contig_depths`) | 2.17 | 〃 |
| assembly | CheckM2 | 1.1.0 | 〃 |
| assembly | PhyloPhlAn | 3.2.1 | 〃 |
| assembly | Mash | 2.2 | 〃 |
| assembly | FastANI | 1.33 | 〃 |
| assembly | assembly-stats | 1.0.1 | 〃 |
| assembly | Python 3.10 with numpy 2.2.6, pandas 2.3.3, pysam 0.22.1, multiprocess 0.70.19, setuptools | 3.10.9 | 〃 (for `bin/scripts/`, including the vendored CheckM 1 code) |
| assembly | R with data.table, docopt, doParallel, dplyr, stringr, tibble, tidyr | R 4.5.1; package versions in `bin/scripts/r_libs.lock` | 〃, library built by `bin/scripts/install_r_libs.sh` |

**Databases** (paths in `conf/databases/harvard_rc.config`)

| Used by | Database | Version |
|---|---|---|
| KneadData | human genome, bowtie2 index | `Homo_sapiens_hg38` |
| MetaPhlAn, HUMAnN, BAQLaVa | MetaPhlAn markers | `mpa_vOct22_CHOCOPhlAnSGB_202403` |
| HUMAnN | nucleotide (ChocoPhlAn) | `nucleotide_v4-alpha_final` |
| HUMAnN | protein (UniRef90, EC-filtered) | `humann4_protein_database_filtered_v2019_06` |
| HUMAnN | utility mapping | `utility_mapping_v4-alpha_final` |
| BAQLaVa | viral database | bundled with BAQLaVa 1.2.0 |
| CheckM2 | DIAMOND database | `uniref100.KO.1` |
| PhyloPhlAn | SGB database | `SGB.Jul20` |

Helper tools inside the profiling stack: bowtie2 2.2.3 (MetaPhlAn) and 2.2.9
(HUMAnN, BAQLaVa), DIAMOND 2.0.15, GLPK 4.6 (`glpsol`). HUMAnN is PyPI
4.0.0a1 plus two local patches (`containers/hvp/humann-4.0.0a1-fasrc.patch`).
BAQLaVa 1.2.0-devel is commit `3014f18` of biobakery/baqlava and
biobakery_workflows 3.2 is commit `8e68006` of biobakery/biobakery_workflows,
the commits the FASRC installs were made from.

On FASRC, the hutlab modules are the pin: they hold the versions above
until someone changes a module, and modules ending in `-devel` are meant to
change. `containers/hvp/` builds one image per stack from this list (pinned
conda envs, a Dockerfile, and where it differs from FASRC and why); see its
README.

## A version pin that is not a preference

**The MetaPhlAn / HUMAnN / BAQLaVa triple.** MetaPhlAn `4.0.6_vOct22_fixed` with
`mpa_vOct22_CHOCOPhlAnSGB_202403` is the only combination HUMAnN 4 and BAQLaVa
1.2.0 can both read. HUMAnN 4 cannot yet use the vJan25 database, and
`metaphlan_4/4.2` is built against python3.12, which conflicts with the
python3.10 stack the rest of the profile loads. Change one and all three have to
move. The database halves of the pin are in `conf/databases/harvard_rc.config`;
the module halves are in the profile.

## There are two CheckMs, and they do different jobs

This is the easiest thing in the repo to get wrong, so it is worth stating
plainly.

| | CheckM2 | CheckM 1.2.0 |
|---|---|---|
| Where from | `rocky8/biobakery_workflows/3.2`, on `PATH` as `checkm2` | **vendored** in `bin/scripts/checkm/`, run as `bin/scripts/checkm.py` |
| Used by | `checkm2` (MAG completeness and contamination) | `abundance` (per-sample MAG abundance) |
| Subcommands used | `predict` | `coverage`, `profile` |
| Extra arguments param | `--checkm_predict_options` | `--checkm_coverage_options` |
| Database | `CHECKM2DB`, exported by the module | none — these two subcommands need no reference data |

CheckM2 is a rewrite, not a new version: it dropped the `coverage` and `profile`
subcommands, which is the step the anadama2 assembly workflow uses to turn a
sample's BAM and bins into an abundance table. So quality assessment uses
CheckM2 and abundance uses a trimmed copy of CheckM 1. Both are needed; neither
substitutes for the other.

The vendored copy is a subset — enough for `coverage` and `profile` and nothing
else. It is CheckM 1.2.0, GPLv3; see `bin/scripts/checkm/README.md` and
`bin/scripts/checkm/LICENSE`.

## Other vendored code

| Path | What it is | Why it is here |
|---|---|---|
| `bin/scripts/checkm/` | CheckM 1.2.0, `coverage` and `profile` only | see above |

## Running the pipeline itself

Nextflow 25.10.4 or newer, as the nf-core template requires (nf-schema 2.7 needs
it), and a JDK 17–25. FASRC's only JDK is now `jdk/25.0.5.0.3-fasrc01`
(`jdk/21.0.2-fasrc01` is gone), and the 24.10.4 launcher in the hutlab tools
refuses Java 25, so use the self-contained 25.10.4 build in the lab tree (the
`rocky8/hvp_nextflow` and `rocky8/biobakery_workflows_nextflow` modules load
the same one):

```bash
module load jdk/25.0.5.0.3-fasrc01
export PATH=/n/lab_storage/huttenhower_lab/tools/nextflow/25.10.4/bin:$PATH
unset NXF_VER
```

`bin/make_diagrams.py` needs only Python. `bin/check_profile_resources.py`
needs Nextflow and a JVM but no tools and no databases: it only resolves each
profile with `nextflow config`. CI runs both, plus `nextflow run -preview`,
which builds the whole graph without launching a task.

Running them by hand, with the environment above:

```sh
bin/check_profile_resources.py && bin/make_diagrams.py --check
```
