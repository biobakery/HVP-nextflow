#!/bin/bash
# Rebuild the R library that rocky8/biobakery_workflows/3.2 searches first, which
# the assembly R steps need (sgb_cluster: mash_clusters.R, merge_tax_abundance:
# merge_tax_and_abundance.R; the anadama2 assembly workflow runs the same two).
#
#   sbatch -p huttenhower -c 4 --mem 8G -t 2:00:00 bin/scripts/install_r_libs.sh [dest]
#
# dest defaults to the path the module prepends to R_LIBS. Build into a new
# directory and swap it in, so jobs that already loaded the module keep working.
# The library is built under R/4.5.1-fasrc01, the R
# that rocky8/biobakery_workflows/3.2 loads, and holds only these packages and
# their dependencies. It exists because the shared R_LIBS trees stacked by that
# module were built under R 4.2-4.6 and rlang, vctrs, dplyr, tidyr, tibble,
# data.table and stringr no longer load from them.
set -euo pipefail

dest="${1:-/n/lab_storage/huttenhower_lab/tools/biobakery_workflows/rocky8/assembly_depends/R_LIBS_R-4.5.1}"
pkgs='c("data.table","docopt","doParallel","dplyr","stringr","tibble","tidyr")'

module load R/4.5.1-fasrc01
mkdir -p "${dest}"

# Only this library and R's own: nothing from R_LIBS or the user's library
# can shadow a package with a build for another R.
export R_LIBS="${dest}" R_LIBS_USER="${dest}" R_LIBS_SITE=""
Rscript -e "install.packages(${pkgs}, lib='${dest}', repos='https://cloud.r-project.org', Ncpus=${SLURM_CPUS_PER_TASK:-2})"
Rscript -e "for (p in ${pkgs}) suppressPackageStartupMessages(library(p, character.only=TRUE)); cat('all packages load under', R.version.string, '\n')"
chmod -R g+w "${dest}" 2>/dev/null || true
