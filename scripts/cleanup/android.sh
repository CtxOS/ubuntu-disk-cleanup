#!/usr/bin/env bash

cleanup_android() {
  safe_remove_tree "/usr/local/lib/android"
}
