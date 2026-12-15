#!/usr/bin/env bash
# solodev installer — copies the six skills to your Claude Code skills directory.
# Usage:
#   ./install.sh              → install globally (~/.claude/skills/)
#   ./install.sh --project    → install for current project (.claude/skills/)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$SCRIPT_DIR/skills"

if [[ ! -d "$SRC" ]]; then
  echo "✖  skills/ directory not found at $SRC" >&2
  exit 1
fi

MODE="${1:-global}"

case "$MODE" in
  --project|project|-p)
    DEST="$(pwd)/.claude/skills"
    SCOPE="project ($(pwd))"
    ;;
  --global|global|"")
    DEST="${HOME}/.claude/skills"
    SCOPE="global (~/.claude/skills/)"
    ;;
  -h|--help|help)
    echo "Usage:"
    echo "  $0              install globally to ~/.claude/skills/"
    echo "  $0 --project    install to ./.claude/skills/ (current project)"
    exit 0
    ;;
  *)
    echo "✖  Unknown option: $MODE" >&2
    echo "Run '$0 --help' for usage." >&2
    exit 1
    ;;
esac

mkdir -p "$DEST"

echo "→ Installing solodev skills to: $SCOPE"
echo

for skill in dev-brainstorm dev-council dev-plan dev-coding dev-fix dev-ship; do
  if [[ -d "$DEST/$skill" ]]; then
    echo "  ✓ $skill (overwriting existing)"
  else
    echo "  ✓ $skill"
  fi
  rm -rf "$DEST/$skill"
  cp -r "$SRC/$skill" "$DEST/$skill"
done

echo
echo "✓ Installed. In Claude Code, type / and you should see:"
echo "    /dev-brainstorm"
echo "    /dev-council"
echo "    /dev-plan"
echo "    /dev-coding"
echo "    /dev-fix"
echo "    /dev-ship"
echo
echo "Workflow: /dev-brainstorm → /dev-plan → [reset context] → /dev-coding → /dev-ship"
echo "          /dev-council when a decision deserves a debate · /dev-fix any time a bug appears."
