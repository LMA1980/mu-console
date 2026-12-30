#!/usr/bin/env bash
# scripts/check-dist-freshness.sh: Verify that dist/ is up-to-date with all 5 submodules
set -euo pipefail

cd "$(dirname "$0")/.."

echo "Verifying dist/ directory completeness..."
for f in dist/muconsole-ui_bg.wasm dist/muconsole-data_bg.wasm dist/muconsole-ui.js dist/muconsole-data.js dist/muconsole-data_loader.js dist/tokens.css dist/index.html; do
    if [ ! -f "$f" ]; then
        echo "ERROR: Missing required dist artifact: $f" >&2
        exit 1
    fi
    if [ ! -s "$f" ]; then
        echo "ERROR: Dist artifact is empty: $f" >&2
        exit 1
    fi
done

if command -v git >/dev/null 2>&1 && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    DIST_TS=$(git log -1 --format="%ct" -- dist/muconsole-ui_bg.wasm dist/muconsole-data_bg.wasm dist/muconsole-data_loader.js dist/tokens.css dist/index.html 2>/dev/null || echo 0)
    STALE=0
    for sub in code/protocol code/theme code/layout code/data code/ui; do
        SUB_TS=$(git log -1 --format="%ct" -- "$sub" 2>/dev/null || echo 0)
        if [ "$SUB_TS" -gt "$DIST_TS" ]; then
            echo "ERROR: dist/ is older than $sub submodule in git history ($SUB_TS > $DIST_TS)!" >&2
            STALE=1
        fi
    done
    if [ "$STALE" -ne 0 ]; then
        echo "  dist/ timestamp: $DIST_TS" >&2
        echo "Run ./scripts/build-dist.sh and commit the updated dist/ files." >&2
        exit 1
    fi

    if [ -n "$(git status --porcelain dist/)" ]; then
        echo "ERROR: dist/ has uncommitted modifications or drift." >&2
        git status --porcelain dist/ >&2
        exit 1
    fi
fi

echo "dist/ freshness check passed successfully."
