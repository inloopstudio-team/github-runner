# github-runner

Custom self-hosted GitHub Actions runner image for the Inloop Studio organization, deployed as the `github-runner` Railway service.

The image is based on `myoung34/github-runner:ubuntu-jammy` and adds the Rails CI toolchain plus local PostgreSQL. Railway containers are non-privileged, so workflows start a throwaway PostgreSQL cluster in `/tmp` instead of using Docker service containers.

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

## Toolchain

- Ubuntu 22.04
- Ruby installed per job by `ruby/setup-ruby`
- Node.js 20 and Yarn 1
- PostgreSQL, build-essential, libvips, libpq, SQLite, and libsodium development packages

## Validation

```sh
bash -n runner-entrypoint.sh
docker build -t github-runner:local .
```
