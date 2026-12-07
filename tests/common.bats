#!/usr/bin/env bats

setup() {
  source "$BATS_TEST_DIRNAME/../lib/common.sh"
}

@test "an item is appended to a list that has others" {
  run gvariant_list_append "['/a/', '/b/']" "/c/"
  [ "$output" = "['/a/', '/b/', '/c/']" ]
}

@test "an empty list starts with the item, in both forms GNOME prints" {
  run gvariant_list_append "@as []" "/c/"
  [ "$output" = "['/c/']" ]
  run gvariant_list_append "[]" "/c/"
  [ "$output" = "['/c/']" ]
}

@test "an item already in the list is not added twice" {
  run gvariant_list_append "['/a/', '/c/']" "/c/"
  [ "$output" = "['/a/', '/c/']" ]
}

@test "an item that is only a prefix of an existing one is still added" {
  run gvariant_list_append "['/custom/flameshot-old/']" "/custom/flameshot/"
  [ "$output" = "['/custom/flameshot-old/', '/custom/flameshot/']" ]
}

@test "the checksum of an asset is read from a checksums.txt list" {
  run checksum_for lazygit_0.65.1_linux_x86_64.tar.gz <<'LIST'
aaaa  lazygit_0.65.1_darwin_arm64.tar.gz
02beac  lazygit_0.65.1_linux_x86_64.tar.gz
LIST
  [ "$status" -eq 0 ]
  [ "$output" = "02beac" ]
}

@test "the binary-mode marker of sha256sum lists is understood" {
  run checksum_for PhpStorm-2026.2.3.tar.gz <<<"d9fa *PhpStorm-2026.2.3.tar.gz"
  [ "$output" = "d9fa" ]
}

@test "an asset missing from the list is an error" {
  run checksum_for lazygit_linux_arm64.tar.gz <<<"aaaa  lazygit_linux_x86_64.tar.gz"
  [ "$status" -ne 0 ]
  [ -z "$output" ]
}

@test "a file matching its checksum passes" {
  printf 'payload' > "$BATS_TEST_TMPDIR/file"
  run verify_sha256 "$BATS_TEST_TMPDIR/file" "$(printf 'payload' | sha256sum | cut -d' ' -f1)"
  [ "$status" -eq 0 ]
}

@test "a file that does not match is refused" {
  printf 'tampered' > "$BATS_TEST_TMPDIR/file"
  run verify_sha256 "$BATS_TEST_TMPDIR/file" "$(printf 'payload' | sha256sum | cut -d' ' -f1)"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Checksum mismatch"* ]]
}

@test "a missing or malformed checksum is refused, never skipped" {
  printf 'payload' > "$BATS_TEST_TMPDIR/file"
  run verify_sha256 "$BATS_TEST_TMPDIR/file" ""
  [ "$status" -ne 0 ]
  run verify_sha256 "$BATS_TEST_TMPDIR/file" "not-a-hash"
  [ "$status" -ne 0 ]
}

@test "a commented config line is uncommented and set" {
  printf '[core]\n#aout=\n#file-caching=1000\n' > "$BATS_TEST_TMPDIR/vlcrc"
  set_config_line "$BATS_TEST_TMPDIR/vlcrc" aout alsa
  [ "$(cat "$BATS_TEST_TMPDIR/vlcrc")" = "$(printf '[core]\naout=alsa\n#file-caching=1000')" ]
}

@test "a config line already set is replaced, not duplicated" {
  printf 'aout=pulse\n' > "$BATS_TEST_TMPDIR/vlcrc"
  set_config_line "$BATS_TEST_TMPDIR/vlcrc" aout alsa
  set_config_line "$BATS_TEST_TMPDIR/vlcrc" aout alsa
  [ "$(cat "$BATS_TEST_TMPDIR/vlcrc")" = "aout=alsa" ]
}

@test "a missing config file is created with the line" {
  set_config_line "$BATS_TEST_TMPDIR/new/vlcrc" audio-time-stretch 0
  [ "$(cat "$BATS_TEST_TMPDIR/new/vlcrc")" = "audio-time-stretch=0" ]
}

@test "a line is appended to a file once, however often it runs" {
  sudo() { "$@"; }
  file="$BATS_TEST_TMPDIR/bash.bashrc"
  printf 'existing\n' >"$file"
  sudo_append_once "$file" '. /etc/bash.bashrc.d/x.sh'
  sudo_append_once "$file" '. /etc/bash.bashrc.d/x.sh'
  [ "$(cat "$file")" = "$(printf 'existing\n. /etc/bash.bashrc.d/x.sh')" ]
}

@test "a line that only contains an existing one is still appended" {
  sudo() { "$@"; }
  file="$BATS_TEST_TMPDIR/bash.bashrc"
  printf '# . /etc/bash.bashrc.d/x.sh\n' >"$file"
  sudo_append_once "$file" '. /etc/bash.bashrc.d/x.sh'
  [ "$(wc -l <"$file")" -eq 2 ]
}

@test "the version of an installed package is printed, nothing for a missing one" {
  dpkg-query() { [ "$4" = windscribe ] && printf '2.25.8'; }
  run deb_version windscribe
  [ "$status" -eq 0 ]
  [ "$output" = "2.25.8" ]
  run deb_version not-installed
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "curl gives up on a stalled transfer instead of hanging" {
  stub=$(mktemp -d)
  printf '#!/bin/sh\necho "$@"\n' > "$stub/curl" && chmod +x "$stub/curl"
  PATH="$stub:$PATH" run curl -fsSL https://example.com
  rm -rf "$stub"
  [[ "$output" == *"--speed-limit 1024 --speed-time 60"* ]]
  [[ "$output" == *"-fsSL https://example.com" ]]
}
