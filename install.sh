#!/usr/bin/env bash
# video-lens installer
# Copies the skill into your Claude Code skills directory and installs Python deps.
#
# Usage:
#   ./install.sh                  # installs to ~/.claude/skills/video-lens
#   ./install.sh --target ~/.agents  # installs to ~/.agents/skills/video-lens
#   ./install.sh --no-deps        # skip Python dependency install
#   ./install.sh --uninstall      # remove installed skill copy

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_ROOT="${HOME}/.claude"
INSTALL_DEPS=1
UNINSTALL=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target)
      TARGET_ROOT="$2"; shift 2 ;;
    --no-deps)
      INSTALL_DEPS=0; shift ;;
    --uninstall)
      UNINSTALL=1; shift ;;
    -h|--help)
      sed -n '2,10p' "$0"; exit 0 ;;
    *)
      echo "Unknown argument: $1" >&2; exit 1 ;;
  esac
done

SKILL_DIR="${TARGET_ROOT}/skills/video-lens"

if [[ "${UNINSTALL}" -eq 1 ]]; then
  if [[ -d "${SKILL_DIR}" ]]; then
    rm -rf "${SKILL_DIR}"
    echo "Removed ${SKILL_DIR}"
  else
    echo "Nothing to uninstall at ${SKILL_DIR}"
  fi
  exit 0
fi

echo "Installing video-lens to ${SKILL_DIR}"
mkdir -p "${SKILL_DIR}/scripts"

cp "${REPO_DIR}/SKILL.md" "${SKILL_DIR}/SKILL.md"
cp "${REPO_DIR}/template.html" "${SKILL_DIR}/template.html"
cp "${REPO_DIR}/scripts/"*.py "${SKILL_DIR}/scripts/"
cp "${REPO_DIR}/scripts/serve_report.sh" "${SKILL_DIR}/scripts/"
chmod +x "${SKILL_DIR}/scripts/serve_report.sh"

echo "Copied SKILL.md, template.html, and scripts/"

if [[ "${INSTALL_DEPS}" -eq 1 ]]; then
  if ! command -v python3 >/dev/null 2>&1; then
    echo "python3 not found — install Python 3 and re-run." >&2
    exit 1
  fi

  echo "Installing Python dependency: youtube-transcript-api"
  if python3 -m pip install --user --upgrade 'youtube-transcript-api>=0.6.3' >/dev/null 2>&1; then
    echo "  ok"
  else
    echo "  pip install failed — try: pip3 install 'youtube-transcript-api>=0.6.3'" >&2
  fi

  if ! command -v yt-dlp >/dev/null 2>&1; then
    cat <<'MSG'

yt-dlp is optional but recommended (adds chapters, description, comments).
Install with one of:
  brew install yt-dlp
  pip3 install --user --upgrade yt-dlp
MSG
  fi
fi

cat <<EOF

Done. Restart Claude Code (or start a new session) so it picks up the skill.
Then paste a YouTube URL and ask: "summarize this video".

Installed at: ${SKILL_DIR}
EOF
