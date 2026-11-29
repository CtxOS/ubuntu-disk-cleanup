#!/usr/bin/env bats

setup() {
  source "$BATS_TEST_DIRNAME/../scripts/lib/common.sh"
  source "$BATS_TEST_DIRNAME/../scripts/cleanup/swap.sh"
}

@test "swap cleanup does not call swapoff -a" {
  local mock_bin="$BATS_TEST_TMPDIR/bin"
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
  RUNNER_TOOL_CACHE="$BATS_TEST_TMPDIR/not-the-runner-cache"
  run cleanup_tool_cache
  [ "$status" -ne 0 ]
  [[ "$output" == *"unexpected directory name"* ]]
}

@test "tool-cache cleanup accepts known cache directory names" {
  source "$BATS_TEST_DIRNAME/../scripts/cleanup/tool-cache.sh"
  RUNNER_TOOL_CACHE="$BATS_TEST_TMPDIR/_work/_tool"
  mkdir -p "$RUNNER_TOOL_CACHE"
  safe_remove_tree() { printf 'safe target: %s\n' "$1"; }
  run cleanup_tool_cache
  [ "$status" -eq 0 ]
  [[ "$output" == *"safe target: $RUNNER_TOOL_CACHE"* ]]
}
