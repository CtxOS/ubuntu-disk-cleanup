#!/usr/bin/env bash
# Shared helpers for the Free Disk Space composite action.

log_info() {
  printf '::notice::%s\n' "$*"
}

log_warning() {
  printf '::warning::%s\n' "$*"
}

log_error() {
  printf '::error::%s\n' "$*"
}

begin_group() {
  printf '::group::%s\n' "$1"
}

end_group() {
  printf '::endgroup::\n'
}

# Return available KiB on the root filesystem only. This deliberately avoids
# summing pseudo-filesystems and other mounts, which makes before/after values
# comparable for the usual GitHub-hosted Ubuntu runner layout.
get_available_kib() {
  # shellcheck disable=SC2016
  df --output=avail -k / | awk 'NR == 2 { print $1; found = 1 } END { if (!found) exit 1 }'
}

get_root_disk_snapshot() {
  # shellcheck disable=SC2016
  df --output=size,used,avail,pcent -k / \
    | awk 'NR == 2 { gsub(/%/, "", $4); print $1, $2, $3, $4; found = 1 } END { if (!found) exit 1 }'
}

format_kib() {
  local kib="${1:-0}"
  numfmt --to=iec-i --suffix=B "$((kib * 1024))"
}

format_signed_kib() {
  local kib="${1:-0}"
  if (( kib > 0 )); then
    printf '+%s' "$(format_kib "$kib")"
  elif (( kib < 0 )); then
    printf -- '-%s' "$(format_kib "$((-kib))")"
  else
    printf '0B'
  fi
}

# Validate and normalize a boolean input variable in-place. This also makes
# malformed values fail early instead of silently skipping a cleanup step.
normalize_bool_env() {
  local variable_name="$1"
  local value="${!variable_name:-}"
  value="${value,,}"
  case "$value" in
    true|false)
      printf -v "$variable_name" '%s' "$value"
      ;;
    *)
      log_error "Invalid boolean value for ${variable_name}: '${value}'. Expected 'true' or 'false'."
      return 1
      ;;
  esac
}

# Delete an existing directory only after checking that the target is an
# absolute, non-symlink directory and is not a filesystem/system root.
safe_remove_tree() {
  local target="${1:-}"
  local resolved

  if [[ -z "$target" || "$target" != /* ]]; then
    log_warning "Refusing to remove an empty or non-absolute path: '${target}'."
    return 1
  fi

  if [[ -L "$target" ]]; then
    log_warning "Refusing to remove a symlink: ${target}"
    return 1
  fi

  if [[ ! -e "$target" ]]; then
    log_info "Already absent; skipping ${target}"
    return 0
  fi

  if [[ ! -d "$target" ]]; then
    log_warning "Expected a directory; skipping ${target}"
    return 1
  fi

  resolved="$(realpath -e -- "$target")" || {
    log_warning "Could not resolve cleanup path: ${target}"
    return 1
  }

  case "$resolved" in
    /|/usr|/usr/local|/opt|/home|/home/runner|/mnt|/var|/tmp|/root|/etc|/bin|/sbin|/lib|/lib64|/boot|/dev|/proc|/sys)
      log_warning "Refusing to remove protected system path: ${resolved}"
      return 1
      ;;
  esac

  # Avoid deleting a top-level system directory even if it is not in the list
  # above. Runner cache paths such as /opt/hostedtoolcache remain permitted.
  if [[ "$resolved" != /*/* ]]; then
    log_warning "Refusing to remove a top-level path: ${resolved}"
    return 1
  fi

  if ! sudo rm -rf -- "$resolved"; then
    log_warning "Failed to remove ${resolved}"
    return 1
  fi

  printf 'Removed %s\n' "$resolved"
}
