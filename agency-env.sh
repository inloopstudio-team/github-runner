#!/usr/bin/env bash
# agency-env.sh - environment contract for attested agency agent runs.
# Source from workflows before running pi:
#
#   source /usr/local/bin/agency-env.sh
#
# Attested agency runs require PI_LEDGER_IDENTITY_B64: a base64 32-byte Ed25519
# seed identifying the agency CI meter. Its public kid must be registered in
# app.inloop.studio (LedgerIdentity records) or uploaded sessions are rejected
# with unknown_ledger_identity. Without it, pi-ledger cannot seal sessions and
# the run is not billable evidence, so we fail fast instead.
set -euo pipefail

: "${PI_LEDGER_IDENTITY_B64:?PI_LEDGER_IDENTITY_B64 is required for attested agency runs (base64 Ed25519 seed)}"
export PI_LEDGER_IDENTITY_B64

# Seed the job user's pi config from the baked agency extensions when empty.
# /etc/pi-agency/agent is read-only for non-root users; pi needs a writable
# config dir for sessions, so copy instead of pointing PI_CODING_AGENT_DIR at it.
if [ ! -d "${HOME}/.pi/agent/git" ] && [ ! -d "${HOME}/.pi/agent/npm" ]; then
  mkdir -p "${HOME}/.pi/agent"
  cp -a /etc/pi-agency/agent/. "${HOME}/.pi/agent/"
fi

# pi-ledger writes one append-only sidecar per session here; the run's evidence
# upload step POSTs the session's file to the studio-provided upload_url.
AGENCY_LEDGER_SESSION_DIR="${XDG_CACHE_HOME:-${HOME}/.cache}/pi-ledger/sessions"
export AGENCY_LEDGER_SESSION_DIR

echo "agency-env: identity present, extensions seeded, sidecars in ${AGENCY_LEDGER_SESSION_DIR}"
