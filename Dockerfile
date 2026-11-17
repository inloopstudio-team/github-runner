# Custom self-hosted GitHub Actions runner image for the Inloop Studio org.
#
# Base: myoung34/github-runner:ubuntu-jammy (Ubuntu 22.04) registers/runs the
# runner via env vars (ACCESS_TOKEN, ORG_NAME, RUNNER_SCOPE, LABELS, EPHEMERAL,
# GITHUB_HOST). Jammy (not focal) so prebuilt Ruby 3.4's libssl3/libffi8 are present.
# This image adds the Rails CI toolchain + a local Postgres so GitHub Actions
# services: containers are not needed (Railway containers are non-privileged).
# Postgres is started per-job by a Start Postgres workflow step (initdb /tmp, trust auth).
# Pinned: with DISABLE_AUTO_UPDATE GitHub rejects runners ~30 days after a newer
# release ("Runner version ... is deprecated"), so bump this tag and redeploy monthly.
FROM myoung34/github-runner:2.338.2-ubuntu-jammy

USER root
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl gnupg tar xz-utils unzip git build-essential autoconf automake libtool libssl-dev libreadline-dev zlib1g-dev libyaml-dev libffi-dev libxml2-dev libxslt1-dev libglib2.0-dev libvips-dev libpq-dev libsqlite3-dev libsodium-dev postgresql postgresql-contrib tzdata && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - && apt-get install -y --no-install-recommends nodejs && npm install -g yarn@1.22.22 && rm -rf /var/lib/apt/lists/*

# Agency agent toolchain: the pi coding agent plus the pi-ledger (billing
# notarization) and pi-tps (telemetry) extensions, baked for headless dispatch
# workflows (see discovery-inloop-runway/.github/workflows/agent-dispatch.yml).
# Extensions are installed into /etc/pi-agency/agent so any runtime user can seed
# them into their own config via /usr/local/bin/agency-env.sh.
ENV PI_TELEMETRY=0
RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent@0.83.0 \
 && PI_CODING_AGENT_DIR=/etc/pi-agency/agent pi install npm:@monotykamary/pi-ledger \
 && PI_CODING_AGENT_DIR=/etc/pi-agency/agent pi install npm:@monotykamary/pi-tps \
 && chmod -R a+rX /etc/pi-agency

COPY agency-env.sh /usr/local/bin/agency-env.sh
RUN chmod +x /usr/local/bin/agency-env.sh

COPY runner-entrypoint.sh /runner-entrypoint.sh
RUN chmod +x /runner-entrypoint.sh

ENTRYPOINT ["/runner-entrypoint.sh"]
CMD ["./bin/Runner.Listener", "run", "--startuptype", "service"]
