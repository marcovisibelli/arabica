#!/bin/zsh
# Try Arabica without a call: macOS speaks Arabic and Italian, Arabica captions it.
#   ./scripts/demo.sh          # caption bar
#   ./scripts/demo.sh --no-ui  # captions in the terminal
set -euo pipefail
cd "${0:A:h}/.."
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

say -v Majed -o "$TMP/ar.aiff" "صباح الخير للجميع. شكرا لانضمامكم إلى هذا الاجتماع. [[slnc 1200]] اليوم سنناقش خطة المشروع للربع القادم. [[slnc 1200]] هل لديكم أي أسئلة؟"
say -v Alice -o "$TMP/it.aiff" "Buongiorno a tutti, grazie per essere qui oggi. [[slnc 1200]] Vorrei presentare i risultati del terzo trimestre. [[slnc 1200]] Ci sono domande?"

echo "▶ Arabic → English"
uv run arabica --from ar --file "$TMP/ar.aiff" "$@"
echo "▶ Italian → English"
uv run arabica --from it --file "$TMP/it.aiff" "$@"
