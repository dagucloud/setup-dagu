#!/usr/bin/env bash
# Installs a Dagu release on a GitHub Actions runner and adds it to PATH.
# Reads INPUT_VERSION and the runner's RUNNER_* and GITHUB_* variables.
set -euo pipefail

readonly releases="https://github.com/dagucloud/dagu/releases"

fail() {
  echo "::error title=setup-dagu::$*"
  exit 1
}

# posix_path turns a runner path into one Git Bash on Windows can use.
posix_path() {
  if [[ "$RUNNER_OS" == "Windows" ]]; then cygpath -u "$1"; else echo "$1"; fi
}

# native_path turns a path back into the form the runner's other shells use.
native_path() {
  if [[ "$RUNNER_OS" == "Windows" ]]; then cygpath -w "$1"; else echo "$1"; fi
}

sha256() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

requested="${INPUT_VERSION:-latest}"
if [[ "$requested" == "latest" ]]; then
  latest_url="$(curl -fsS --retry 3 -o /dev/null -w '%{redirect_url}' "$releases/latest")" || latest_url=""
  [[ -n "$latest_url" ]] || fail "could not look up the latest Dagu release"
  tag="${latest_url##*/}"
else
  tag="v${requested#v}"
fi
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]] ||
  fail "invalid version '$requested': use a release tag such as v2.27.0, or latest"
version="${tag#v}"

case "$RUNNER_OS" in
  Linux) os=linux ;;
  macOS) os=darwin ;;
  Windows) os=windows ;;
  *) fail "unsupported runner OS: $RUNNER_OS" ;;
esac
case "$RUNNER_ARCH" in
  X64) arch=amd64 ;;
  ARM64) arch=arm64 ;;
  X86) arch=386 ;;
  ARM) arch=armv7 ;;
  *) fail "unsupported runner architecture: $RUNNER_ARCH" ;;
esac
bin=dagu
if [[ "$os" == "windows" ]]; then bin=dagu.exe; fi

# A self-hosted runner keeps its tool cache between jobs, so a version is
# downloaded once per runner.
dir="$(posix_path "${RUNNER_TOOL_CACHE:-$RUNNER_TEMP}")/dagu/$version/$arch"

if [[ -f "$dir.complete" && -x "$dir/$bin" ]]; then
  echo "Using Dagu $version from the tool cache"
else
  tmp="$(mktemp -d "$(posix_path "$RUNNER_TEMP")/setup-dagu.XXXXXX")"
  trap 'rm -rf "$tmp"' EXIT

  asset="dagu_${version}_${os}_${arch}.tar.gz"
  echo "Downloading $releases/download/$tag/$asset"
  curl -fsSL --retry 3 -o "$tmp/$asset" "$releases/download/$tag/$asset" ||
    fail "could not download $asset: check that Dagu $tag exists and supports $os/$arch"
  curl -fsSL --retry 3 -o "$tmp/checksums.txt" "$releases/download/$tag/checksums.txt" ||
    fail "could not download checksums.txt of Dagu $tag"

  expected="$(awk -v name="$asset" '$2 == name {print $1}' "$tmp/checksums.txt")"
  [[ -n "$expected" ]] || fail "checksums.txt of Dagu $tag does not list $asset"
  [[ "$(sha256 "$tmp/$asset")" == "$expected" ]] || fail "checksum mismatch for $asset"

  tar -xzf "$tmp/$asset" -C "$tmp" "$bin"
  rm -rf "$dir" "$dir.complete"
  mkdir -p "$dir"
  mv "$tmp/$bin" "$dir/$bin"
  touch "$dir.complete"
  echo "Installed Dagu $version"
fi

native_dir="$(native_path "$dir")"
echo "$native_dir" >>"$GITHUB_PATH"
{
  echo "version=$version"
  echo "path=$native_dir"
} >>"$GITHUB_OUTPUT"
