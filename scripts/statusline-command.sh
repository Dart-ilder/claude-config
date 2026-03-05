#!/bin/bash
input=$(cat)

# Parse fields
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // 0')
agent=$(echo "$input" | jq -r '.agent.name // ""')
workdir=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // ""')
session=$(echo "$input" | jq -r '.session_id // ""')

# Shorten workdir to last 2 components
if [ -n "$workdir" ]; then
  workdir=$(echo "$workdir" | rev | cut -d'/' -f1-2 | rev)
fi

# Truncate session ID to first 8 chars
if [ -n "$session" ]; then
  session="${session:0:8}"
fi

# Color for context percentage: green if <=40%, red if >40%
used_int=${used_pct%.*}
if [ "$used_int" -gt 40 ] 2>/dev/null; then
  ctx_color="\033[31m"  # red
else
  ctx_color="\033[32m"  # green
fi
reset="\033[0m"
dim="\033[2m"

# Build left side: context % + agent
left="ctx:${used_pct}%"
if [ -n "$agent" ]; then
  left="${left} | ${agent}"
fi

# Build right side: workdir + session id
right=""
if [ -n "$workdir" ]; then
  right="${workdir}"
fi
if [ -n "$session" ]; then
  if [ -n "$right" ]; then
    right="${right} | ${session}"
  else
    right="${session}"
  fi
fi

# Output with ANSI colors
# Left: colored context + agent, Right: dim workdir + session
echo -e "${ctx_color}${left}${reset}    ${dim}${right}${reset}"
