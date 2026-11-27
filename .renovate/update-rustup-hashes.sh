#!/usr/bin/env bash
set -euo pipefail
shopt -s inherit_errexit

ver="${1:?usage: update-rustup-hashes.sh <version>}"
if [[ ! "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Invalid rustup version: $ver" >&2
  exit 1
fi

now_epoch="$(date -u +%s)"
min_age=$((7 * 86400))

# s3 last modified harder to spoof than git tags
check_age() {
  local url="$1"
  local last_mod mod_epoch age
  last_mod="$(curl --proto '=https' --tlsv1.2 -fsSI "$url" | awk 'tolower($1)=="last-modified:" {sub(/^[^:]+:[[:space:]]*/, ""); sub(/\r$/, ""); print}' | tail -n 1)"
  if [[ -z "$last_mod" ]]; then
    echo "Missing Last-Modified header for $url" >&2
    exit 1
  fi
  mod_epoch="$(date -u -d "$last_mod" +%s)"
  if [[ ! "$mod_epoch" =~ ^[0-9]+$ ]]; then
    echo "Unparseable Last-Modified for $url: $last_mod" >&2
    exit 1
  fi
  age=$((now_epoch - mod_epoch))
  if (( age < min_age )); then
    echo "$url is too new (Last-Modified: $last_mod, age: ${age}s < ${min_age}s)" >&2
    exit 1
  fi
}

fetch_hash() {
  local target="$1"
  local bin_url="https://static-rust-lang-org.s3.us-west-1.amazonaws.com/rustup/archive/$ver/$target/rustup-init"
  local sha_url="$bin_url.sha256"
  check_age "$bin_url"
  check_age "$sha_url"
  local h
  h="$(curl --proto '=https' --tlsv1.2 -fsSL "$sha_url" | awk '{print $1}')"
  if [[ ! "$h" =~ ^[0-9a-f]{64}$ ]]; then
    echo "Unexpected hash for $target: $h" >&2
    exit 1
  fi
  printf '%s\n' "$h"
}

x86_hash="$(fetch_hash x86_64-unknown-linux-gnu)"
arm_hash="$(fetch_hash aarch64-unknown-linux-gnu)"

sed -i -E \
  -e "s/(sha256_x86_64=)[0-9a-f]{64}/\\1$x86_hash/" \
  -e "s/(sha256_aarch64=)[0-9a-f]{64}/\\1$arm_hash/" \
  action.yml

grep -q "sha256_x86_64=$x86_hash" action.yml
grep -q "sha256_aarch64=$arm_hash" action.yml
