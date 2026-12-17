#!/bin/bash
# wrap <env> <command>...: put each command on PATH (/opt/hvp/bin), run inside
# the conda env <env>. Used for tools whose pins need their own env.
set -euo pipefail
dir="${WRAP_DIR:-/opt/hvp/bin}"
env="$1"; shift
mkdir -p "${dir}"
for cmd in "$@"; do
    printf '#!/bin/bash\nexec micromamba run -n %s %s "$@"\n' "${env}" "${cmd}" > "${dir}/${cmd}"
    chmod 755 "${dir}/${cmd}"
done
