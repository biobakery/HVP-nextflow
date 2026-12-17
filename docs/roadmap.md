# Roadmap: what HVP runs today, and what is left

![HVP plan](diagrams/plan.png)

Blue boxes are on `main` and run today; dashed boxes are planned. The figure is
`diagrams/plan.mmd`, written by hand. The figure of what `main` actually wires
up is `diagrams/architecture.png`, generated from `conf/components.json`
(see [architecture.md](architecture.md)).

## Integrated: the tools HVP shares with bioBakery workflows

| Stage | Component | Tools | FASRC environment (`-profile harvard_rc`) |
|---|---|---|---|
| 1 · Read QC & host removal | `kneaddata` | KneadData 0.12.4 (Trimmomatic, bowtie2 2.5.5) | `rocky8/kneaddata/0.12.4-devel` + bowtie2 2.5.5 |
| 2 · Read-based profiling | `baqlava` | MetaPhlAn 4.0.6 (`mpa_vOct22_CHOCOPhlAnSGB_202403`) | `rocky8/metaphlan/4.0.6_vOct22_fixed` |
| | | HUMAnN 4.0-alpha-1-final | `rocky8/humann/4.0-alpha-1-final` |
| | | BAQLaVa 1.2.0-devel | `rocky8/baqlava/1.2.0-devel` |
| 3 · De novo assembly | `assembly` | MEGAHIT, MetaBAT2, CheckM2, PhyloPhlAn, Mash | `rocky8/biobakery_workflows/3.2` |

Each is a component in `subworkflows/local/components/<name>/` built from local
modules in `modules/local/`, ported from biobakery-nextflow. Exact versions of
every run are written to `<outdir>/pipeline_info/pipeline_log.txt`.

Fixed 2026-12-17: the assembly component's R steps failed on FASRC because
the shared R libraries stacked by `rocky8/biobakery_workflows/3.2` mixed builds
from R 4.2-4.6 (`rlang`, `vctrs`, `dplyr`, ... would not load under the
module's R 4.5.1). The module now searches a clean R 4.5.1 library first
(built by `bin/scripts/install_r_libs.sh`), which fixes the anadama2 and
biobakery-nextflow assembly workflows as well.

## Left to integrate

| Stage | Component | Tool | Notes |
|---|---|---|---|
| 2 · Read-based profiling | `phanta` | Phanta (Kraken2 + Bracken) | Being ported by Jess on branch `jw_phanta`, in the pre-orchestrator layout; needs its database staged on FASRC and its container pushed. |
| 2 · Read-based profiling | `sylph` | Sylph | |
| 3 · De novo assembly | `metaspades` | metaSPAdes | nf-core module `spades` |
| 4 · Virus identification | `genomad` | geNomad | nf-core module `genomad/endtoend`; first component of a new stage that reads `contigs` |
| 4 · Virus identification | `cenote_taker3` | Cenote-Taker 3 | |
| 5 · Decontamination & curation | `checkv_contamination` | CheckV | nf-core module `checkv/endtoend`; new chain stage |
| 5 · Decontamination & curation | `circular_contigs` | tr-trimmer, reorient-circular-seq | |
| 5 · Decontamination & curation | `virus_rename` | to be designed | likely an HVP script as a local module |
| 6 · Completeness & taxonomy | `checkv_completeness` | CheckV | new stage that reads curated genomes |
| 6 · Completeness & taxonomy | `virus_taxonomy` | MMseqs2 (ICTV) | nf-core module `mmseqs/*` |

Host scrubbing (sra-human-scrubber) is no longer in the plan: KneadData already
removes host reads.

Stages 4–6 do not exist in `workflows/hvp.nf` yet; the first component of each
adds its stage. [architecture.md](architecture.md#adding-a-component) has the
steps, and the README has the short version.
