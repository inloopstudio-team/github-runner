# github-runner (custom image)

Custom self-hosted GitHub Actions runner image for the Inloop Studio org, deployed as the github-runner Railway service in the github-runner project.

Built on myoung34/github-runner, which registers and runs the runner from env vars. This image adds the Rails CI toolchain and a local Postgres so GitHub Actions services containers are not needed (Railway containers are non-privileged; Docker-in-Docker / service containers cannot run).

Expected service variables (unchanged from the base image):
- ACCESS_TOKEN: GitHub fine-grained PAT with org permission Self-hosted runners: Read and write
- RUNNER_SCOPE: org
- ORG_NAME: inloopstudio-team
- LABELS: self-hosted,railway
- EPHEMERAL: true
- GITHUB_HOST: github.com

Local Postgres: each job starts a throwaway Postgres cluster in /tmp via initdb (trust auth) in a Start Postgres workflow step, then uses DATABASE_URL postgres://postgres:postgres@localhost:5432. Fresh DB per ephemeral runner; no Docker, no shared state.

Toolchain: Ruby (installed per-job by ruby/setup-ruby@v1 from .ruby-version), Node 20 + yarn 1, build-essential, libvips, libpq/libsqlite3 dev, postgresql.
