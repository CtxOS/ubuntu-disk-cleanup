#!/usr/bin/env bash

cleanup_haskell() {
  local failed=0
  safe_remove_tree "/opt/ghc" || failed=1
  safe_remove_tree "/usr/local/.ghcup" || failed=1
  return "$failed"
}
