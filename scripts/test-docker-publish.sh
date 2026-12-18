#!/usr/bin/env bash
set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf "$test_dir"' EXIT
export DOCKER_TEST_LOG="$test_dir/docker.log"

docker() {
  printf '%s\n' "$*" >> "$DOCKER_TEST_LOG"
  if [[ "$1" == login ]]; then
    [[ "$(cat)" == test-token ]]
  fi
}
export -f docker
export DOCKERHUB_USERNAME=example COMMIT_SHA=0123456789abcdef0123456789abcdef01234567

EVENT_NAME=pull_request bash "$repository_root/scripts/docker-publish.sh"
[[ "$(wc -l < "$DOCKER_TEST_LOG")" -eq 1 ]]
grep -q '^build .*example/m324-app:latest .*example/m324-app:0123456789abcdef0123456789abcdef01234567 ' "$DOCKER_TEST_LOG"

: > "$DOCKER_TEST_LOG"
EVENT_NAME=push DOCKERHUB_TOKEN=test-token bash "$repository_root/scripts/docker-publish.sh"
[[ "$(wc -l < "$DOCKER_TEST_LOG")" -eq 4 ]]
grep -q '^login --username example --password-stdin$' "$DOCKER_TEST_LOG"
grep -q '^push example/m324-app:latest$' "$DOCKER_TEST_LOG"
grep -q '^push example/m324-app:0123456789abcdef0123456789abcdef01234567$' "$DOCKER_TEST_LOG"

if env -u DOCKERHUB_USERNAME EVENT_NAME=pull_request bash "$repository_root/scripts/docker-publish.sh" 2>/dev/null; then
  printf 'Expected missing username to fail\n' >&2
  exit 1
fi

if env -u DOCKERHUB_TOKEN EVENT_NAME=push bash "$repository_root/scripts/docker-publish.sh" 2>/dev/null; then
  printf 'Expected missing push token to fail\n' >&2
  exit 1
fi

printf 'Docker publishing script checks passed\n'