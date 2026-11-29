#!/usr/bin/env bash

cleanup_swap_storage() {
  local swap_name swap_type failed=0 found=0

  if ! command -v swapon >/dev/null 2>&1; then
    log_warning "swapon is unavailable; skipping swap cleanup."
    return 1
  fi

  # Restrict cleanup to the known swap-file locations used by common Ubuntu
  # runner images. Never run swapoff -a: that would disable every swap device.
  while read -r swap_name swap_type; do
    [[ -n "${swap_name:-}" ]] || continue
    [[ "$swap_type" == "file" ]] || continue

    case "$swap_name" in
      /mnt/swapfile|/swapfile)
        found=1
        if [[ -L "$swap_name" ]]; then
          log_warning "Refusing to remove symlinked swap file ${swap_name}"
          failed=1
          continue
        fi
        if sudo swapoff -- "$swap_name"; then
          if ! sudo rm -f -- "$swap_name"; then
            log_warning "Could not remove swap file ${swap_name}"
            failed=1
          else
            printf 'Disabled and removed %s\n' "$swap_name"
          fi
        else
          log_warning "Could not disable ${swap_name}; leaving it in place."
          failed=1
        fi
        ;;
      *)
        printf 'Leaving unrecognized swap file untouched: %s\n' "$swap_name"
        ;;
    esac
  done < <(swapon --show --noheadings --raw --output=NAME,TYPE 2>/dev/null || true)

  if (( found == 0 )); then
    printf 'No active swap files at the supported runner paths were found.\n'
  fi

  if command -v free >/dev/null 2>&1; then
    free -h || true
  fi

  return "$failed"
}
