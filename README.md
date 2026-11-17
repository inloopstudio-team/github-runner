# github-runner

Custom self-hosted GitHub Actions runner image for the Inloop Studio organization, deployed as the `github-runner` Railway service.

The image is based on a pinned `myoung34/github-runner:<version>-ubuntu-jammy` tag and adds the Rails CI toolchain plus local PostgreSQL. Railway containers are non-privileged, so workflows start a throwaway PostgreSQL cluster in `/tmp` instead of using Docker service containers.

A startup wrapper removes stale local registration files before delegating to the upstream entrypoint. This prevents restart loops when Railway restarts a container after deregistration was interrupted.

## Required service variables

- `APP_ID` and `APP_PRIVATE_KEY`, or an equivalent supported GitHub credential
- `RUNNER_SCOPE=org`
- `ORG_NAME=inloopstudio-team`
- `LABELS=self-hosted,railway`
- `EPHEMERAL=true`
- `DISABLE_AUTO_UPDATE=true`
- `UNSET_CONFIG_VARS=false`
- `GITHUB_HOST=github.com`

Ephemeral mode ensures GitHub never assigns a second job to a runner with residue from the first. Railway recreates capacity according to the autoscaler replica target. Configuration credentials must remain available to the upstream signal handler so idle scale-down can deregister the runner cleanly.

## Runner version

Auto-update is disabled, so GitHub stops sending jobs to the runner once its version falls too far behind (about 30 days after a newer release). The containers then exit with `Runner version vX is deprecated and cannot receive messages`, and jobs stay queued. To upgrade, bump the tag in `Dockerfile` to the latest `myoung34/github-runner` `*-ubuntu-jammy` release and redeploy the Railway service.

## Toolchain

- Ubuntu 22.04
- Ruby installed per job by `ruby/setup-ruby`
- Node.js 22 and Yarn 1
- PostgreSQL, build-essential, Autotools/libtool, libvips, libpq, SQLite, and libsodium development packages


## Agency agent toolchain

The image bakes the [pi](https://github.com/earendil-works/pi-coding-agent)
coding agent plus two metering extensions so headless agent runs produce
billable, notarized evidence without per-job installs:

- **pi** — installed globally via npm (`@earendil-works/pi-coding-agent@0.83.0`).
- **pi-ledger** (`npm:@monotykamary/pi-ledger`) — meters agent
  turns into a per-session sidecar JSONL and seals it with a hash chain plus an
  Ed25519 signature (`docs/notarization.md` in that repo).
- **pi-tps** (`npm:@monotykamary/pi-tps`) — high-fidelity generation/stall
  telemetry that pi-ledger consumes when present.

Extensions live in `/etc/pi-agency/agent` so any runtime user can seed them:
workflows `source /usr/local/bin/agency-env.sh`, which fails fast unless
`PI_LEDGER_IDENTITY_B64` (base64 32-byte Ed25519 seed, the agency CI attestation
identity) is present, copies the baked extensions into `$HOME/.pi/agent` when
empty, and exports `AGENCY_LEDGER_SESSION_DIR` (the sidecar directory). The
calling workflow runs pi headless, opens its PR, and POSTs the session sidecar
to the studio-issued `upload_url` with a bearer `upload_token` — the dispatch
contract is specified in `app.inloop.studio/docs/serverless_agency_protocol.md`.
Registering the identity's `kid` in app.inloop.studio admin (LedgerIdentity) is
what makes runner-produced sessions attestable; unsigned runs are rejected
server-side.

This changes nothing about runner registration or scaling: replicas stay
ephemeral, registration still flows through `runner-entrypoint.sh`, and the
autoscaler needs no awareness of agency jobs.
## Validation

```sh
bash -n runner-entrypoint.sh
docker build -t github-runner:local .
```
