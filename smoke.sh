#!/data/data/com.termux/files/usr/bin/bash
# Fresh Termux rootfs, throwaway profile, no real credentials.
export PREFIX=/data/data/com.termux/files/usr
export PATH="$PREFIX/bin:$PATH"
export HERMES_HOME="$PREFIX/tmp/test-profile"
mkdir -p "$HERMES_HOME"
rc=0
step() { printf '\n===== %s\n' "$*"; }
result() { if [ "$1" = 0 ]; then echo "PASS $2"; else echo "FAIL $2 (rc=$1)"; rc=1; fi; }

step install
dpkg --force-not-root --force-script-chrootless -i /in/*.deb; result $? install
dpkg -s hermes-agent | grep -E '^(Version|Architecture|Depends|Pre-Depends|Status)'
dpkg --audit; result $? dpkg-audit

step start
timeout 300 hermes --version; result $? version
timeout 300 hermes --help >/dev/null; result $? help

step bundled-environment
root="$PREFIX/lib/hermes-agent"
PYTHONPATH="$root/app" HERMES_RUNTIME_DIR="$root/tools" \
  LD_LIBRARY_PATH="$root/tools/node$PREFIX/lib:$root/tools/ffmpeg$PREFIX/lib:$root/runtime-libs/lib" \
  "$root/venv/bin/python" /tmp/termux-runtime-stamp.py --check
result $? bundled-environment-current

step gateway
export API_SERVER_ENABLED=true API_SERVER_KEY="test-$RANDOM$RANDOM$RANDOM" API_SERVER_PORT=18642
hermes gateway run > "$PREFIX/tmp/gw.log" 2>&1 &
gw=$!
up=1
for i in $(seq 1 60); do
  sleep 3
  curl -fsS http://127.0.0.1:18642/health && { echo; up=0; break; }
  kill -0 $gw 2>/dev/null || break
done
result $up gateway-health
kill $gw 2>/dev/null; sleep 3
tail -30 "$PREFIX/tmp/gw.log"

step "anthropic (deliberately invalid key; expect HTTP 401)"
printf 'model:\n  provider: anthropic\n  default: claude-sonnet-4-5\n' > "$HERMES_HOME/config.yaml"
ANTHROPIC_API_KEY=sk-ant-api03-invalid-smoke-test timeout 420 hermes chat -q 'Reply OK' > "$PREFIX/tmp/an.log" 2>&1
echo "chat rc=$?"
tail -30 "$PREFIX/tmp/an.log"
grep -qiE '401|authentication_error|invalid x-api-key' "$PREFIX/tmp/an.log"; result $? anthropic-reached-api
if grep -qiE 'install out of sync|out of sync with uv.lock' "$PREFIX/tmp/gw.log" "$PREFIX/tmp/an.log"; then
  result 1 no-runtime-drift-warning
else
  result 0 no-runtime-drift-warning
fi
exit $rc
