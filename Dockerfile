# Custom self-hosted GitHub Actions runner image for the Inloop Studio org.
#
# Base: myoung34/github-runner registers/runs the runner via env vars
# (ACCESS_TOKEN, ORG_NAME, RUNNER_SCOPE, LABELS, EPHEMERAL, GITHUB_HOST).
# This image adds the Rails CI toolchain + a local Postgres so GitHub Actions
# services: containers are not needed (Railway containers are non-privileged,
# so Docker-in-Docker / service containers cannot run).
# Postgres is started per-job by a Start Postgres workflow step (initdb /tmp, trust auth).
FROM myoung34/github-runner:ubuntu-jammy

USER root
ENV DEBIAN_FRONTEND=noninteractive

# Rails CI toolchain: build deps, Ruby runtime/dev libs, vips, pg client+server, tzdata.
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl gnupg tar xz-utils unzip git build-essential libssl-dev libreadline-dev zlib1g-dev libyaml-dev libffi-dev libxml2-dev libxslt1-dev libglib2.0-dev libvips-dev libpq-dev libsqlite3-dev postgresql postgresql-contrib tzdata && rm -rf /var/lib/apt/lists/*

# Node 20 + yarn 1 (classic) for Vite. Guarantees yarn is on PATH for
# actions/setup-node cache: yarn detection and the yarn install step.
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && apt-get install -y --no-install-recommends nodejs && npm install -g yarn@1.22.22 && rm -rf /var/lib/apt/lists/*

# Entrypoint is inherited from the base image (runner registration + run).
