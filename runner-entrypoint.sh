#!/usr/bin/env bash
set -euo pipefail

runner_dir=/actions-runner
stale_files=(.runner .credentials .credentials_rsaparams)
stale=false

for file in "${stale_files[@]}"; do
  if [[ -e "${runner_dir}/${file}" ]]; then
    stale=true
    break
  fi
done

if [[ "${stale}" == true ]]; then
  echo "Removing stale local runner registration before startup"
  for file in "${stale_files[@]}"; do
    rm -f "${runner_dir}/${file}"
  done
fi

exec /entrypoint.sh "$@"
