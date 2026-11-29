#!/usr/bin/env bash
set -Eeuo pipefail
export LC_ALL=C

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=scripts/cleanup/android.sh
source "${SCRIPT_DIR}/cleanup/android.sh"
# shellcheck source=scripts/cleanup/dotnet.sh
source "${SCRIPT_DIR}/cleanup/dotnet.sh"
# shellcheck source=scripts/cleanup/haskell.sh
source "${SCRIPT_DIR}/cleanup/haskell.sh"
# shellcheck source=scripts/cleanup/packages.sh
source "${SCRIPT_DIR}/cleanup/packages.sh"
# shellcheck source=scripts/cleanup/docker.sh
source "${SCRIPT_DIR}/cleanup/docker.sh"
# shellcheck source=scripts/cleanup/tool-cache.sh
source "${SCRIPT_DIR}/cleanup/tool-cache.sh"
# shellcheck source=scripts/cleanup/swap.sh
source "${SCRIPT_DIR}/cleanup/swap.sh"

INPUT_ANDROID="${INPUT_ANDROID:-true}"
INPUT_DOTNET="${INPUT_DOTNET:-true}"
INPUT_HASKELL="${INPUT_HASKELL:-true}"
INPUT_LARGE_PACKAGES="${INPUT_LARGE_PACKAGES:-false}"
INPUT_REMOVE_DOTNET_PACKAGES="${INPUT_REMOVE_DOTNET_PACKAGES:-false}"
INPUT_REMOVE_BROWSERS="${INPUT_REMOVE_BROWSERS:-false}"
INPUT_REMOVE_CLOUD_TOOLS="${INPUT_REMOVE_CLOUD_TOOLS:-false}"
INPUT_REMOVE_DATABASE_TOOLS="${INPUT_REMOVE_DATABASE_TOOLS:-false}"
INPUT_REMOVE_LANGUAGE_PACKAGES="${INPUT_REMOVE_LANGUAGE_PACKAGES:-false}"
INPUT_REMOVE_LLVM="${INPUT_REMOVE_LLVM:-false}"
INPUT_REMOVE_GRAPHICS_PACKAGES="${INPUT_REMOVE_GRAPHICS_PACKAGES:-false}"
INPUT_REMOVE_UNUSED_PACKAGES="${INPUT_REMOVE_UNUSED_PACKAGES:-false}"
INPUT_APT_CACHE="${INPUT_APT_CACHE:-true}"
INPUT_DOCKER_IMAGES="${INPUT_DOCKER_IMAGES:-true}"
INPUT_DOCKER_BUILD_CACHE="${INPUT_DOCKER_BUILD_CACHE:-false}"
INPUT_DOCKER_VOLUMES="${INPUT_DOCKER_VOLUMES:-false}"
INPUT_TOOL_CACHE="${INPUT_TOOL_CACHE:-false}"
INPUT_SWAP_STORAGE="${INPUT_SWAP_STORAGE:-false}"

boolean_inputs=(
  INPUT_ANDROID INPUT_DOTNET INPUT_HASKELL INPUT_LARGE_PACKAGES
  INPUT_REMOVE_DOTNET_PACKAGES INPUT_REMOVE_BROWSERS INPUT_REMOVE_CLOUD_TOOLS
  INPUT_REMOVE_DATABASE_TOOLS INPUT_REMOVE_LANGUAGE_PACKAGES INPUT_REMOVE_LLVM
  INPUT_REMOVE_GRAPHICS_PACKAGES INPUT_REMOVE_UNUSED_PACKAGES
  INPUT_APT_CACHE INPUT_DOCKER_IMAGES INPUT_DOCKER_BUILD_CACHE
  INPUT_DOCKER_VOLUMES INPUT_TOOL_CACHE INPUT_SWAP_STORAGE
)
for input_name in "${boolean_inputs[@]}"; do
  normalize_bool_env "$input_name"
done

# The legacy switch intentionally enables all package-removal categories.
if [[ "$INPUT_LARGE_PACKAGES" == "true" ]]; then
  INPUT_REMOVE_DOTNET_PACKAGES=true
  INPUT_REMOVE_BROWSERS=true
  INPUT_REMOVE_CLOUD_TOOLS=true
  INPUT_REMOVE_DATABASE_TOOLS=true
  INPUT_REMOVE_LANGUAGE_PACKAGES=true
  INPUT_REMOVE_LLVM=true
  INPUT_REMOVE_GRAPHICS_PACKAGES=true
  INPUT_REMOVE_UNUSED_PACKAGES=true
