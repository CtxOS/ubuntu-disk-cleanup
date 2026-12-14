#!/usr/bin/env bats

setup() {
  test_tmpdir="${BATS_TEST_TMPDIR:-$(mktemp -d)}"
  # shellcheck source=../scripts/lib/common.sh
  source "$BATS_TEST_DIRNAME/../scripts/lib/common.sh"
}

teardown() {
  if [[ -z "${BATS_TEST_TMPDIR:-}" ]]; then
    rm -rf -- "$test_tmpdir"
  fi
}

@test "format_kib converts KiB to IEC bytes" {
  run format_kib 1024
  [ "$status" -eq 0 ]
  [ "$output" = "1.0MiB" ]
}

@test "format_signed_kib handles positive values" {
  run format_signed_kib 1024
  [ "$status" -eq 0 ]
  [ "$output" = "+1.0MiB" ]
}

@test "format_signed_kib handles negative values" {
  run format_signed_kib -1024
  [ "$status" -eq 0 ]
  [ "$output" = "-1.0MiB" ]
}

@test "format_signed_kib handles zero" {
  run format_signed_kib 0
  [ "$status" -eq 0 ]
  [ "$output" = "0B" ]
}

@test "boolean validation accepts true and normalizes case" {
  TEST_BOOLEAN="TRUE"
  normalize_bool_env TEST_BOOLEAN
  [ "$TEST_BOOLEAN" = "true" ]
}

@test "boolean validation accepts false" {
  TEST_BOOLEAN="false"
  normalize_bool_env TEST_BOOLEAN
  [ "$TEST_BOOLEAN" = "false" ]
}

@test "boolean validation rejects arbitrary values" {
  TEST_BOOLEAN="yes; echo unsafe"
  run normalize_bool_env TEST_BOOLEAN
  [ "$status" -ne 0 ]
}

@test "safe_remove_tree rejects filesystem root" {
  run safe_remove_tree "/"
  [ "$status" -ne 0 ]
}

@test "safe_remove_tree rejects relative paths" {
  run safe_remove_tree "tmp/test"
  [ "$status" -ne 0 ]
}

@test "safe_remove_tree rejects symlinks" {
  local target="$test_tmpdir/linked-dir"
  mkdir -p "$test_tmpdir/real-dir"
  ln -s "$test_tmpdir/real-dir" "$target"
  run safe_remove_tree "$target"
  [ "$status" -ne 0 ]
  [ -d "$test_tmpdir/real-dir" ]
}

@test "safe_remove_tree treats missing directories as already clean" {
  run safe_remove_tree "$test_tmpdir/does-not-exist"
  [ "$status" -eq 0 ]
}


@test "root available-space measurement returns an integer KiB value" {
  run get_available_kib
  [ "$status" -eq 0 ]
  [[ "$output" =~ ^[0-9]+$ ]]
}

@test "root disk snapshot returns four numeric fields" {
  run get_root_disk_snapshot
  [ "$status" -eq 0 ]
  [ "$(wc -w <<< "$output")" -eq 4 ]
  [[ "$output" =~ ^[0-9]+\ [0-9]+\ [0-9]+\ [0-9]+$ ]]
}
