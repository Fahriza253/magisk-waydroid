#!/usr/bin/env bash
set -euo pipefail

gh_api() {
  local url=$1
  if [ -n "${GITHUB_TOKEN:-}" ]; then
    curl -fsSL -H "Authorization: Bearer ${GITHUB_TOKEN}" -H "Accept: application/vnd.github+json" "$url"
  else
    curl -fsSL -H "Accept: application/vnd.github+json" "$url"
  fi
}

get_sccache_ver() {
  local ver
  ver=$(gh_api 'https://api.github.com/repos/mozilla/sccache/releases/latest' | jq -er '.tag_name // .name')
  ver=${ver#v}
  if [ -z "$ver" ] || [ "$ver" = "null" ]; then
    echo "Failed to resolve sccache release version" >&2
    return 1
  fi
  printf '%s' "$ver"
}

# $1=variant
# $2=install_dir
# $3=exe
install_from_gh() {
  local ver
  ver=$(get_sccache_ver)
  local url="https://github.com/mozilla/sccache/releases/download/v${ver}/sccache-v${ver}-$1.tar.gz"
  local dest="$2/$3"
  mkdir -p "$2"
  curl -fsSL "$url" | tar xz -O --wildcards "*/$3" > "$dest"
  chmod +x "$dest"
  if ! "$dest" --version >/dev/null 2>&1; then
    echo "Installed sccache at $dest is not executable on this host" >&2
    rm -f "$dest"
    return 1
  fi
}

linux_variant() {
  case "$(uname -m)" in
    x86_64) printf '%s' 'x86_64-unknown-linux-musl' ;;
    aarch64|arm64) printf '%s' 'aarch64-unknown-linux-musl' ;;
    *)
      echo "Unsupported Linux CPU: $(uname -m)" >&2
      return 1
      ;;
  esac
}

if [ "$RUNNER_OS" = "macOS" ]; then
  if [ -x /usr/local/bin/sccache ] && ! /usr/local/bin/sccache --version >/dev/null 2>&1; then
    sudo rm -f /usr/local/bin/sccache
  fi
  brew install sccache
  echo "$(brew --prefix)/bin" >> "$GITHUB_PATH"
elif [ "$RUNNER_OS" = "Linux" ]; then
  install_from_gh "$(linux_variant)" /usr/local/bin sccache
elif [ "$RUNNER_OS" = "Windows" ]; then
  install_from_gh x86_64-pc-windows-msvc "$USERPROFILE/.cargo/bin" sccache.exe
fi