fi

declare -a REPORT_NAMES=()
declare -a REPORT_DELTA=()
declare -a REPORT_STATUS=()

run_operation() {
  local title="$1"
  local function_name="$2"
  local before after delta status

  before="$(get_available_kib)"
  begin_group "$title"
  if "$function_name"; then
    status="completed"
  else
    status="warning"
    log_warning "${title} failed; continuing with remaining cleanup."
  fi
  end_group
  after="$(get_available_kib)"
  delta=$((after - before))

  REPORT_NAMES+=("$title")
  REPORT_DELTA+=("$delta")
  REPORT_STATUS+=("$status")

  printf '=> %s: net available space change %s\n' "$title" "$(format_signed_kib "$delta")"
}

write_step_summary() {
  local total_before="$1"
  local used_before="$2"
  local available_before="$3"
  local percent_before="$4"
  local total_after="$5"
  local used_after="$6"
  local available_after="$7"
  local percent_after="$8"
  local gained_kib="$9"
  local index

  [[ -n "${GITHUB_STEP_SUMMARY:-}" ]] || return 0
  {
    printf '## Free Disk Space (Ubuntu)\n\n'
    printf '| Root filesystem metric | Before | After |\n'
    printf '|---|---:|---:|\n'
    printf '| Total | %s | %s |\n' "$(format_kib "$total_before")" "$(format_kib "$total_after")"
    printf '| Used | %s | %s |\n' "$(format_kib "$used_before")" "$(format_kib "$used_after")"
    printf '| Available | %s | %s |\n' "$(format_kib "$available_before")" "$(format_kib "$available_after")"
    printf '| Used percentage | %s%% | %s%% |\n' "$percent_before" "$percent_after"
    printf '| Net available space change | — | **%s** |\n\n' "$(format_signed_kib "$gained_kib")"
    printf '| Cleanup operation | Status | Net available space change |\n'
    printf '|---|---:|---:|\n'
    for index in "${!REPORT_NAMES[@]}"; do
      printf '| %s | %s | %s |\n' \
        "${REPORT_NAMES[$index]}" \
        "${REPORT_STATUS[$index]}" \
        "$(format_signed_kib "${REPORT_DELTA[$index]}")"
    done
    printf "\n> Measurements use available KiB on \`/\` before and after each operation. They represent net filesystem changes, not exact deleted-file sizes.\n"
  } >> "$GITHUB_STEP_SUMMARY"
}

write_outputs() {
  local before_kib="$1"
  local after_kib="$2"
  local gained_kib="$3"
  local gained_mib

  [[ -n "${GITHUB_OUTPUT:-}" ]] || return 0
  gained_mib="$(awk -v value="$gained_kib" 'BEGIN { printf "%.2f", value / 1024 }')"
  {
    printf 'space-before-bytes=%s\n' "$((before_kib * 1024))"
    printf 'space-after-bytes=%s\n' "$((after_kib * 1024))"
    printf 'space-gained-bytes=%s\n' "$((gained_kib * 1024))"
    printf 'space-gained-mib=%s\n' "$gained_mib"
  } >> "$GITHUB_OUTPUT"
}

if [[ ! -r /etc/os-release ]]; then
  log_error "Cannot identify the operating system; this action supports Ubuntu runners only."
  exit 1
fi
# shellcheck disable=SC1091
source /etc/os-release
if [[ "${ID:-}" != "ubuntu" ]]; then
  log_error "Unsupported operating system: ${PRETTY_NAME:-unknown}. This action supports Ubuntu only."
  exit 1
fi

if ! command -v df >/dev/null 2>&1 || ! command -v awk >/dev/null 2>&1 || ! command -v numfmt >/dev/null 2>&1; then
  log_error "Required utilities are missing: df, awk, and numfmt are required."
  exit 1
fi
if ! command -v sudo >/dev/null 2>&1; then
  log_error "sudo is required to remove system-level runner files."
  exit 1
fi

INITIAL_SNAPSHOT="$(get_root_disk_snapshot)" || {
  log_error "Could not measure the root filesystem before cleanup."
  exit 1
}
read -r ROOT_TOTAL_INITIAL ROOT_USED_INITIAL AVAILABLE_INITIAL ROOT_PERCENT_INITIAL \
  <<< "$INITIAL_SNAPSHOT"
