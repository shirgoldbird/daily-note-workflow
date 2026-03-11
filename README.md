# Daily Note Workflow

Creates a daily note with a calendar briefing, summary of yesterday's work, and organized tasks. Best when used with an Obsidian or Obsidian-style program.

## What This Is

A Claude Code workflow that creates comprehensive daily notes by:
- Fetching today's meetings from Google Calendar via Google Workspace MCP with context from your notes
- Analyzing yesterday's Slack activity (optional)
- Extracting tasks from meeting notes
- Bringing forward incomplete tasks from previous days
- Writing everything to a formatted daily note

**Example output:**
```markdown
# Monday, February 12, 2026

### Friday
- Completed quarterly planning session with leadership team
- Launched beta feature to 50 customers
- Resolved production incident

### Work Meetings
**9:00 - 9:30 - Team Standup ✓**

**10:00 - 11:00 - Customer Interview ✓**
Context: Follow-up from last week's feature request
‼️ Share recording with product team

### 📅 Daily Tasks
- [ ] Follow up on customer research [[2026-02-09-Friday]]
- [ ] Review API roadmap [[2026-02-08-Thursday]]
```

## What's Included

```
daily-note-workflow/
├── agents/              # 4 specialized agents
│   ├── daily-briefing   # Brief on each meeting
│   ├── slack-activity   # Slack analysis
│   ├── standup          # Yesterday summary
│   └── find-tasks       # Task extraction
├── commands/
│   └── daily-note       # Main orchestrator
├── examples/            # Config examples
├── config.json          # Configuration template
├── install.sh           # Automated installer
└── verify.sh            # Health check
```

## Installation (5 minutes)

### 1. Prerequisites

**Required:**
- Claude Code CLI
- Google Calendar with work events
- [Google Workspace MCP Server](https://github.com/taylorwilsdon/google_workspace_mcp) (`workspace-mcp`)

**Optional (but recommended):**
- **Meeting notes in your vault** - For task extraction and meeting context
  - Manual notes work great
  - Or auto-sync with [Granola](https://www.granola.ai/) + [Granola-to-Obsidian](https://github.com/dannymcc/Granola-to-Obsidian)
- **Project context** - Project folders + files for task organization and additional context
- **Slack MCP server** - For extracting tasks, and summarizing what you did yesterday ([slack-mcp-server](https://github.com/korotovsky/slack-mcp-server))

### 2. Install Google Workspace MCP Server

```bash
# Install the workspace MCP server
pip install workspace-mcp

# Add to ~/.claude/settings.json:
{
  "mcpServers": {
    "google-workspace": {
      "type": "stdio",
      "command": "uvx",
      "args": ["workspace-mcp"]
    }
  }
}
```

On first use, you'll be prompted to authenticate with Google OAuth. The server supports Google Calendar, Gmail, Drive, and more.

### 3. Run Installer

```bash
./install.sh
```

The installer will:
- Copy files to your vault
- Guide you through configuration
- Create necessary directories
- Set up templates

### 4. Configure

Run `/daily-note` or `/setup-wizard` and Claude will walk you through an interactive setup:

```
/setup-wizard
```

The wizard will:
- Check your MCP server dependencies
- Ask about your name, role, and team
- Configure Slack integration (if available)
- Set up your vault paths and daily note format
- Choose which features to enable
- Write everything to `.claude/daily-note-workflow/config.json`

First-time users can also just run `/daily-note` directly - it will detect the unconfigured state and launch the wizard automatically.

**Re-run `/setup-wizard` anytime to change your settings.**

To edit the config manually instead, see `config.json` and the examples in the `examples/` directory.

### 5. Optional: Slack Integration

If you want Slack summaries, install the [Slack MCP server](https://github.com/korotovsky/slack-mcp-server):

```bash
npm install -g slack-mcp-server
```

Add to `~/.claude/settings.json`:

```json
{
  "mcpServers": {
    "slack-server": {
      "command": "slack-mcp-server",
      "env": {
        "SLACK_BOT_TOKEN": "xoxb-your-token",
        "SLACK_TEAM_ID": "your-team-id"
      }
    }
  }
}
```

## Usage

Just run `/daily-note` each morning. It will:
1. Fetch calendar events and generate briefing
2. Analyze Slack activity (if enabled)
3. Extract tasks from recent meetings (if you have meeting notes)
4. Bring forward incomplete tasks
5. Present tasks for approval
6. Create daily note with everything

## How It Works

The workflow runs in two phases:

### Phase 1: Data Gathering & User Approval
```
/daily-note command
  │
  ├─► daily-briefing agent
  │   • Fetch Google Calendar events
  │   • Find meeting context
  │   • Generate briefing
  │
  ├─► slack-activity agent (if enabled)
  │   • Search Slack messages
  │   • Extract completed work
  │   • Find potential tasks
  │
  ├─► standup agent
  │   • Find last working day
  │   • Read last daily note
  │   • Generate yesterday summary
  │
  └─► find-tasks agent
      • Extract meeting tasks
      • Bring forward old tasks
      • Organize by project

  ──► Present tasks for your approval
```

### Phase 2: File Operations (after approval)
```
  • Add tasks to project files
  • Create/update daily note
  • Write briefing content
  • Update timestamps
  • Clean up old daily notes
```

## Troubleshooting

**"Google Workspace MCP server not found"**
- Install [workspace-mcp](https://github.com/taylorwilsdon/google_workspace_mcp): `pip install workspace-mcp`
- Add to `~/.claude/settings.json`
- Restart Claude Code
- Authenticate with Google OAuth on first use

**"No meetings found"**
- Check calendar names/IDs in config match your actual Google Calendar names
- Use `list_calendars` via the MCP to see available calendars

**"Slack MCP server not found"**
- Set `"use_slack": false` in config, or
- Install and configure Slack MCP server

**Health check:**
```bash
cd /your/vault
../daily-note-workflow/verify.sh
```

## License

MIT License - free to use and modify!
