# ade

Drive ADE from inside Claude Code. The commands call the [`ade` CLI](https://github.com/better-ade/ade-cli), which
must be on `PATH`; the `ade` skill tells the model which command fits the request.

| Command | Runs |
|---|---|
| `/ade:status` | `ade status` |
| `/ade:work <folder> [role]` | `ade work <folder>`, or `ade work --role <role> <folder>` |
| `/ade:dispatch <folder>` | `ade dispatch <folder>` |
| `/ade:notify <to> <text>` | `ade notify <to> <text>` |
| `/ade:agent-add <name>` | `ade agent add <name>` |
| `/ade:skills-add <plugin>` | `ade skills add <plugin>` |
| `/ade:doctor` | `ade doctor` |

The `shot` skill takes screenshots as proof with `ade shot` (a page, an agent's tab, or the whole screen, which
asks first) and puts the saved path in the report.

## Permissions

A plugin cannot grant permissions, so add these to the project's `.claude/settings.json`. Reading status is allowed;
anything that starts agents, opens a chat orchestrator, sends a message, adds a specialist or plugin, or takes a
screenshot (`ade shot` can capture the whole screen or send to Telegram) asks the owner; skipping permissions is denied. Approving a ticket (`ade dispatch --approve`) stays with the owner.

```json
{
  "permissions": {
    "allow": ["Bash(ade status*)", "Bash(ade doctor*)", "Bash(ade agent list*)"],
    "ask": ["Bash(ade work*)", "Bash(ade dispatch*)", "Bash(ade chat*)", "Bash(ade notify*)", "Bash(ade agent add*)", "Bash(ade skills add*)", "Bash(ade shot*)"],
    "deny": ["Bash(*--dangerously-skip-permissions*)"]
  }
}
```
