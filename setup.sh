#!/usr/bin/env bash
# Disposable checkout inside WSL ext4; nothing is installed system-wide.
set -euo pipefail
W="${W:-$HOME/hermes-deb-113}"
mkdir -p "$W" && cd "$W"
for t in git curl docker python3 jq dpkg-deb node pnpm xz; do
  printf '%s: %s\n' "$t" "$(command -v $t || echo MISSING)"
done
[ -d src ] || git clone -q https://github.com/NousResearch/hermes-agent.git src
cd src
git checkout -q v1.1.3
git reset -q --hard && git clean -qfd
test "$(git rev-parse HEAD)" = 2973acab88a1580343b65a9811748f0c3e14840f
P="${P:-/mnt/c/Users/David/hermes-deb-build/termux-hermes/patches}"
mkdir -p "$W/patches"
# v1.1.2 moved setuptools 84.1.0 -> 84.2.1; refresh that pin in the reviewed patch.
tr -d '\r' < "$P/upstream-v1.0.3-source-integrity.patch" | sed 's/84\.1\.0/84.2.1/g' > "$W/patches/integrity.patch"
tr -d '\r' < "$P/upstream-v1.0.3-termux.patch" > "$W/patches/termux.patch"
git apply "$W/patches/integrity.patch" "$W/patches/termux.patch"
python3 "$P/abi3-link.py"
git status --short
grep -n '"version"' pm/lock.json | head -3
# Bundle the Anthropic SDK: a first-use install has to compile native packages on the device.
sed -i 's|--extra termux --export-requirements|--extra termux --extra anthropic --export-requirements|' scripts/termux/termux_build.sh
sed -i 's|\["termux", "telegram", "cron", "mcp", "acp"\]|["termux", "telegram", "cron", "mcp", "acp", "anthropic"]|' scripts/termux/payload_facts.py
grep -q -- '--extra anthropic' scripts/termux/termux_build.sh
grep -q '"acp", "anthropic"' scripts/termux/payload_facts.py
git apply --recount "$P/termux-runtime-stamp.patch"
install -m 644 "$P/termux-runtime-stamp.py" scripts/termux/termux-runtime-stamp.py
