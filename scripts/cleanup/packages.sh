#!/usr/bin/env bash

apt_is_available() {
  command -v apt-get >/dev/null 2>&1 \
    && command -v dpkg-query >/dev/null 2>&1 \
    && command -v sudo >/dev/null 2>&1
}

apt_remove_exact() {
  local package
  local -a installed=()

  for package in "$@"; do
    # shellcheck disable=SC2016
    if dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null | grep -qx 'installed'; then
      installed+=("$package")
    fi
  done

  if ((${#installed[@]} == 0)); then
    printf 'None of the requested packages are installed.\n'
    return 0
  fi

  sudo apt-get remove -y -- "${installed[@]}"
}

apt_remove_matching() {
  local pattern="$1"
  local package_status package_name package_base package_list
  local -a installed=()

  # shellcheck disable=SC2016
  package_list="$(dpkg-query -W -f='${db:Status-Status}\t${binary:Package}\n' 2>/dev/null)" || return 1

  while IFS=$'\t' read -r package_status package_name; do
    [[ "$package_status" == "installed" ]] || continue
    [[ -n "$package_name" ]] || continue
    package_base="${package_name%%:*}"
    if [[ "$package_base" =~ $pattern ]]; then
      installed+=("$package_base")
    fi
  done <<< "$package_list"

  if ((${#installed[@]} == 0)); then
    printf 'No installed packages matched %s.\n' "$pattern"
    return 0
  fi

  sudo apt-get remove -y -- "${installed[@]}"
}

cleanup_remove_dotnet_packages() {
  if ! apt_is_available; then
    log_warning "APT tools are unavailable; cannot remove .NET packages."
    return 1
  fi
  apt_remove_matching '^(aspnetcore|dotnet)-[^:]+$'
}

cleanup_remove_browsers() {
  if ! apt_is_available; then
    log_warning "APT tools are unavailable; cannot remove browsers."
    return 1
  fi
  apt_remove_exact google-chrome-stable firefox
}

cleanup_remove_cloud_tools() {
  if ! apt_is_available; then
    log_warning "APT tools are unavailable; cannot remove cloud tools."
    return 1
  fi
  apt_remove_exact azure-cli google-cloud-cli google-cloud-sdk powershell
}

cleanup_remove_database_tools() {
  if ! apt_is_available; then
    log_warning "APT tools are unavailable; cannot remove database tools."
    return 1
  fi
  apt_remove_matching '^(mongodb|mysql)-[^:]+$'
}

cleanup_remove_language_packages() {
  if ! apt_is_available; then
    log_warning "APT tools are unavailable; cannot remove language packages."
    return 1
  fi
  local failed=0
  apt_remove_matching '^php([0-9.]+)?(-.*)?$' || failed=1
  apt_remove_exact mono-devel || failed=1
  apt_remove_matching '^mono-[^:]+$' || failed=1
  return "$failed"
}

cleanup_remove_llvm() {
  if ! apt_is_available; then
    log_warning "APT tools are unavailable; cannot remove LLVM packages."
    return 1
  fi
  local failed=0
  apt_remove_matching '^(llvm|clang|lld)-[0-9]+(-.*)?$' || failed=1
  return "$failed"
}

cleanup_remove_graphics_packages() {
  if ! apt_is_available; then
    log_warning "APT tools are unavailable; cannot remove graphics packages."
    return 1
  fi
  apt_remove_exact libgl1-mesa-dri
}

cleanup_remove_unused_packages() {
  if ! apt_is_available; then
    log_warning "APT tools are unavailable; cannot autoremove packages."
    return 1
  fi
  sudo apt-get autoremove -y
}

cleanup_apt_cache() {
  if ! apt_is_available; then
    log_warning "APT tools are unavailable; cannot clean APT cache."
    return 1
  fi
  sudo apt-get clean
}
