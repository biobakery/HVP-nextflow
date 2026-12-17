# Tests

```
tests/
├── run_tests.sh              the integration suite (needs tools, databases, SLURM)
├── submit_tests.sh           run it as a SLURM job
└── data/
    ├── rawfastq/             two paired-end samples, sub-sampled ECHO reads
    ├── single_end_rawfastq/  one single-end file, plus the bioBakery tutorial demo sample
    └── tutorial_output/      reference output from the upstream tutorial run (KneadData,
                              MetaPhlAn, HUMAnN, BAQLaVa) for HD32R1_subsample
```

`tests/results/` and `tests/work/` are created by a run and gitignored.

## What is checked where

| Check | Needs | Where |
|---|---|---|
| Registry, component files, orchestrator and docs agree | Python | `bin/make_diagrams.py --check`, CI |
| No site profile drops a resource request | Nextflow | `bin/check_profile_resources.py`, CI |
| Every `--components` / `--only` selection builds a valid graph | Nextflow | `nextflow run -preview`, CI |
| Components produce the right output on real data | tools, databases, SLURM | `tests/run_tests.sh` |

## The integration suite

```bash
cd /path/to/HVP-nextflow
bash tests/run_tests.sh                                  # on a login node, submits SLURM jobs
mkdir -p tests/results && sbatch tests/submit_tests.sh   # or as one batch job
```

The cases are listed at the top of `run_tests.sh`: BAQLaVa with and without
KneadData, the assembly component, `--only`, and an unknown component name
being refused at launch. The assembly cases need the simulated MAG fixture
(`$ASSEMBLY_FIXTURE`, default
`/n/lab_storage/huttenhower_lab/tools/hvp-nextflow/test_data/assembly`) and are
skipped without it.

The assembly runs write several GB: send results and work to scratch with
`HVP_TEST_DIR`, and the job log with `-o`:

```sh
HVP_TEST_DIR=/n/netscratch/huttenhower_lab/Lab/Users/$USER/hvp_tests \
  sbatch --export=ALL -o /n/netscratch/huttenhower_lab/Lab/Users/$USER/hvp_tests/slurm_%j.out \
  tests/submit_tests.sh
```
