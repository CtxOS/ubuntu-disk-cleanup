#!/usr/bin/env bash

docker_is_available() {
  command -v docker >/dev/null 2>&1 && sudo docker info >/dev/null 2>&1
}

cleanup_docker_images() {
  if ! docker_is_available; then
    log_warning "Docker daemon is unavailable; skipping image cleanup."
    return 1
  fi
  sudo docker image prune --all --force
}

cleanup_docker_build_cache() {
  if ! docker_is_available; then
    log_warning "Docker daemon is unavailable; skipping build-cache cleanup."
    return 1
  fi
  sudo docker builder prune --all --force
}

cleanup_docker_volumes() {
  if ! docker_is_available; then
    log_warning "Docker daemon is unavailable; skipping volume cleanup."
    return 1
  fi
  # --all also removes unused named volumes. This operation is opt-in.
  sudo docker volume prune --all --force
}
