#!/usr/bin/env bats

@test "every apt package of the scripts is listed, continuation lines included" {
  run "$BATS_TEST_DIRNAME/../tools/packages.sh" apt
  [ "$status" -eq 0 ]
  for pkg in wget unrar flatpak vlc steam-installer ripgrep ubuntu-drivers-common wireshark nodejs; do
    grep -qxF "$pkg" <<<"$output"
  done
}

@test "options, URLs, local files, variables and VAR=value prefixes are not taken for packages" {
  run "$BATS_TEST_DIRNAME/../tools/packages.sh" apt
  ! grep -E '^-|/|\$|=|\.deb$|^(sudo|apt-get|install)$' <<<"$output"
}

@test "every Flathub application is listed" {
  run "$BATS_TEST_DIRNAME/../tools/packages.sh" flatpak
  [ "$status" -eq 0 ]
  grep -qxF com.google.Chrome <<<"$output"
  grep -qxF com.visualstudio.code <<<"$output"
  ! grep -qxF flathub <<<"$output"
}
