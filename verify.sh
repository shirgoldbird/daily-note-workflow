#!/bin/bash

# Daily Note Workflow - Health Check Script
# Verifies installation and configuration

set -e

echo "════════════════════════════════════════════════════════════"
echo "     Daily Note Workflow - Health Check                    "
echo "════════════════════════════════════════════════════════════"
echo ""

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

ERRORS=0
WARNINGS=0

check_pass() {
    echo -e "${GREEN}✓${NC} $1"
}

check_fail() {
    echo -e "${RED}✗${NC} $1"
    ((ERRORS++))
}

check_warn() {
    echo -e "${YELLOW}⚠${NC} $1"
    ((WARNINGS++))
}

check_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# Check if in a vault directory
if [ ! -d ".claude" ]; then
    check_fail "Not in a vault with .claude directory"
    echo "  Run this script from your vault root"
    exit 1
fi
check_pass "Found .claude directory"

# Check directory structure
echo ""
echo "Checking directory structure..."
if [ -d ".claude/agents" ]; then
    check_pass "agents/ directory exists"
else
    check_fail "agents/ directory missing"
fi

if [ -d ".claude/commands" ]; then
    check_pass "commands/ directory exists"
else
    check_fail "commands/ directory missing"
fi

if [ -d ".claude/daily-note-workflow" ]; then
    check_pass "daily-note-workflow/ directory exists"
else
    check_fail "daily-note-workflow/ directory missing"
fi

# Check required files
echo ""
echo "Checking required files..."

REQUIRED_AGENTS=("daily-briefing.md" "slack-activity.md" "standup.md" "find-tasks.md")
for agent in "${REQUIRED_AGENTS[@]}"; do
    if [ -f ".claude/agents/$agent" ]; then
        check_pass "agents/$agent"
    else
        check_fail "agents/$agent missing"
    fi
done

if [ -f ".claude/commands/daily-note.md" ]; then
    check_pass "commands/daily-note.md"
else
    check_fail "commands/daily-note.md missing"
fi

# Check config
echo ""
echo "Checking configuration..."

if [ -f ".claude/daily-note-workflow/config.json" ]; then
    check_pass "config.json exists"

    # Validate JSON
    if python3 -c "import json; json.load(open('.claude/daily-note-workflow/config.json'))" 2>/dev/null; then
        check_pass "config.json is valid JSON"

        # Check required fields
        if grep -q '"user"' .claude/daily-note-workflow/config.json; then
            check_pass "User configuration present"
        else
            check_fail "User configuration missing"
        fi

        if grep -q '"calendars"' .claude/daily-note-workflow/config.json; then
            check_pass "Calendar configuration present"
        else
            check_fail "Calendar configuration missing"
        fi

        if grep -q '"paths"' .claude/daily-note-workflow/config.json; then
            check_pass "Paths configuration present"
        else
            check_fail "Paths configuration missing"
        fi

        if grep -q '"features"' .claude/daily-note-workflow/config.json; then
            check_pass "Features configuration present"
        else
            check_fail "Features configuration missing"
        fi
    else
        check_fail "config.json is not valid JSON"
    fi
else
    check_fail "config.json missing - run install.sh"
fi

# Check dependencies
echo ""
echo "Checking dependencies..."

if command -v claude &> /dev/null; then
    check_pass "Claude Code CLI installed"
else
    check_fail "Claude Code CLI not found"
fi

# Google Workspace MCP handles calendar events and last working day detection

# Check MCP servers
echo ""
echo "Checking MCP servers..."

SETTINGS_FILE="$HOME/.claude/settings.json"
if [ -f "$SETTINGS_FILE" ]; then
    check_pass "Claude settings.json exists"

    if grep -q "google-workspace" "$SETTINGS_FILE"; then
        check_pass "Google Workspace MCP server configured"
    else
        check_fail "Google Workspace MCP server not configured"
        echo "  Add to ~/.claude/settings.json (see README.md)"
    fi

    if grep -q "slack-server" "$SETTINGS_FILE"; then
        check_pass "Slack MCP server configured"
    else
        check_warn "Slack MCP server not configured (optional)"
        echo "  Set use_slack: false or configure server (see SETUP.md)"
    fi
