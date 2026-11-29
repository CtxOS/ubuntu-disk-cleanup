#!/usr/bin/env bash

cleanup_dotnet() {
  safe_remove_tree "/usr/share/dotnet"
}
