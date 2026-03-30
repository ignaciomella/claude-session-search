#!/bin/bash
# prune-sessions.sh — Archive and prune Claude Code session JSONL files
#
# Runs daily via systemd timer. For sessions older than 2 days:
# 1. Archives raw JSONL to ~/.claude/archive/ (safety net)
# 2. Prunes in-place: removes tool_result records and progress records
#
# Prunable record types (79%+ of storage):
# - user records with list content (tool results: bash output, file reads)
# - progress records (spinners, status updates)
#
# Preserved:
# - user records with string content (actual human-typed messages)
# - assistant records (Claude's responses, including thinking blocks)
# - custom-title, last-prompt, system, queue-operation, file-history-snapshot

set -euo pipefail

SESSIONS_DIR="$HOME/.claude/projects"
ARCHIVE_DIR="$HOME/.claude/archive"
AGE_DAYS="${1:-2}"  # default: prune files older than 2 days
DRY_RUN="${DRY_RUN:-}"

mkdir -p "$ARCHIVE_DIR"

# Find JSONL files modified more than AGE_DAYS ago
files=$(find "$SESSIONS_DIR" -name '*.jsonl' -mtime +"$AGE_DAYS" -type f 2>/dev/null)

if [ -z "$files" ]; then
    echo "No sessions older than $AGE_DAYS days to prune."
    exit 0
fi

total_before=0
total_after=0
pruned_count=0

while IFS= read -r f; do
    # Get relative path for archive mirror
    relpath="${f#$SESSIONS_DIR/}"
    archive_path="$ARCHIVE_DIR/$relpath"
    archive_dir=$(dirname "$archive_path")

    size_before=$(stat -c%s "$f" 2>/dev/null || echo 0)
    total_before=$((total_before + size_before))

    # Skip tiny files (< 10KB) — not worth pruning
    if [ "$size_before" -lt 10240 ]; then
        total_after=$((total_after + size_before))
        continue
    fi

    # Archive if not already archived
    if [ ! -f "$archive_path" ]; then
        mkdir -p "$archive_dir"
        cp "$f" "$archive_path"
    fi

    if [ -n "$DRY_RUN" ]; then
        echo "[dry-run] Would prune: $relpath ($(numfmt --to=iec $size_before))"
        total_after=$((total_after + size_before))
        continue
    fi

    # Prune: keep only non-tool-result, non-progress records
    tmpfile=$(mktemp "${f}.prune.XXXXXX")
    python3 -c "
import json, sys

with open(sys.argv[1], 'r', errors='replace') as fin, open(sys.argv[2], 'w') as fout:
    for line in fin:
        line = line.strip()
        if not line:
            continue
        try:
            obj = json.loads(line)
        except json.JSONDecodeError:
            continue

        t = obj.get('type', '')

        # Drop progress records entirely
        if t == 'progress':
            continue

        # Drop user records that are tool results (list content)
        if t == 'user':
            content = obj.get('message', {}).get('content', '')
            if isinstance(content, list):
                continue

        # Keep everything else
        fout.write(line + '\n')
" "$f" "$tmpfile"

    size_after=$(stat -c%s "$tmpfile" 2>/dev/null || echo 0)
    total_after=$((total_after + size_after))

    # Replace original with pruned version
    mv "$tmpfile" "$f"
    pruned_count=$((pruned_count + 1))

    saved=$((size_before - size_after))
    if [ "$saved" -gt 0 ]; then
        echo "Pruned: $relpath  $(numfmt --to=iec $size_before) -> $(numfmt --to=iec $size_after)  (saved $(numfmt --to=iec $saved))"
    fi
done <<< "$files"

echo ""
echo "Done. $pruned_count files pruned."
echo "Before: $(numfmt --to=iec $total_before)"
echo "After:  $(numfmt --to=iec $total_after)"
echo "Saved:  $(numfmt --to=iec $((total_before - total_after)))"