else
    check_fail "Claude settings.json not found"
fi

# Check vault structure
echo ""
echo "Checking vault structure..."

if [ -f "CLAUDE.md" ]; then
    check_pass "CLAUDE.md exists"

    if grep -q "Meeting Notes Task Processing" CLAUDE.md; then
        check_pass "Tracking section present in CLAUDE.md"
    else
        check_warn "Tracking section missing from CLAUDE.md"
        echo "  Add task processing timestamps (see SETUP.md)"
    fi
else
    check_warn "CLAUDE.md not found"
    echo "  Create with task processing timestamps"
fi

# Check template
if [ -f ".claude/daily-note-workflow/config.json" ]; then
    TEMPLATE_PATH=$(python3 -c "import json; print(json.load(open('.claude/daily-note-workflow/config.json'))['paths']['template_path'])" 2>/dev/null || echo "")

    if [ -n "$TEMPLATE_PATH" ] && [ -f "$TEMPLATE_PATH" ]; then
        check_pass "Daily note template exists"
    else
        check_warn "Daily note template not found at: $TEMPLATE_PATH"
        echo "  Create template or update path in config.json"
    fi
fi

# Check directories from config
if [ -f ".claude/daily-note-workflow/config.json" ]; then
    DAILY_DIR=$(python3 -c "import json; print(json.load(open('.claude/daily-note-workflow/config.json'))['paths']['daily_notes_path'].split('/')[0])" 2>/dev/null || echo "Daily Notes")
    MEETINGS_DIR=$(python3 -c "import json; print(json.load(open('.claude/daily-note-workflow/config.json'))['paths']['meetings_path'])" 2>/dev/null || echo "Meetings")
    PROJECTS_DIR=$(python3 -c "import json; print(json.load(open('.claude/daily-note-workflow/config.json'))['paths']['projects_path'])" 2>/dev/null || echo "Projects")

    if [ -d "$DAILY_DIR" ]; then
        check_pass "$DAILY_DIR/ directory exists"
    else
        check_warn "$DAILY_DIR/ directory missing"
        echo "  Will be created on first run"
    fi

    if [ -d "$MEETINGS_DIR" ]; then
        check_pass "$MEETINGS_DIR/ directory exists"
    else
        check_warn "$MEETINGS_DIR/ directory missing"
        echo "  Create if you want meeting task extraction"
    fi

    if [ -d "$PROJECTS_DIR" ]; then
        check_pass "$PROJECTS_DIR/ directory exists"
    else
        check_warn "$PROJECTS_DIR/ directory missing"
        echo "  Create if you want project-based task organization"
    fi
fi

# Summary
echo ""
echo "════════════════════════════════════════════════════════════"
echo "                        Summary                              "
echo "════════════════════════════════════════════════════════════"

if [ $ERRORS -eq 0 ] && [ $WARNINGS -eq 0 ]; then
    echo -e "${GREEN}✓ All checks passed!${NC}"
    echo ""
    echo "Your workflow is ready to use. Run:"
    echo "  /daily-note"
elif [ $ERRORS -eq 0 ]; then
    echo -e "${YELLOW}⚠ $WARNINGS warning(s) found${NC}"
    echo ""
    echo "Workflow will work but some features may be unavailable."
    echo "Review warnings above and configure optional features as needed."
    echo ""
    echo "You can still run:"
    echo "  /daily-note"
else
    echo -e "${RED}✗ $ERRORS error(s) found${NC}"
    if [ $WARNINGS -gt 0 ]; then
        echo -e "${YELLOW}⚠ $WARNINGS warning(s) found${NC}"
    fi
    echo ""
    echo "Please fix the errors above before running the workflow."
    echo ""
    echo "See SETUP.md for installation instructions."
    exit 1
fi

echo ""
echo "Documentation:"
echo "  • Quick Start: QUICK-START.md"
echo "  • Setup Guide: SETUP.md"
echo "  • Architecture: ARCHITECTURE.md"
echo ""
