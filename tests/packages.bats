#!/usr/bin/env bats

setup() {
  source "$BATS_TEST_DIRNAME/../scripts/cleanup/packages.sh"

  dpkg-query() {
    printf 'installed\tlibexample:amd64\n'
    printf 'config-files\tlibexample-old:amd64\n'
    printf 'installed\tother-package:all\n'
  }

  sudo() {
    printf 'MOCK_SUDO'
    printf ' <%s>' "$@"
    printf '\n'
  }
}

@test "APT matching removes installed package names without architecture suffixes" {
  run apt_remove_matching '^libexample$'
  [ "$status" -eq 0 ]
  [[ "$output" == *"MOCK_SUDO <apt-get> <remove> <-y> <--> <libexample>"* ]]
  [[ "$output" != *"libexample-old"* ]]
}

@test "APT matching ignores packages that are not installed" {
  run apt_remove_matching '^libexample-old$'
  [ "$status" -eq 0 ]
  [[ "$output" == *"No installed packages matched"* ]]
}
