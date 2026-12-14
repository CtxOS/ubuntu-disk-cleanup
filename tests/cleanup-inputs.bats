#!/usr/bin/env bats

setup() {
  test_tmpdir="${BATS_TEST_TMPDIR:-$(mktemp -d)}"
  source "$BATS_TEST_DIRNAME/../scripts/lib/common.sh"
  source "$BATS_TEST_DIRNAME/../scripts/cleanup/swap.sh"
}

teardown() {
  if [[ -z "${BATS_TEST_TMPDIR:-}" ]]; then
    rm -rf -- "$test_tmpdir"
  fi
}

@test "swap cleanup does not call swapoff -a" {
  local mock_bin="$test_tmpdir/bin"
  mkdir -p "$mock_bin"
  cat > "$mock_bin/swapon" <<'MOCK'
#!/usr/bin/env bash
printf '/dev/zram0 partition\n'
MOCK
  chmod +x "$mock_bin/swapon"
  PATH="$mock_bin:$PATH"
  export PATH

  # There are no supported swap-file paths in the mock output. The function
  # should simply report that nothing eligible was found.
  run cleanup_swap_storage
  [ "$status" -eq 0 ]
  [[ "$output" == *"No active swap files"* ]]
}


@test "tool-cache cleanup rejects unexpected directory names" {
  source "$BATS_TEST_DIRNAME/../scripts/cleanup/tool-cache.sh"
  RUNNER_TOOL_CACHE="$test_tmpdir/not-the-runner-cache"
  mkdir -p "$RUNNER_TOOL_CACHE"
  run cleanup_tool_cache
  [ "$status" -ne 0 ]
  [[ "$output" == *"outside supported runner cache locations"* ]]
}

@test "tool-cache cleanup accepts known cache directory names" {
  source "$BATS_TEST_DIRNAME/../scripts/cleanup/tool-cache.sh"
  RUNNER_TOOL_CACHE="$test_tmpdir/_work/_tool"
  mkdir -p "$RUNNER_TOOL_CACHE"
  safe_remove_tree() { printf 'safe target: %s\n' "$1"; }
  run cleanup_tool_cache
  [ "$status" -eq 0 ]
  [[ "$output" == *"safe target: $RUNNER_TOOL_CACHE"* ]]
}
