#!/usr/bin/env bash

cleanup_tool_cache() {
  local tool_cache="${RUNNER_TOOL_CACHE:-}"
  local resolved

  if [[ -z "$tool_cache" || "$tool_cache" != /* ]]; then
    log_warning "RUNNER_TOOL_CACHE is unset or is not an absolute path; refusing cleanup."
    return 1
  fi

  if [[ ! -e "$tool_cache" ]]; then
    log_info "Tool cache is already absent; skipping ${tool_cache}"
    return 0
  fi

  if [[ -L "$tool_cache" || ! -d "$tool_cache" ]]; then
    log_warning "RUNNER_TOOL_CACHE must be a real directory, not a symlink or file."
    return 1
  fi

  resolved="$(realpath -e -- "$tool_cache")" || {
    log_warning "Could not resolve RUNNER_TOOL_CACHE: ${tool_cache}"
    return 1
  }

  # Supported GitHub-hosted location and the standard self-hosted runner
  # layout. Do not trust a caller-overridden RUNNER_TOOL_CACHE under /etc,
  # a workspace, or another arbitrary location.
  case "$resolved" in
    /opt/hostedtoolcache|*/_work/_tool) ;;
    *)
      log_warning "RUNNER_TOOL_CACHE is outside supported runner cache locations; refusing cleanup: ${resolved}"
      return 1
      ;;
  esac

  safe_remove_tree "$resolved"
}
