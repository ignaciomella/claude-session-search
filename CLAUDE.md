# Claude Session Search

CLI tool (`ccs`) for searching Claude Code session transcripts.

## Files

- `ccs` — Main CLI script (Python, stdlib only, executable)
- `README.md` — Usage docs and installation guide

## Commands

```bash
ccs "keyword"                          # search all sessions
ccs "keyword" --user                   # only user messages
ccs "keyword" --assistant              # only Claude responses
ccs "keyword" --project NAME           # filter by project
ccs "keyword" --since YYYY-MM-DD       # date filter
ccs "keyword" --json                   # JSON output
ccs "keyword" --verbose                # include resume commands
```

## Architecture

Two-phase search:
1. ripgrep (or grep fallback) for fast file-level matching
2. Python JSONL parsing for structured filtering (type, date, content extraction)

Auto-detects ripgrep: system `rg` → Claude Code bundled binary (ARGV0=rg trick) → grep fallback.

## Skill

The `/search-sessions` skill at `~/.claude/skills/search-sessions/` wraps this CLI for natural language queries.
Installed at `~/bin/ccs` (symlink).
