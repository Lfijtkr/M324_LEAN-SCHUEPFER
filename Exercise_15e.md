# Exercise 15e: Docker in CI/CD

## Setup

The existing application is in `Exercise 2/` (with a space), and the CI
tooling and its devDependencies remain in the root package manifest and
lockfile. The separate app manifest has no runtime dependencies; it lists
`nodemon` as a development dependency for polling file changes.
The app prints `1 + 2 = 3` when started and stays running until stopped.
Imports do not start the app, so the existing unit tests can still run.

## Task 1: Production Image

`npm ci --omit=dev` installs the locked production dependencies, leaving out
development-only packages. `.dockerignore` excludes local dependencies, Git
metadata, environment files, npm logs, tests, and the development Compose
file: these are unnecessary in the production build context and could contain
local or sensitive data. It does not replace secret management.

`USER node` runs the application as an unprivileged user, reducing the impact
of a compromised process. `node:22.18.0-slim` fixes the Node patch version
instead of following every Node 22 release. The image tag can still be rebuilt
or moved; a digest would provide stronger reproducibility and should be
updated deliberately for security fixes.

Expected output for `docker run --rm m324-app:local`: `1 + 2 = 3`. The app
then keeps running; stop it with Ctrl+C. Build and run from `Exercise 2/`:

```sh
docker build -t m324-app:local .
docker run --rm m324-app:local
```

Result: the image built successfully and printed the expected output. The
running container used the unprivileged `node` user (UID 1000).

## Task 2: Docker Hub

A GitHub Actions variable holds non-sensitive configuration and is not masked;
a secret is encrypted by GitHub and masked in logs on a best-effort basis.
Masking is not a substitute for avoiding output of secrets. Use the repository
variable `DOCKERHUB_USERNAME` and secret `DOCKERHUB_TOKEN`. Create the token
with Read & Write permissions and an expiration date. Check the current Docker
Hub plan's repository visibility allowance before creating `m324-app`.

If the token leaks, revoke it immediately in Docker Hub, create a replacement,
update the GitHub secret, and investigate logs and image pushes for misuse.

Result: account, repository, variable, and secret must be configured by the
account owner. Never put the token in this document or a command history.

## Task 3: Build and Push

`needs: exercise_quality` requires the quality job to succeed before the
Docker job starts. If lint, formatting, or a test fails, Docker is skipped.
Pull requests build without Docker Hub authentication or publishing, so
unmerged code cannot publish an image and fork PRs do not need the token.
Only a push to `main` runs the publishing job and pushes `latest` and the full
commit SHA. The script requires a token only for a push and supplies it to
`docker login --password-stdin`, keeping it out of command arguments and
shell history. The runner's Docker credential store may still hold login data.
The checkout pin is the same verified commit used in Exercise 11e.

Local build-only test from the repository root, after replacing the username:

```sh
DOCKERHUB_USERNAME=USERNAME EVENT_NAME=pull_request COMMIT_SHA=$(git rev-parse HEAD) bash scripts/docker-publish.sh
```

Result: a local pull-request-mode build succeeded with both tags and did not
log in or push. Mock tests also checked both publishing paths and missing
required inputs; these tests run in CI.

Workflow verification is pending: open a PR on branch `docker`, confirm both
jobs pass without a push, introduce and then fix a failing test and confirm
the Docker job is skipped, merge, and confirm the `main` run pushes both tags.
Add the resulting workflow run and Docker Hub repository links here.

## Task 4: Pull and Run

Pending publication. Replace the placeholders with the actual username and
commit SHA; stop the running container with Ctrl+C.

```sh
docker image rm USERNAME/m324-app:COMMIT_SHA
docker pull USERNAME/m324-app:COMMIT_SHA
docker run --rm USERNAME/m324-app:COMMIT_SHA
```

## Task 5: Development Environment

From `Exercise 2/`, run `docker compose -f compose.dev.yaml up -d` and inspect
output with `docker compose -f compose.dev.yaml logs -f app`. The project is
bind-mounted at `/app`, while a named volume holds container dependencies.
The container installs the locked app dependencies and uses Node's watch
mode. Nodemon polls the bind mount because native file notifications were not
delivered from the Windows host to the Linux container during testing. Edit
`Index.js` locally and check the container logs for a restart and
the updated output, without rebuilding. Stop it with
`docker compose -f compose.dev.yaml down`.

Result: Compose started successfully and printed `1 + 2 = 3`. A local edit
appeared in the container, and nodemon restarted the app and printed the
changed message without rebuilding. Native Node watch alone did not restart
on a Windows host edit. npm reported two moderate development dependency
advisories; the production image omits these development dependencies.

## Submission

Pending: commit the exercise changes on branch `docker`, open and test the PR,
merge it, verify the `main` workflow and both Docker Hub tags, then record the
links and observed results above.