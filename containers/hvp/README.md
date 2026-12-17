# HVP-nextflow containers

One image per tool stack, pinned to the versions that run on FASRC. The full
list, with where each version comes from, is in
[docs/dependencies.md](../../docs/dependencies.md#full-requirements-list).

| Target | Component(s) | Main tools |
|---|---|---|
| `kneaddata` | kneaddata | KneadData 0.12.4, bowtie2 2.5.5, Trimmomatic 0.33, FastQC 0.11.4 |
| `profiling` | baqlava | MetaPhlAn 4.0.6, HUMAnN 4.0.0a1 (+ FASRC patch), BAQLaVa 1.2.0-devel (`3014f18`), DIAMOND 2.0.15, bowtie2 2.2.8, biobakery_workflows 3.2 (`8e68006`) |
| `assembly` | assembly | MEGAHIT 1.2.9, bowtie2 2.5.5, MetaBAT2 2.17, samtools 1.18, Mash 2.2, FastANI 1.33, CheckM2 1.1.0, PhyloPhlAn 3.2.1, assembly-stats 1.0.1, Python 3.10 (numpy, pandas, pysam, multiprocess), R 4.5.1 + `bin/scripts/r_libs.lock` |

Build from the repository root:

```sh
docker build -f containers/hvp/Dockerfile --target kneaddata -t hvp-kneaddata .
docker build -f containers/hvp/Dockerfile --target profiling -t hvp-profiling .
docker build -f containers/hvp/Dockerfile --target assembly  -t hvp-assembly  .
```

## Files

- `Dockerfile`: the three targets.
- `envs/*.yml`: one pinned conda env per stack. Usable without Docker too:
  `micromamba create -f envs/kneaddata.yml`.
- `wrap.sh`: puts a tool's commands on `PATH` when the tool lives in its own
  env (see below).
- `humann-4.0.0a1-fasrc.patch`: the two local changes the FASRC HUMAnN 4 build
  carries over PyPI 4.0.0a1: `prescreen.py` accepts MetaPhlAn vOct22 profile
  headers and runs MetaPhlAn `--offline`; `MinPath12hmp.py` skips glpsol when no
  family maps to a pathway.

## Why some tools have their own env

On FASRC each tool is a separate install, so their library pins never meet.
In one conda env they do: samtools 1.18 and Mash 2.2 need zlib < 1.3, which
bowtie2 2.5.5 cannot use; FastANI 1.33 needs gsl 2.7; R 4.5.1, CheckM2 and
PhyloPhlAn pin their own Python or libraries; bowtie2 2.2.8 needs Python ≤ 3.5,
MetaPhlAn 3.10. Each of these gets `envs/<name>.yml`, and `wrap.sh` writes a
`/opt/hvp/bin/<command>` that runs it in that env.

## Differences from FASRC

| What | FASRC | Container | Why |
|---|---|---|---|
| bowtie2 for MetaPhlAn / HUMAnN | 2.2.3 / 2.2.9 | 2.2.8 | neither is on bioconda; 2.2.8 is the newest 2.2 |
| glpsol (HUMAnN MinPath) | GLPK 4.6 | conda-forge GLPK | 4.6 is not packaged; the MinPath patch handles both |
| Databases | lab paths | not included | mount them and pass the paths |

## Status

Checked on 2026-12-17 with a conda dry-run solve: `kneaddata.yml`,
`checkm2.yml`, `phylophlan.yml`, `samtools.yml`, `fastani.yml` and `r.yml`
resolve at these pins. `assembly.yml`, `mash.yml`, `profiling.yml` and
`bowtie2-2.2.yml` were split out after the first solves failed and have not
been solved on their own yet, and no image has been built (FASRC has no
Docker). The first `docker build` of each target is the test; the `RUN …
--version` lines at the end of each target fail the build if a tool is missing.

Nextflow does not use these images yet: no profile sets a per-process
`container`. Wiring that up is the next step.
