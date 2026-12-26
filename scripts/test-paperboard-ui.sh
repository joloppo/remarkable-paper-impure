#!/usr/bin/env bash
set -Eeuo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
runner="$(command -v qmltestrunner || true)"
if [[ -z "$runner" ]]; then
    runner=/usr/lib/qt6/bin/qmltestrunner
fi
[[ -x "$runner" ]] || { echo "Install Qt 6 with qmltestrunner." >&2; exit 1; }

mkdir -p build/paperboard-qa
install -m 0644 src/paperboard/qml/Main.qml src/shared/qml/OnScreenKeyboard.qml build/paperboard-qa/
"$runner" -platform offscreen -import tests/qml/imports -input tests/qml/tst_paperboard.qml
