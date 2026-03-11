---
description: First-time setup wizard for daily-note workflow
tags: [setup]
---

# Daily Note Workflow - Setup Wizard

Walk the user through configuring their daily-note workflow interactively. This wizard replaces manual editing of config.json.

## Step 1: Check Current State

```bash
# Detect vault root (where .claude/ lives)
VAULT_ROOT="$(pwd)"
CONFIG_PATH="$VAULT_ROOT/.claude/daily-note-workflow/config.json"
```

Read the config file at `.claude/daily-note-workflow/config.json`. Check if it has already been configured (values are NOT the placeholder defaults like "Your Name", "Your Role", etc.).

- **If already configured:** Show the current config summary and ask: "Your workflow is already configured. Would you like to reconfigure it?"
  - If no, stop here.
- **If placeholders/first-time:** Continue with the wizard.

## Step 2: Check Dependencies

Check which MCP servers are available by reading `~/.claude/settings.json`:

1. **Google Workspace MCP** (Required) - look for `"google-workspace"` or `"workspace-mcp"` in mcpServers
2. **Slack MCP** (Optional) - look for `"slack"` in mcpServers

Report findings to the user:
- If Google Workspace MCP is missing, warn them and provide install instructions but continue the wizard
- Note whether Slack is available (determines whether to ask Slack questions)

## Step 3: Ask Configuration Questions

Use conversational questions to gather config values. Ask in groups so it doesn't feel like an interrogation.

### Group 1: About You

Ask the user:
> "Let's set up your daily note workflow. First, tell me about yourself:
> 1. **Your name** (for task attribution)
> 2. **Your role** (e.g., Product Manager, Engineer, Designer)
> 3. **Your team** (e.g., API Core, Platform, Growth)"

### Group 2: Slack (only if Slack MCP is detected)

Ask:
> "I see you have Slack MCP configured. To pull your activity:
> 1. **Your Slack username** (e.g., john.doe - used to search your messages)
> 2. **Your Slack display name** (e.g., John Doe - for matching in threads)"

If Slack MCP is NOT detected, set `use_slack: false` and skip this group. Let the user know:
> "No Slack MCP detected - Slack integration will be disabled. You can enable it later by installing the Slack MCP server and re-running this wizard."

### Group 3: Vault & Paths

The vault root should be the current working directory (where `.claude/` lives). Confirm with the user:

> "I'll use your current directory as the vault root: `[current dir]`
>
> How do you organize your daily notes? Here are some common patterns:
> - **Default**: `Daily Notes/2025/01-January/2025-01-15-Wednesday.md`
> - **Simple**: `Daily/2025-01-15.md`
> - **Journal style**: `Journal/2025-01-15.md`
>
> Which pattern do you prefer, or describe your own?"

Map their choice to a `daily_notes_path` template using `{{year}}`, `{{month}}`, `{{month_name}}`, `{{date}}`, `{{day_name}}` variables.

Also ask:
> "Where do you keep these folders (relative to your vault)?
> - **Meeting notes folder** (default: `Meetings`)
> - **Projects folder** (default: `Projects`)
> - **Daily note template** (default: `./Extras/Templates/Template, Daily Note.md`)"

Accept defaults if user says they're fine.

### Group 4: Calendar Filtering

Ask:
> "Last step - calendar filtering. The workflow fetches events from Google Calendar.
>
> 1. **Personal calendars to skip** - Names of calendars to ignore (e.g., Personal, Birthdays, Holidays, Family). Comma-separated.
> 2. **Work calendars to include** - Calendar names or email addresses for work events (e.g., you@company.com, Team Calendar). Comma-separated.
>
> Tip: You can discover your calendar names by running the workflow once - the Google Workspace MCP will list available calendars."

### Group 5: Features

Ask:
> "Which features do you want enabled?
> - **Bring forward tasks**: Carry incomplete tasks from previous days to today (recommended)
> - **Extract meeting tasks**: Pull action items from your meeting notes (recommended)
> - **Slack activity**: Summarize what you did yesterday from Slack (requires Slack MCP)"

Default all to true (except Slack if no MCP).

## Step 4: Write Configuration

After gathering all answers, write the config file:

```json
{
  "_comment": "Configuration for daily-note workflow. Re-run /setup-wizard to change.",
  "version": "1.0.0",
  "user": {
    "name": "<collected>",
    "role": "<collected>",
    "team": "<collected>",
    "slack_username": "<collected or placeholder>",
    "slack_display_name": "<collected or placeholder>"
  },
  "calendars": {
    "personal_calendars_to_skip": ["<collected>"],
    "work_calendars_to_include": ["<collected>"]
  },
  "paths": {
    "vault_root": "<current directory>",
    "daily_notes_path": "<collected pattern>",
    "meetings_path": "<collected>",
    "projects_path": "<collected>",
    "template_path": "<collected>"
  },
  "features": {
    "use_slack": <true/false>,
    "bring_forward_tasks": <true/false>,
    "extract_meeting_tasks": <true/false>
  }
}
```

Use the Write tool to save to `.claude/daily-note-workflow/config.json`.

## Step 5: Create Supporting Files

After writing config:

1. Create the daily note template if it doesn't exist at the configured `template_path`
2. Create required directories (daily notes dir, meetings dir, projects dir)
3. Add tracking section to CLAUDE.md if missing:
   ```
   ## Meeting Notes Task Processing

   Last processed meeting notes: 2025-01-01 00:00
   Last processed daily notes: 2025-01-01 00:00
   ```

## Step 6: Summary

Show the user a clean summary:

> **Setup complete!** Here's your configuration:
>
> | Setting | Value |
> |---------|-------|
> | Name | ... |
> | Role | ... |
> | Vault | ... |
> | Daily notes | ... |
> | Slack | enabled/disabled |
> | Task forwarding | enabled/disabled |
> | Meeting tasks | enabled/disabled |
>
> **Next steps:**
> - Run `/daily-note` to create your first daily note
> - Re-run `/setup-wizard` anytime to change settings

## Execution

Execute now:
1. Read the current config file
2. Check `~/.claude/settings.json` for MCP servers
3. Walk through each question group conversationally
4. Write the final config
5. Create supporting files and directories
6. Show summary
