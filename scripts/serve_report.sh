#!/usr/bin/env bash
# Serve an HTML report via a local HTTP server and open it in the browser.
#
# Usage: serve_report.sh /absolute/path/to/report.html
#
# - Reuses an existing server on port 9000 when it already serves the report
# - Otherwise frees the port and starts python http.server in the file's directory
# - Opens the report in the default browser (macOS, Linux, Windows/Git Bash)

set -euo pipefail

if [ $# -lt 1 ]; then
    echo "Usage: serve_report.sh /path/to/report.html" >&2
    exit 1
fi

HTML_PATH="$1"

if [ ! -f "$HTML_PATH" ]; then
    echo "ERROR: File not found: $HTML_PATH" >&2
    exit 1
fi

DIR="$(dirname "$HTML_PATH")"
FILE="$(basename "$HTML_PATH")"
PORT=9000
URL="http://localhost:${PORT}/${FILE}"

# Resolve an interpreter — python3 is absent on many Windows installs
PY=""
for candidate in python3 python py; do
    if command -v "$candidate" >/dev/null 2>&1; then
        PY="$candidate"
        break
    fi
done

if [ -z "$PY" ]; then
    echo "ERROR: no Python interpreter found (tried python3, python, py)" >&2
    exit 1
fi

# Portable replacement for `lsof -i` — works anywhere Python does
port_in_use() {
    "$PY" - "$PORT" <<'PYEOF' >/dev/null 2>&1
import socket, sys
s = socket.socket()
s.settimeout(0.5)
try:
    s.connect(("127.0.0.1", int(sys.argv[1])))
except OSError:
    sys.exit(1)
finally:
    s.close()
sys.exit(0)
PYEOF
}

# True when something on the port already serves this exact report
serves_report() {
    "$PY" - "$URL" <<'PYEOF' >/dev/null 2>&1
import sys, urllib.request
req = urllib.request.Request(sys.argv[1], method="HEAD")
try:
    with urllib.request.urlopen(req, timeout=1) as r:
        sys.exit(0 if r.status == 200 else 1)
except Exception:
    sys.exit(1)
PYEOF
}

# Kill whatever holds the port. lsof is absent on Windows and on many
# minimal Linux images, so fall back through fuser and netstat/taskkill.
free_port() {
    if command -v lsof >/dev/null 2>&1; then
        lsof -ti:"$PORT" | xargs kill >/dev/null 2>&1 || true
    elif command -v fuser >/dev/null 2>&1; then
        fuser -k "${PORT}/tcp" >/dev/null 2>&1 || true
    elif command -v netstat >/dev/null 2>&1 && command -v taskkill >/dev/null 2>&1; then
        for pid in $(netstat -ano 2>/dev/null \
                     | grep -E "[:.]${PORT}[[:space:]]+.*LISTENING" \
                     | awk '{print $NF}' | sort -u); do
            taskkill //PID "$pid" //F >/dev/null 2>&1 || true
        done
    fi
    sleep 0.3
}

start_server() {
    "$PY" -m http.server "$PORT" --directory "$DIR" >/dev/null 2>&1 &
    # Poll rather than sleeping a fixed interval — the server is usually
    # up in well under a second, and a slow machine gets up to five.
    local waited=0
    while [ "$waited" -lt 25 ]; do
        if port_in_use; then
            return 0
        fi
        sleep 0.2
        waited=$((waited + 1))
    done
    echo "WARNING: server did not come up on port ${PORT}" >&2
    return 0
}

open_browser() {
    local url="$1"
    case "$(uname -s 2>/dev/null || echo unknown)" in
        Darwin)
            command -v open >/dev/null 2>&1 && open "$url" >/dev/null 2>&1
            ;;
        MINGW*|MSYS*|CYGWIN*)
            if command -v cmd.exe >/dev/null 2>&1; then
                cmd.exe //c start "" "$url" >/dev/null 2>&1
            elif command -v powershell.exe >/dev/null 2>&1; then
                powershell.exe -NoProfile -Command "Start-Process '$url'" >/dev/null 2>&1
            else
                return 1
            fi
            ;;
        *)
            if command -v xdg-open >/dev/null 2>&1; then
                xdg-open "$url" >/dev/null 2>&1
            elif command -v wslview >/dev/null 2>&1; then
                wslview "$url" >/dev/null 2>&1
            else
                return 1
            fi
            ;;
    esac
}

if port_in_use; then
    if ! serves_report; then
        # Port is taken by something that cannot serve this report
        free_port
        start_server
    fi
else
    start_server
fi

if [ "${NO_BROWSER:-}" != "1" ]; then
    if ! open_browser "$URL"; then
        echo "Open $URL in your browser"
    fi
fi

echo "HTML_REPORT: $HTML_PATH"
