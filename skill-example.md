# Search Sessions

Search through Claude Code session transcripts using the `ccs` CLI tool.

## Trigger

Use when user says `/search-sessions`, "busca en mis sesiones", "search my sessions", "find where I mentioned", "busca en mis mensajes", "busca en tus respuestas", or any request to search past conversations.

## Terminology — how to parse the user's request

| User says | Meaning | ccs flag |
|---|---|---|
| "en mis sesiones" / "in my sessions" | All records in all sessions | (no filter) |
| "en mis mensajes" / "in my messages" | Only user messages | `--user` |
| "en tus respuestas" / "in your responses" | Only assistant messages | `--assistant` |
| "en esta sesión" / "in this session" | Current session only | See special handling below |
| "en el proyecto X" / "in project X" | Sessions for that project | `--project X` |
| "desde [fecha]" / "since [date]" | Date filter | `--since YYYY-MM-DD` |

## How to execute

### Standard search (past sessions)

1. Parse the user's natural language query to extract:
   - **keyword(s)**: the search term
   - **scope**: user messages, assistant messages, or both
   - **project**: if they mention a specific project
   - **date**: if they mention a time range (convert relative dates to YYYY-MM-DD)

2. Run `ccs` with the appropriate flags:
   ```bash
   ccs "keyword" [--user | --assistant] [--project NAME] [--since DATE] [--verbose] [--limit N]
   ```

3. Present results to the user. If they want to resume a session, give them the `claude --resume <id>` command.

### "In this session" (current session)

This does NOT use `ccs`. Instead, search the conversation context directly — you already have the full current session in context. Just answer from what you can see.

### JSON output (for programmatic use)

Add `--json` for structured output:
```bash
ccs "keyword" --json
```

## Examples

**User:** "Busca en mis sesiones dónde mencioné RabbitMQ"
```bash
ccs "RabbitMQ" --verbose
```

**User:** "Busca en mis mensajes el tema de bitcoin"
```bash
ccs "bitcoin" --user --verbose
```

**User:** "Busca en tus respuestas el script que me diste para backup"
```bash
ccs "backup" --assistant --verbose
```

**User:** "Busca en mis sesiones del proyecto lemps algo sobre cron"
```bash
ccs "cron" --project lemps --verbose
```

**User:** "Find where we discussed Salesforce auth this month"
```bash
ccs "Salesforce auth" --since 2026-03-01 --verbose
```

## Important

- `ccs` is at `/home/igna/bin/ccs` (symlink to `~/projects/7-growth/tech/claude-session-search/ccs`)
- Uses ripgrep (Claude Code bundled binary) for fast file-level search, then Python for structured filtering
- Results show: date, session title, project, matching snippets with context
- `--verbose` includes `claude --resume <id>` commands for each session
- Default limit is 20 sessions; use `--limit N` to change
- Always use `--verbose` when running searches so the user can resume sessions
