#!/bin/bash

# Daily Note Workflow - Installation Script
# This script helps install and configure the daily note workflow

set -e

echo "╔════════════════════════════════════════════════════════════╗"
echo "║       Daily Note Workflow - Installation Script           ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# Check if running on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    print_error "This workflow is designed for macOS only"
    exit 1
fi

print_success "Running on macOS"

# Get target vault/project directory
echo ""
echo "Where should the workflow be installed?"
echo "(This should be your Obsidian vault or notes directory)"
read -e -p "Path: " -i "$HOME/Documents/Vault" VAULT_PATH

if [ ! -d "$VAULT_PATH" ]; then
    print_warning "Directory doesn't exist: $VAULT_PATH"
    read -p "Create it? (y/n): " CREATE_DIR
    if [ "$CREATE_DIR" == "y" ]; then
        mkdir -p "$VAULT_PATH"
        print_success "Created directory"
    else
        print_error "Installation cancelled"
        exit 1
    fi
fi

# Create .claude directory structure
echo ""
print_info "Creating directory structure..."
mkdir -p "$VAULT_PATH/.claude/agents"
mkdir -p "$VAULT_PATH/.claude/commands"
mkdir -p "$VAULT_PATH/.claude/daily-note-workflow"

# Copy files
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

print_info "Copying workflow files..."
cp -r "$SCRIPT_DIR/agents/"* "$VAULT_PATH/.claude/agents/"
cp -r "$SCRIPT_DIR/commands/"* "$VAULT_PATH/.claude/commands/"
cp "$SCRIPT_DIR/config.json" "$VAULT_PATH/.claude/daily-note-workflow/"
cp "$SCRIPT_DIR/DAILY-NOTE-WORKFLOW.md" "$VAULT_PATH/.claude/"

print_success "Files copied successfully"

# Check dependencies
echo ""
print_info "Checking dependencies..."

# Check Claude Code
if command -v claude &> /dev/null; then
    print_success "Claude Code CLI found"
else
    print_error "Claude Code CLI not found"
    echo "  Install from: https://claude.com/claude-code"
    exit 1
fi

# Check Google Workspace MCP
echo ""
print_info "Checking MCP servers..."

SETTINGS_FILE="$HOME/.claude/settings.json"
if [ -f "$SETTINGS_FILE" ] && grep -q "google-workspace" "$SETTINGS_FILE"; then
    print_success "Google Workspace MCP server configured"
else
    print_warning "Google Workspace MCP server not configured"
    read -p "  Add Google Workspace MCP to settings? (y/n): " ADD_WORKSPACE
    if [ "$ADD_WORKSPACE" == "y" ]; then
        # Backup settings
        cp "$SETTINGS_FILE" "$SETTINGS_FILE.backup"
        print_info "  You'll need to manually add this to ~/.claude/settings.json:"
        echo ""
        echo '  "mcpServers": {'
        echo '    "google-workspace": {'
        echo '      "type": "stdio",'
        echo '      "command": "uvx",'
        echo '      "args": ["workspace-mcp"]'
        echo '    }'
        echo '  }'
        echo ""
        echo "  Install the server first:"
        echo "    pip install workspace-mcp"
        echo "  Repo: https://github.com/taylorwilsdon/google_workspace_mcp"
        echo ""
    fi
fi

# Check Slack MCP
if [ -f "$SETTINGS_FILE" ] && grep -q "slack-server" "$SETTINGS_FILE"; then
    print_success "Slack MCP server configured"
    USE_SLACK=true
else
    print_warning "Slack MCP server not configured (optional)"
    read -p "  Do you want to use Slack integration? (y/n): " WANT_SLACK
    if [ "$WANT_SLACK" == "y" ]; then
        echo ""
        print_info "  To set up Slack MCP:"
        echo "  1. Go to https://api.slack.com/apps"
        echo "  2. Create a new app or use existing"
        echo "  3. Add OAuth scopes: channels:history, channels:read, users:read, search:read"
        echo "  4. Install to workspace and get Bot User OAuth Token"
        echo "  5. Add to ~/.claude/settings.json (see README.md for details)"
        USE_SLACK=true
    else
        USE_SLACK=false
    fi
fi

# Configure config.json
echo ""
print_info "Configuring settings..."

