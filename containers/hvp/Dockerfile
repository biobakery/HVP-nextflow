# HVP-nextflow software, one image per tool stack, pinned to the versions that
# run on FASRC (docs/dependencies.md#full-requirements-list). Build from the
# repository root, one target per stack:
#
#   docker build -f containers/hvp/Dockerfile --target kneaddata -t hvp-kneaddata .
#   docker build -f containers/hvp/Dockerfile --target profiling -t hvp-profiling .
#   docker build -f containers/hvp/Dockerfile --target assembly  -t hvp-assembly  .
#
# No databases are included: mount them and pass their paths (--host_genome,
# --metaphlan_db, --humann_db, --phylophlan_path, CHECKM2DB). See README.md.
#
# Tools whose pinned version needs library versions the rest of a stack cannot
# share get their own conda env under /opt/conda/envs/<env>; a wrapper in
# /opt/hvp/bin, first on PATH, runs each of their commands in that env.

FROM mambaorg/micromamba:1.5.8 AS base
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends procps patch git ca-certificates \
 && rm -rf /var/lib/apt/lists/*
ARG MAMBA_DOCKERFILE_ACTIVATE=1
ENV PATH=/opt/hvp/bin:/opt/conda/bin:${PATH}
COPY containers/hvp/wrap.sh /usr/local/bin/wrap
WORKDIR /data


# ── kneaddata component: KneadData 0.12.4, bowtie2 2.5.5, Trimmomatic 0.33, FastQC 0.11.4
FROM base AS kneaddata
COPY containers/hvp/envs/kneaddata.yml /tmp/
RUN micromamba install -y -n base -f /tmp/kneaddata.yml && micromamba clean -afy \
 && kneaddata --version && bowtie2 --version | head -1


# ── baqlava component: MetaPhlAn 4.0.6, HUMAnN 4.0.0a1 (FASRC patch), BAQLaVa 1.2.0-devel,
#    DIAMOND 2.0.15, bowtie2 2.2.8, plus the biobakery_workflows 3.2 count scripts.
FROM base AS profiling
COPY containers/hvp/envs/profiling.yml containers/hvp/envs/bowtie2-2.2.yml /tmp/
RUN micromamba install -y -n base -f /tmp/profiling.yml \
 && micromamba create -y -n bowtie2-2.2 -f /tmp/bowtie2-2.2.yml \
 && micromamba clean -afy \
 && wrap bowtie2-2.2 bowtie2 bowtie2-build bowtie2-inspect bowtie2-align-s bowtie2-align-l
COPY containers/hvp/humann-4.0.0a1-fasrc.patch /tmp/
# HUMAnN 4 is on PyPI only; the patch makes it the FASRC build (vOct22 prescreen,
# MinPath empty-LP guard). BAQLaVa 1.2.0-devel and biobakery_workflows 3.2 are
# not released: these are the commits the FASRC modules were installed from.
RUN pip install --no-cache-dir humann==4.0.0a1 \
 && cd "$(python -c 'import humann, os; print(os.path.dirname(os.path.dirname(humann.__file__)))')" \
 && patch -p1 < /tmp/humann-4.0.0a1-fasrc.patch \
 && pip install --no-cache-dir "git+https://github.com/biobakery/baqlava@3014f187031254853c8e491084a66fa02606cf51" \
 && pip install --no-cache-dir "git+https://github.com/biobakery/biobakery_workflows@8e6800689169863b6cc5b52c9d3188c058fffdb2" \
 && humann --version && baqlava --version && metaphlan --version && bowtie2 --version | head -1


# ── assembly component: MEGAHIT 1.2.9, bowtie2 2.5.5, MetaBAT2 2.17, assembly-stats,
#    samtools 1.18, Mash 2.2, FastANI 1.33, CheckM2 1.1.0, PhyloPhlAn 3.2.1, R 4.5.1
FROM base AS assembly
COPY containers/hvp/envs/assembly.yml containers/hvp/envs/samtools.yml \
     containers/hvp/envs/mash.yml containers/hvp/envs/fastani.yml containers/hvp/envs/r.yml \
     containers/hvp/envs/checkm2.yml containers/hvp/envs/phylophlan.yml /tmp/
RUN micromamba install -y -n base -f /tmp/assembly.yml \
 && for e in samtools mash fastani r checkm2 phylophlan; do micromamba create -y -n $e -f /tmp/$e.yml; done \
 && micromamba clean -afy \
 && wrap samtools samtools \
 && wrap mash mash \
 && wrap fastani fastANI \
 && wrap r R Rscript \
 && wrap checkm2 checkm2 \
 && wrap phylophlan phylophlan phylophlan_assign_sgbs phylophlan_assign_sgbs_legacy phylophlan_setup_database
# R packages at the exact versions in r_libs.lock, as on FASRC.
COPY bin/scripts/install_r_libs.sh bin/scripts/r_libs.lock /opt/hvp/
RUN micromamba run -n r bash /opt/hvp/install_r_libs.sh /opt/R_LIBS && rm -rf /tmp/Rtmp*
ENV R_LIBS=/opt/R_LIBS
RUN megahit --version && samtools --version | head -1 && mash --version && fastANI --version \
 && checkm2 --version && phylophlan_assign_sgbs_legacy --version \
 && Rscript -e 'library(dplyr); library(data.table)'
