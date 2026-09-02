#!/bin/bash
input=$(cat)

# Extract values from JSON input
cwd=$(echo "$input" | jq -r '.workspace.current_dir')
model_id=$(echo "$input" | jq -r '.model.id')
transcript_path=$(echo "$input" | jq -r '.transcript_path // ""')
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')

# ANSI colors (use $'...' so actual escape chars are stored, not literal \033)
orange=$'\033[38;2;217;119;6m'
green=$'\033[38;2;34;197;94m'
cyan=$'\033[38;2;6;182;212m'
yellow=$'\033[38;2;250;204;21m'
red=$'\033[38;2;239;68;68m'
reset=$'\033[0m'

# Project name + git branch
project=$(basename "$cwd")
cd "$cwd" 2>/dev/null
branch=$(git -c core.useBuiltinFSMonitor=false branch --show-current 2>/dev/null)

# Format cost
cost_display=$(echo "$cost" | awk '{printf "$%.4f", $1}')

# Estimate context usage from transcript file size
# ~4 chars per token is a standard rough approximation
ctx_display=""
if [ -n "$transcript_path" ] && [ -f "$transcript_path" ]; then
    transcript_bytes=$(wc -c < "$transcript_path" 2>/dev/null | tr -d ' ')
    tokens_used=$((transcript_bytes / 4))

    # Context window size based on model ID
    if echo "$model_id" | grep -qiE "1m|1M|1000k"; then
        ctx_limit=1000000
    else
        ctx_limit=200000
    fi

    ctx_pct=$((tokens_used * 100 / ctx_limit))
    ctx_left=$((100 - ctx_pct))
    if [ "$ctx_left" -lt 0 ]; then ctx_left=0; fi

    # Color: green → yellow → red as context fills up
    if [ "$ctx_pct" -gt 80 ]; then
        ctx_color="$red"
    elif [ "$ctx_pct" -gt 50 ]; then
        ctx_color="$yellow"
    else
        ctx_color="$green"
    fi

    ctx_display=" | ${ctx_color}ctx ${ctx_left}% left${reset}"
fi

# Assemble status line
if [ -z "$branch" ]; then
    printf "%s%s%s | %s%s%s%s" \
        "$orange" "$project" "$reset" \
        "$cyan" "$cost_display" "$reset" \
        "$ctx_display"
else
    printf "%s%s%s | %s%s%s | %s%s%s%s" \
        "$orange" "$project" "$reset" \
        "$orange" "$branch" "$reset" \
        "$cyan" "$cost_display" "$reset" \
        "$ctx_display"
fi
