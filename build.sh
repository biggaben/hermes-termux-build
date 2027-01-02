#!/usr/bin/env bash
# Hermes v1.1.3 Termux .deb, upstream recipe on an ARM64 or x86-64 host.
# Host halves are data/JS work; every bionic step runs in --platform linux/arm64 containers.
set -Eeuo pipefail
W="${W:-$HOME/hermes-deb-113}"
export DOCKER_CONFIG="${DOCKER_CONFIG:-$HOME/.docker}"
export HOME="$W/home" HERMES_HOME="$W/home/.hermes"
export XDG_CACHE_HOME="$W/home/.cache" XDG_DATA_HOME="$W/home/.local/share"
mkdir -p "$HOME" "$W/bin"
export PATH="$W/bin:$W/npm/node_modules/.bin:$PATH"
cd "$W/src"

command -v jq >/dev/null || {
  curl -fsSL --retry 5 -o "$W/bin/jq" https://github.com/jqlang/jq/releases/download/jq-1.7.1/jq-linux-amd64
  echo "5942c9b0934e510ee61eb3e30273f1b3fe2590df93933a93d7c58b81d19c8ff5  $W/bin/jq" | sha256sum -c -
  chmod +x "$W/bin/jq"
}
command -v pnpm >/dev/null || {
  ver=$(python3 -c 'import json;print(json.load(open("pm/lock.json"))["packages"]["pnpm"]["version"])')
  npm install --silent --prefix "$W/npm" "pnpm@$ver"
}
node --version; pnpm --version

# The only extra adaptation: the host half is arch-free, so admit x86_64.
sed -i 's/^    aarch64|arm64) ;;\n    \*) fail "refusing/&/; s/^    aarch64|arm64) ;;$/    aarch64|arm64|x86_64) ;;/' scripts/termux/termux_build.sh

P="$W/src/termux-build/payload"
phase() { printf '\n######## %s  %s\n' "$1" "$(date +%T)"; }
phase cpython;  bash scripts/termux/build_cpython.sh "$P"
phase node;     bash scripts/termux/build_node.sh "$P"
phase runtime;  python3 scripts/termux/stage_runtime_libs.py "$P"
phase uv;       bash scripts/termux/build_uv.sh "$P"
phase tools;    for t in npm ffmpeg ripgrep; do bash scripts/termux/termux_pkg_build.sh "$t" "$t" "$P"; done
phase wheels;   bash scripts/termux/termux_build.sh --repo . --tag v1.1.3 \
                  --release-commit 2973acab88a1580343b65a9811748f0c3e14840f --out "$P"
phase assemble; HERMES_TERMUX_DEB_REVISION=2 python3 scripts/termux/build.py --repo . --tag v1.1.3 \
                  --release-commit 2973acab88a1580343b65a9811748f0c3e14840f \
                  --payload "$P" --out "$W/src/termux-build/deb"
phase DONE
