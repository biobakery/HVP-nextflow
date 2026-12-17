#!/bin/bash
# Rebuild the R library that rocky8/biobakery_workflows/3.2 searches first, which
# the assembly R steps need (sgb_cluster: mash_clusters.R, merge_tax_abundance:
# merge_tax_and_abundance.R; the anadama2 assembly workflow runs the same two).
#
#   sbatch -p huttenhower -c 4 --mem 8G -t 2:00:00 bin/scripts/install_r_libs.sh [dest]
#
# Installs exactly the versions in r_libs.lock (next to this script), in its
# order, from CRAN source tarballs (current release or CRAN's archive), under
# R/4.5.1-fasrc01, the R the module loads. The lock was written from the
# library built on 2026-12-17; to move to newer versions, build into a new
# directory with install.packages(), test, and regenerate the lock from it.
#
# dest defaults to the path the module prepends to R_LIBS. Build into a new
# directory and swap it in, so jobs that already loaded the module keep working.
#
# Why this library exists: the shared R_LIBS trees the module stacks were built
# under R 4.2-4.6, and rlang, vctrs, dplyr, tidyr, tibble, data.table and
# stringr no longer load from them under R 4.5.1.
set -euo pipefail

here="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
dest="${1:-/n/lab_storage/huttenhower_lab/tools/biobakery_workflows/rocky8/assembly_depends/R_LIBS_R-4.5.1}"
lock="${R_LIBS_LOCK:-${here}/r_libs.lock}"
cran="https://cloud.r-project.org/src/contrib"

# On FASRC, R 4.5.1 comes from a module; elsewhere (e.g. the container build)
# the R on PATH is used and must be 4.5.1.
if command -v module >/dev/null 2>&1; then module load R/4.5.1-fasrc01; fi
mkdir -p "${dest}"

# Only this library and R's own: nothing from R_LIBS or the user's library
# can shadow a package with a build for another R.
export R_LIBS="${dest}" R_LIBS_USER="${dest}" R_LIBS_SITE=""

Rscript - "${lock}" "${dest}" "${cran}" <<'EOF'
args <- commandArgs(TRUE); lock <- args[1]; dest <- args[2]; cran <- args[3]
pins <- read.table(lock, sep = "\t", comment.char = "#", col.names = c("pkg", "version"),
                   colClasses = "character")
for (i in seq_len(nrow(pins))) {
  p <- pins$pkg[i]; v <- pins$version[i]
  have <- tryCatch(as.character(packageVersion(p, lib.loc = dest)), error = function(e) "")
  if (have == v) next
  tarball <- sprintf("%s_%s.tar.gz", p, v)
  local <- file.path(tempdir(), tarball)
  ok <- FALSE
  for (url in c(file.path(cran, tarball), file.path(cran, "Archive", p, tarball))) {
    if (!inherits(try(download.file(url, local, quiet = TRUE), silent = TRUE), "try-error")) { ok <- TRUE; break }
  }
  if (!ok) stop("cannot download ", tarball, " from CRAN or its archive")
  install.packages(local, lib = dest, repos = NULL, type = "source")
  if (as.character(packageVersion(p, lib.loc = dest)) != v) stop(p, " did not install at ", v)
}
for (p in c("data.table","docopt","doParallel","dplyr","stringr","tibble","tidyr"))
  suppressPackageStartupMessages(library(p, character.only = TRUE, lib.loc = dest))
cat(nrow(pins), "packages at their locked versions; all load under", R.version.string, "\n")
EOF
chmod -R g+w "${dest}" 2>/dev/null || true
