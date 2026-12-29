#!/data/data/com.termux/files/usr/bin/bash
# Why does the first-use anthropic install fail? Fresh rootfs, fake key.
export PREFIX=/data/data/com.termux/files/usr
export PATH="$PREFIX/bin:$PATH"
dpkg --force-not-root --force-script-chrootless -i /in/*.deb >/dev/null || exit 1
attempt() {
  export HERMES_HOME="$PREFIX/tmp/$1"; mkdir -p "$HERMES_HOME"
  printf 'model:\n  provider: anthropic\n  default: claude-sonnet-4-5\n' > "$HERMES_HOME/config.yaml"
  echo "===== $1"
  ANTHROPIC_API_KEY=sk-ant-api03-invalid-smoke-test timeout 900 hermes chat -q 'Reply OK' 2>&1 | tail -40
  echo "----- logs"
  cat "$HERMES_HOME"/logs/*.log 2>/dev/null | grep -v '^$' | tail -90
}
for t in git clang; do command -v $t || echo "$t missing"; done
: clean case already diagnosed
apt-get update >/dev/null 2>&1; apt-get -y -o Dpkg::Options::=--force-confnew full-upgrade >/dev/null 2>&1; echo "upgrade rc=$?"
apt-get install -y openssl git clang >/dev/null 2>&1; echo "install rc=$?"; git --version; clang --version | head -1
attempt with-git-clang
