#!/usr/bin/env bash
set -euo pipefail

: "${DOCKERHUB_USERNAME:?DOCKERHUB_USERNAME is required}"
: "${EVENT_NAME:?EVENT_NAME is required}"
: "${COMMIT_SHA:?COMMIT_SHA is required}"

case "$EVENT_NAME" in
  pull_request) ;;
  push) : "${DOCKERHUB_TOKEN:?DOCKERHUB_TOKEN is required for push events}" ;;
  *) printf 'Unsupported EVENT_NAME: %s\n' "$EVENT_NAME" >&2; exit 1 ;;
esac

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
image="$DOCKERHUB_USERNAME/m324-app"

docker build -t "$image:latest" -t "$image:$COMMIT_SHA" "$repository_root/Exercise 2"

if [[ "$EVENT_NAME" == push ]]; then
  printf '%s' "$DOCKERHUB_TOKEN" | docker login --username "$DOCKERHUB_USERNAME" --password-stdin
  docker push "$image:latest"
  docker push "$image:$COMMIT_SHA"
fi