printf 'Root filesystem before cleanup: total=%s used=%s available=%s used_pct=%s%%\n' \
  "$(format_kib "$ROOT_TOTAL_INITIAL")" \
  "$(format_kib "$ROOT_USED_INITIAL")" \
  "$(format_kib "$AVAILABLE_INITIAL")" \
  "$ROOT_PERCENT_INITIAL"

if [[ "$INPUT_ANDROID" == "true" ]]; then
  run_operation "Android SDK" cleanup_android
fi
if [[ "$INPUT_DOTNET" == "true" ]]; then
  run_operation ".NET SDK/runtime" cleanup_dotnet
fi
if [[ "$INPUT_HASKELL" == "true" ]]; then
  run_operation "Haskell toolchains" cleanup_haskell
fi
if [[ "$INPUT_REMOVE_DOTNET_PACKAGES" == "true" ]]; then
  run_operation ".NET APT packages" cleanup_remove_dotnet_packages
fi
if [[ "$INPUT_REMOVE_BROWSERS" == "true" ]]; then
  run_operation "Browser packages" cleanup_remove_browsers
fi
if [[ "$INPUT_REMOVE_CLOUD_TOOLS" == "true" ]]; then
  run_operation "Cloud CLI packages" cleanup_remove_cloud_tools
fi
if [[ "$INPUT_REMOVE_DATABASE_TOOLS" == "true" ]]; then
  run_operation "Database packages" cleanup_remove_database_tools
fi
if [[ "$INPUT_REMOVE_LANGUAGE_PACKAGES" == "true" ]]; then
  run_operation "PHP and Mono packages" cleanup_remove_language_packages
fi
if [[ "$INPUT_REMOVE_LLVM" == "true" ]]; then
  run_operation "LLVM/Clang packages" cleanup_remove_llvm
fi
if [[ "$INPUT_REMOVE_GRAPHICS_PACKAGES" == "true" ]]; then
  run_operation "Graphics driver packages" cleanup_remove_graphics_packages
fi
if [[ "$INPUT_REMOVE_UNUSED_PACKAGES" == "true" ]]; then
  run_operation "Unused APT packages" cleanup_remove_unused_packages
fi
if [[ "$INPUT_APT_CACHE" == "true" ]]; then
  run_operation "APT package cache" cleanup_apt_cache
fi
if [[ "$INPUT_DOCKER_IMAGES" == "true" ]]; then
  run_operation "Unused Docker images" cleanup_docker_images
fi
if [[ "$INPUT_DOCKER_BUILD_CACHE" == "true" ]]; then
  run_operation "Docker build cache" cleanup_docker_build_cache
fi
if [[ "$INPUT_DOCKER_VOLUMES" == "true" ]]; then
  run_operation "Unused Docker volumes" cleanup_docker_volumes
fi
if [[ "$INPUT_TOOL_CACHE" == "true" ]]; then
  run_operation "Runner tool cache" cleanup_tool_cache
fi
if [[ "$INPUT_SWAP_STORAGE" == "true" ]]; then
  run_operation "Known runner swap files" cleanup_swap_storage
fi

FINAL_SNAPSHOT="$(get_root_disk_snapshot)" || {
  log_error "Could not measure the root filesystem after cleanup."
  exit 1
}
read -r ROOT_TOTAL_END ROOT_USED_END AVAILABLE_END ROOT_PERCENT_END \
  <<< "$FINAL_SNAPSHOT"
TOTAL_GAINED=$((AVAILABLE_END - AVAILABLE_INITIAL))
printf '\nRoot filesystem after cleanup: total=%s used=%s available=%s used_pct=%s%%\n' \
  "$(format_kib "$ROOT_TOTAL_END")" \
  "$(format_kib "$ROOT_USED_END")" \
  "$(format_kib "$AVAILABLE_END")" \
  "$ROOT_PERCENT_END"
printf 'Net root filesystem space change: %s\n' "$(format_signed_kib "$TOTAL_GAINED")"

write_outputs "$AVAILABLE_INITIAL" "$AVAILABLE_END" "$TOTAL_GAINED"
write_step_summary \
  "$ROOT_TOTAL_INITIAL" "$ROOT_USED_INITIAL" "$AVAILABLE_INITIAL" "$ROOT_PERCENT_INITIAL" \
  "$ROOT_TOTAL_END" "$ROOT_USED_END" "$AVAILABLE_END" "$ROOT_PERCENT_END" "$TOTAL_GAINED"