read -p "Your name: " USER_NAME
read -p "Your role (e.g., Product Manager): " USER_ROLE
read -p "Your team: " USER_TEAM

if [ "$USE_SLACK" = true ]; then
    read -p "Your Slack username (e.g., john.doe): " SLACK_USER
    read -p "Your Slack display name (e.g., John Doe): " SLACK_DISPLAY
else
    SLACK_USER="username"
    SLACK_DISPLAY="Display Name"
fi

# Update config.json
CONFIG_FILE="$VAULT_PATH/.claude/daily-note-workflow/config.json"

# Use Python for JSON manipulation (available on macOS)
python3 << EOF
import json

config_path = "$CONFIG_FILE"
with open(config_path, 'r') as f:
    config = json.load(f)

config['user']['name'] = "$USER_NAME"
config['user']['role'] = "$USER_ROLE"
config['user']['team'] = "$USER_TEAM"
config['user']['slack_username'] = "$SLACK_USER"
config['user']['slack_display_name'] = "$SLACK_DISPLAY"

config['paths']['vault_root'] = "$VAULT_PATH"

config['features']['use_slack'] = $([[ "$USE_SLACK" == "true" ]] && echo "True" || echo "False")

with open(config_path, 'w') as f:
    json.dump(config, f, indent=2)

print("Configuration updated")
EOF

print_success "Configuration saved"

# Create CLAUDE.md if doesn't exist
if [ ! -f "$VAULT_PATH/CLAUDE.md" ]; then
    print_info "Creating CLAUDE.md..."
    cat > "$VAULT_PATH/CLAUDE.md" << 'EOFCLAUDE'
# Project Instructions

## Meeting Notes Task Processing

Last processed meeting notes: 2025-01-01 00:00
Last processed daily notes: 2025-01-01 00:00
EOFCLAUDE
    print_success "CLAUDE.md created"
else
    print_warning "CLAUDE.md exists - make sure it has the tracking section"
    echo "  Add this if missing:"
    echo ""
    echo "  ## Meeting Notes Task Processing"
    echo ""
    echo "  Last processed meeting notes: 2025-01-01 00:00"
    echo "  Last processed daily notes: 2025-01-01 00:00"
    echo ""
fi

# Create template directory
print_info "Creating template structure..."
mkdir -p "$VAULT_PATH/Extras/Templates"

if [ ! -f "$VAULT_PATH/Extras/Templates/Template, Daily Note.md" ]; then
    cat > "$VAULT_PATH/Extras/Templates/Template, Daily Note.md" << 'EOFTEMPLATE'
---
created: {{date}}
---
tags:: [[+Daily Notes]]

# {{day_name}}, {{month_name}} {{day}}, {{year}}

<< [[Yesterday]] | [[Tomorrow]] >>

---
### 📅 Daily Tasks



---
# 📝 Notes



---
EOFTEMPLATE
    print_success "Daily note template created"
else
    print_success "Daily note template already exists"
fi

# Create directory structure
print_info "Creating note directories..."
mkdir -p "$VAULT_PATH/Daily Notes"
mkdir -p "$VAULT_PATH/Meetings"
mkdir -p "$VAULT_PATH/Projects"
print_success "Directories created"

# Summary
echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║                  Installation Complete!                    ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
print_success "Workflow installed to: $VAULT_PATH"
echo ""
echo "Next steps:"
echo "  1. Review and customize: $VAULT_PATH/.claude/daily-note-workflow/config.json"
echo "  2. Configure calendar names (see icalPal calendars for list)"
echo "  3. Set up MCP servers if needed (see README.md)"
echo "  4. Test the workflow: cd $VAULT_PATH && claude /daily-note"
echo ""
print_info "Documentation:"
echo "  - Main Guide: $SCRIPT_DIR/README.md"
echo ""

# Offer to open config
read -p "Open config file now? (y/n): " OPEN_CONFIG
if [ "$OPEN_CONFIG" == "y" ]; then
    if command -v code &> /dev/null; then
        code "$CONFIG_FILE"
    elif command -v open &> /dev/null; then
        open "$CONFIG_FILE"
    else
        print_info "Open manually: $CONFIG_FILE"
    fi
fi

print_success "Installation complete!"
