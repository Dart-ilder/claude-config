# Claude Code + Cursor IDE Proxy Setup Guide

A self-contained guide for setting up Claude Code CLI and Cursor IDE integration on a remote Linux server behind a corporate HTTP proxy. No sudo access required.

## Prerequisites

- Linux server (tested on Ubuntu/Debian)
- `python3`, `jq`, `curl` available
- Corporate HTTP proxy at `<PROXY_HOST>:<PROXY_PORT>` (e.g. `91.84.100.35:3128`)
- No sudo access needed — everything installs to `$HOME`
- SSH access to the server

## Overview of What Gets Installed

| Component | Location | Purpose |
|-----------|----------|---------|
| `claude` wrapper | `~/bin/claude` | Terminal proxy wrapper for Claude CLI |
| `claude-cursor` | `~/bin/claude-cursor` | Auto-detects Cursor SSE port and launches Claude |
| `fix-cursor-proxy` | `~/bin/fix-cursor-proxy` | Wraps Cursor extension binaries with proxy settings |
| `opencode` wrapper | `~/bin/opencode` | Proxy wrapper for opencode (optional) |
| `claude-trace` | `~/.local/bin/claude-trace` | Python API inspector/dashboard for debugging |
| `proxy-wrapper.sh` | `~/.cursor-server/extensions/proxy-wrapper.sh` | Shared proxy wrapper used by `fix-cursor-proxy` |
| Claude CLI | `~/.local/bin/claude` | Official Claude Code binary |
| `.bashrc` block | `~/.bashrc` | Proxy env vars, PATH, helper functions |

---

## Phase 1: Create Directory Structure

```bash
mkdir -p ~/bin ~/.local/bin ~/.cursor-server/extensions
```

---

## Phase 2: Create Proxy Wrapper Scripts

### 2.1 `~/bin/claude` — Terminal wrapper for Claude CLI

This script sets proxy env vars and finds the Claude binary from multiple possible locations (npm global, `~/.local/bin`, or Cursor extension).

```bash
cat > ~/bin/claude << 'SCRIPT'
#!/bin/bash
# Terminal wrapper for Claude CLI to use VPN proxy
# Location: ~/bin/claude
#
# Looks for claude in these locations (in order):
#   1. npm global install (nvm or system node)
#   2. ~/.local/bin/claude (bash installer)
#   3. Cursor extension binary

export HTTP_PROXY=http://91.84.100.35:3128
export HTTPS_PROXY=http://91.84.100.35:3128
export http_proxy=http://91.84.100.35:3128
export https_proxy=http://91.84.100.35:3128
export NO_PROXY=127.0.0.1,localhost,::1
export no_proxy=127.0.0.1,localhost,::1

# 1. Try npm-installed claude (via nvm)
if [ -d "$HOME/.nvm" ]; then
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
fi
NPM_CLAUDE="$(command -v claude 2>/dev/null || true)"
# Make sure we don't recurse into this script itself
if [ -n "$NPM_CLAUDE" ] && [ "$(readlink -f "$NPM_CLAUDE")" != "$(readlink -f "$0")" ]; then
    exec "$NPM_CLAUDE" "$@"
fi

# 2. Try bash-installed claude
if [ -x "$HOME/.local/bin/claude" ]; then
    exec "$HOME/.local/bin/claude" "$@"
fi

# 3. Try Cursor extension binary
CURSOR_CLAUDE=$(find "$HOME/.cursor-server/extensions"/anthropic.claude-code-* \
    -type f -name "claude.orig" 2>/dev/null | sort -V | tail -1)
if [ -z "$CURSOR_CLAUDE" ]; then
    CURSOR_CLAUDE=$(find "$HOME/.cursor-server/extensions"/anthropic.claude-code-* \
        -type f -name "claude" -executable 2>/dev/null | sort -V | tail -1)
fi
if [ -n "$CURSOR_CLAUDE" ]; then
    exec "$CURSOR_CLAUDE" "$@"
fi

echo "Error: claude binary not found." >&2
echo "Install via: npm install -g @anthropic-ai/claude-code" >&2
exit 1
SCRIPT
chmod +x ~/bin/claude
```

> **Customize:** Replace `91.84.100.35:3128` with your proxy address throughout this guide.

### 2.2 `~/bin/claude-cursor` — Auto-detect Cursor SSE port and launch Claude

This script probes Cursor's node processes to find the Claude Code SSE server port, then launches Claude connected to it.

```bash
cat > ~/bin/claude-cursor << 'SCRIPT'
#!/usr/bin/env bash
# Wrapper to launch Claude Code connected to Cursor's SSE server.
# Automatically detects the current SSE port by probing Cursor's node processes.

set -euo pipefail

find_cursor_sse_port() {
    local ports
    # Get all ports that Cursor's node processes are listening on
    ports=$(ss -tlnp 2>/dev/null \
        | grep -oP '127\.0\.0\.1:\K\d+(?=.*cursor-server)' \
        | sort -u)

    if [[ -z "$ports" ]]; then
        echo "Error: No Cursor server processes found. Is Cursor running?" >&2
        return 1
    fi

    # Probe each port for the Claude Code SSE health endpoint
    for port in $ports; do
        local response
        response=$(curl -s --max-time 1 "http://127.0.0.1:${port}/health" 2>/dev/null || true)
        if [[ "$response" == '{"status":"ok"}' ]]; then
            echo "$port"
            return 0
        fi
    done

    echo "Error: Could not find Claude Code SSE server among Cursor ports: $ports" >&2
    return 1
}

port=$(find_cursor_sse_port)
export CLAUDE_CODE_SSE_PORT="$port"
echo "Detected Cursor SSE port: $port"
exec claude "$@"
SCRIPT
chmod +x ~/bin/claude-cursor
```

### 2.3 `~/bin/fix-cursor-proxy` — Wrap Cursor extension binaries with proxy

Run this after Cursor installs or updates extensions. It replaces extension binaries (Claude, Codex) with thin wrappers that inject proxy env vars before exec-ing the original.

```bash
cat > ~/bin/fix-cursor-proxy << 'SCRIPT'
#!/bin/bash
# fix-cursor-proxy — (re-)wrap extension binaries with proxy settings
# Location: ~/bin/fix-cursor-proxy
#
# Run this after Cursor updates extensions, or on first setup.
# It wraps both codex (ChatGPT) and claude (Anthropic) extension binaries
# so they go through the proxy defined in proxy-wrapper.sh.

set -euo pipefail

EXT_BASE="$HOME/.cursor-server/extensions"
SHARED_WRAPPER="$EXT_BASE/proxy-wrapper.sh"

# Ensure shared proxy-wrapper.sh exists
if [ ! -f "$SHARED_WRAPPER" ]; then
    echo "Error: $SHARED_WRAPPER not found."
    echo "Copy proxy-wrapper.sh to $EXT_BASE/ first."
    exit 1
fi
chmod +x "$SHARED_WRAPPER"

# ── helper: wrap a single binary ────────────────────────────────────
wrap_binary() {
    local bin_path="$1"     # full path to the binary (e.g. .../claude)
    local bin_name
    bin_name="$(basename "$bin_path")"

    if [ ! -f "$bin_path" ]; then
        echo "  [skip] $bin_path does not exist"
        return
    fi

    # If it's already a wrapper script, check if .orig exists
    if head -c 2 "$bin_path" | grep -q '#!'; then
        if grep -q "proxy-wrapper.sh" "$bin_path" 2>/dev/null; then
            echo "  [ok]   $bin_path is already wrapped"
            return
        fi
    fi

    # Backup original binary
    if [ ! -f "${bin_path}.orig" ]; then
        mv "$bin_path" "${bin_path}.orig"
        echo "  [bak]  backed up → ${bin_path}.orig"
    else
        # .orig already exists but current file is not our wrapper — overwrite it
        rm -f "$bin_path"
    fi

    # Create thin wrapper stub
    cat > "$bin_path" <<STUB
#!/bin/bash
# Auto-generated proxy wrapper for $bin_name
# Regenerate with: ~/bin/fix-cursor-proxy
DIR="\$( cd "\$( dirname "\${BASH_SOURCE[0]}" )" && pwd )"
exec "$SHARED_WRAPPER" "\${DIR}/${bin_name}.orig" "\$@"
STUB
    chmod +x "$bin_path"
    echo "  [wrap] $bin_path → uses proxy-wrapper.sh"
}

# ── Codex (ChatGPT extension) ──────────────────────────────────────
echo "=== Codex (ChatGPT) extension ==="
CODEX_BINS=$(find "$EXT_BASE"/openai.chatgpt-*/bin/linux-x86_64/codex 2>/dev/null || true)
if [ -z "$CODEX_BINS" ]; then
    echo "  [skip] ChatGPT extension not found"
else
    while IFS= read -r bin; do
        wrap_binary "$bin"
    done <<< "$CODEX_BINS"
fi

# ── Claude (Anthropic extension) ───────────────────────────────────
echo ""
echo "=== Claude (Anthropic) extension ==="

# The Claude Code extension can store the binary in several places;
# search common locations:
#   anthropic.claude-code-*/cli/claude
#   anthropic.claude-code-*/bin/claude
#   anthropic.claude-code-*/bin/linux-x86_64/claude
#   anthropic.claude-code-*/node_modules/.bin/claude
#   anthropic.claude-code-*/dist/cli/claude
CLAUDE_BINS=$(find "$EXT_BASE"/anthropic.claude-code-* \
    -type f -name "claude" \
    ! -name "*.orig" \
    ! -path "*/node_modules/@anthropic-ai/claude-code/node_modules/*" \
    2>/dev/null || true)

if [ -z "$CLAUDE_BINS" ]; then
    echo "  [skip] Claude extension not found"
    echo ""
    echo "  Hint: list the extension directory to find the binary path:"
    echo "    find ~/.cursor-server/extensions/anthropic.claude-code-* -type f -name 'claude' 2>/dev/null"
    echo "    find ~/.cursor-server/extensions/anthropic.claude-code-* -type f -perm /111 2>/dev/null | head -20"
else
    while IFS= read -r bin; do
        wrap_binary "$bin"
    done <<< "$CLAUDE_BINS"
fi

echo ""
echo "Done. Restart Cursor (or kill the extension host process) to pick up changes."
echo ""
echo "To verify after restart:"
echo "  ps aux | grep -E 'claude|codex' | grep -v grep"
echo "  # Then check env of PID:"
echo "  sudo cat /proc/<PID>/environ | tr '\\0' '\\n' | grep -i proxy"
SCRIPT
chmod +x ~/bin/fix-cursor-proxy
```

### 2.4 `~/bin/opencode` — Proxy wrapper for opencode (optional)

```bash
cat > ~/bin/opencode << 'SCRIPT'
#!/bin/bash
# Wrapper for opencode to use VPN proxy

export HTTP_PROXY=http://91.84.100.35:3128
export HTTPS_PROXY=http://91.84.100.35:3128
export http_proxy=http://91.84.100.35:3128
export https_proxy=http://91.84.100.35:3128

exec ~/.opencode/bin/opencode "$@"
SCRIPT
chmod +x ~/bin/opencode
```

### 2.5 `~/.cursor-server/extensions/proxy-wrapper.sh` — Shared proxy wrapper

Called by the wrapper stubs that `fix-cursor-proxy` creates. Sets proxy env vars and exec's the original binary.

```bash
cat > ~/.cursor-server/extensions/proxy-wrapper.sh << 'SCRIPT'
#!/bin/bash
# Shared proxy wrapper for Cursor extensions (codex, claude, etc.)
# Location: ~/.cursor-server/extensions/proxy-wrapper.sh
#
# This script is called by wrapper stubs that replace original binaries.
# It sets proxy environment variables and exec's the original binary.
#
# Usage: proxy-wrapper.sh /path/to/original.orig [args...]

# Proxy settings (edit these if proxy changes)
export HTTP_PROXY=http://91.84.100.35:3128
export HTTPS_PROXY=http://91.84.100.35:3128
export http_proxy=http://91.84.100.35:3128
export https_proxy=http://91.84.100.35:3128

# First argument is the path to the original binary
ORIG_BIN="$1"
shift

if [ ! -x "$ORIG_BIN" ]; then
    echo "Error: Original binary not found or not executable: $ORIG_BIN" >&2
    exit 1
fi

exec "$ORIG_BIN" "$@"
SCRIPT
chmod +x ~/.cursor-server/extensions/proxy-wrapper.sh
```

---

## Phase 3: Install `claude-trace` API Inspector

`claude-trace` is a Python 3 reverse proxy + live HTML dashboard that intercepts and displays Claude API requests. It requires only the Python standard library.

```bash
cat > ~/.local/bin/claude-trace << 'PYTHONSCRIPT'
#!/usr/bin/env python3
"""
claude-trace: Transparent reverse proxy for Anthropic API with HTML dashboard.
Routes through corporate HTTP proxy. Shows requests with foldable JSON sections.

Usage:
    claude-trace              # start proxy + dashboard
    claude-trace --no-proxy   # skip corporate proxy (direct connection)

Then in another terminal:
    claude-traced             # launches claude through the proxy
"""

import argparse
import json
import sys
import threading
import time
import urllib.request
from http.server import HTTPServer, BaseHTTPRequestHandler
from datetime import datetime

TARGET = "https://api.anthropic.com"
CORPORATE_PROXY = "http://91.84.100.35:3128"
PROXY = None

# Shared state
requests_log = []
requests_lock = threading.Lock()
sse_clients = []
sse_lock = threading.Lock()


def log(msg):
    print(msg, file=sys.stderr, flush=True)


def notify_sse(event_data):
    with sse_lock:
        dead = []
        for client in sse_clients:
            try:
                client.wfile.write(f"data: {event_data}\n\n".encode())
                client.wfile.flush()
            except Exception:
                dead.append(client)
        for c in dead:
            sse_clients.remove(c)


DASHBOARD_HTML = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>Claude API Inspector</title>
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, monospace;
         background: #0d1117; color: #c9d1d9; padding: 16px; }
  h1 { color: #58a6ff; margin-bottom: 8px; font-size: 20px; }
  .subtitle { color: #8b949e; font-size: 13px; margin-bottom: 16px; }
  .request-card { background: #161b22; border: 1px solid #30363d; border-radius: 8px;
                  margin-bottom: 12px; overflow: hidden; }
  .request-header { display: flex; align-items: center; gap: 12px; padding: 12px 16px;
                    cursor: pointer; user-select: none; border-bottom: 1px solid #30363d; }
  .request-header:hover { background: #1c2128; }
  .method { background: #238636; color: #fff; padding: 2px 8px; border-radius: 4px;
            font-size: 12px; font-weight: 600; }
  .path { color: #58a6ff; font-size: 14px; }
  .timestamp { color: #8b949e; font-size: 12px; margin-left: auto; }
  .status { padding: 2px 8px; border-radius: 4px; font-size: 12px; font-weight: 600; }
  .status.ok { background: #238636; color: #fff; }
  .status.err { background: #da3633; color: #fff; }
  .request-body { display: none; padding: 0; }
  .request-body.open { display: block; }
  .section { border-bottom: 1px solid #21262d; }
  .section:last-child { border-bottom: none; }
  .section-header { display: flex; align-items: center; gap: 8px; padding: 10px 16px;
                    cursor: pointer; user-select: none; font-size: 13px; font-weight: 600; }
  .section-header:hover { background: #1c2128; }
  .section-header .arrow { color: #8b949e; font-size: 10px; transition: transform 0.15s; width: 12px; }
  .section-header .arrow.open { transform: rotate(90deg); }
  .section-header .label { color: #d2a8ff; }
  .section-header .badge { background: #30363d; color: #8b949e; padding: 1px 6px;
                           border-radius: 10px; font-size: 11px; font-weight: normal; }
  .section-content { display: none; padding: 0 16px 12px 36px; }
  .section-content.open { display: block; }
  .json-block { background: #0d1117; border: 1px solid #30363d; border-radius: 6px;
                padding: 12px; overflow-x: auto; font-size: 12px; line-height: 1.5;
                max-height: 600px; overflow-y: auto; white-space: pre-wrap; word-break: break-word; }
  .msg-item { background: #0d1117; border: 1px solid #30363d; border-radius: 6px;
              margin-bottom: 6px; overflow: hidden; }
  .msg-header { display: flex; align-items: center; gap: 8px; padding: 8px 12px;
                cursor: pointer; user-select: none; font-size: 12px; }
  .msg-header:hover { background: #1c2128; }
  .msg-role { padding: 1px 6px; border-radius: 4px; font-size: 11px; font-weight: 600; }
  .msg-role.user { background: #1f6feb; color: #fff; }
  .msg-role.assistant { background: #8957e5; color: #fff; }
  .msg-preview { color: #8b949e; font-size: 11px; overflow: hidden; text-overflow: ellipsis;
                 white-space: nowrap; max-width: 70%; }
  .msg-content { display: none; padding: 8px 12px; border-top: 1px solid #21262d; }
  .msg-content.open { display: block; }
  .tool-item { display: flex; align-items: center; gap: 8px; padding: 4px 0; font-size: 13px; }
  .tool-name { color: #79c0ff; }
  .tool-desc { color: #8b949e; font-size: 11px; overflow: hidden; text-overflow: ellipsis;
               white-space: nowrap; max-width: 60%; }
  .system-text { white-space: pre-wrap; word-break: break-word; font-size: 12px;
                 line-height: 1.6; color: #c9d1d9; background: #0d1117; border: 1px solid #30363d;
                 border-radius: 6px; padding: 12px; max-height: 500px; overflow-y: auto; }
  .empty { color: #8b949e; font-style: italic; padding: 20px; text-align: center; }
  .live-dot { width: 8px; height: 8px; background: #3fb950; border-radius: 50%;
              display: inline-block; animation: pulse 2s infinite; }
  @keyframes pulse { 0%,100% { opacity: 1; } 50% { opacity: 0.4; } }
  .token-info { display: flex; gap: 16px; padding: 8px 16px; background: #0d1117;
                font-size: 12px; color: #8b949e; border-bottom: 1px solid #21262d; }
  .token-info span { color: #58a6ff; }
  .content-block { margin-bottom: 8px; padding: 8px; background: #161b22;
                   border-radius: 4px; border-left: 3px solid #30363d; }
  .content-block.tool_use { border-left-color: #d29922; }
  .content-block.tool_result { border-left-color: #3fb950; }
  .content-block.text { border-left-color: #58a6ff; }
  .content-block.thinking { border-left-color: #8957e5; }
  .block-type { font-size: 10px; text-transform: uppercase; color: #8b949e;
                margin-bottom: 4px; font-weight: 600; }
  #controls { display: flex; gap: 8px; margin-bottom: 16px; align-items: center; }
  #controls button { background: #21262d; border: 1px solid #30363d; color: #c9d1d9;
                     padding: 6px 12px; border-radius: 6px; cursor: pointer; font-size: 12px; }
  #controls button:hover { background: #30363d; }
</style>
</head>
<body>
<h1>Claude API Inspector <span class="live-dot"></span></h1>
<div class="subtitle">Capturing requests to api.anthropic.com</div>
<div id="controls">
  <button onclick="expandAll()">Expand All</button>
  <button onclick="collapseAll()">Collapse All</button>
  <button onclick="clearAll()">Clear</button>
  <span style="margin-left:auto;color:#8b949e;font-size:12px" id="count">0 requests</span>
</div>
<div id="requests"><div class="empty">Waiting for requests... Run <code>claude-traced</code> in another terminal.</div></div>

<script>
let requests = [];

function escHtml(s) {
  const d = document.createElement('div');
  d.textContent = s;
  return d.innerHTML;
}

function toggleEl(el) {
  el.classList.toggle('open');
}

function renderSystemPrompt(system) {
  if (!system) return '<div class="json-block" style="color:#8b949e">No system prompt</div>';
  if (typeof system === 'string') return `<div class="system-text">${escHtml(system)}</div>`;
  if (Array.isArray(system)) {
    return system.map((block, i) => {
      const text = block.text || JSON.stringify(block, null, 2);
      const type = block.type || 'text';
      const cacheType = block.cache_control ? ` [cache: ${block.cache_control.type}]` : '';
      const charCount = text.length;
      return `<div class="msg-item">
        <div class="msg-header" onclick="toggleEl(this.nextElementSibling)">
          <span class="arrow">&#9654;</span>
          <span class="msg-role user">${escHtml(type)}${escHtml(cacheType)}</span>
          <span class="badge">${charCount.toLocaleString()} chars</span>
          <span class="msg-preview">${escHtml(text.substring(0, 120))}</span>
        </div>
        <div class="msg-content"><div class="system-text">${escHtml(text)}</div></div>
      </div>`;
    }).join('');
  }
  return `<div class="json-block">${escHtml(JSON.stringify(system, null, 2))}</div>`;
}

function renderContentBlock(block) {
  if (typeof block === 'string') return `<div class="content-block text"><div class="block-type">text</div><div style="white-space:pre-wrap;font-size:12px">${escHtml(block)}</div></div>`;
  const type = block.type || 'unknown';
  let inner = '';
  if (type === 'text') {
    inner = `<div style="white-space:pre-wrap;font-size:12px">${escHtml(block.text || '')}</div>`;
  } else if (type === 'tool_use') {
    inner = `<div style="font-size:12px"><strong>${escHtml(block.name||'')}</strong></div><div class="json-block">${escHtml(JSON.stringify(block.input||{}, null, 2))}</div>`;
  } else if (type === 'tool_result') {
    const content = block.content;
    if (typeof content === 'string') {
      inner = `<div style="font-size:12px">tool_id: ${escHtml(block.tool_use_id||'')}</div><div class="json-block">${escHtml(content.substring(0, 5000))}${content.length > 5000 ? '...' : ''}</div>`;
    } else if (Array.isArray(content)) {
      inner = `<div style="font-size:12px">tool_id: ${escHtml(block.tool_use_id||'')}</div>` + content.map(c => {
        if (c.type === 'text') return `<div class="json-block">${escHtml((c.text||'').substring(0, 5000))}</div>`;
        return `<div class="json-block">${escHtml(JSON.stringify(c, null, 2).substring(0, 2000))}</div>`;
      }).join('');
    } else {
      inner = `<div class="json-block">${escHtml(JSON.stringify(block, null, 2).substring(0, 5000))}</div>`;
    }
  } else if (type === 'thinking') {
    inner = `<div style="white-space:pre-wrap;font-size:12px;color:#d2a8ff">${escHtml((block.thinking||'').substring(0, 5000))}${(block.thinking||'').length > 5000 ? '...' : ''}</div>`;
  } else {
    inner = `<div class="json-block">${escHtml(JSON.stringify(block, null, 2).substring(0, 3000))}</div>`;
  }
  return `<div class="content-block ${type}"><div class="block-type">${escHtml(type)}</div>${inner}</div>`;
}

function renderMessage(msg, idx) {
  const role = msg.role || '?';
  const content = msg.content;
  let preview = '';
  let body = '';
  if (typeof content === 'string') {
    preview = content.substring(0, 120);
    body = `<div style="white-space:pre-wrap;font-size:12px">${escHtml(content)}</div>`;
  } else if (Array.isArray(content)) {
    const types = content.map(b => b.type || 'text');
    const typeCounts = {};
    types.forEach(t => typeCounts[t] = (typeCounts[t]||0) + 1);
    preview = Object.entries(typeCounts).map(([t,c]) => `${c}x ${t}`).join(', ');
    body = content.map(renderContentBlock).join('');
  } else {
    preview = JSON.stringify(content).substring(0, 100);
    body = `<div class="json-block">${escHtml(JSON.stringify(content, null, 2))}</div>`;
  }
  return `<div class="msg-item">
    <div class="msg-header" onclick="toggleEl(this.nextElementSibling)">
      <span class="arrow">&#9654;</span>
      <span class="msg-role ${role}">${escHtml(role)}</span>
      <span class="badge">#${idx}</span>
      <span class="msg-preview">${escHtml(preview)}</span>
    </div>
    <div class="msg-content">${body}</div>
  </div>`;
}

function renderTools(tools) {
  if (!tools || !tools.length) return '<div style="color:#8b949e">No tools</div>';
  return tools.map(t => {
    const desc = (t.description || '').substring(0, 80);
    const schema = JSON.stringify(t, null, 2);
    return `<div class="msg-item">
      <div class="msg-header" onclick="toggleEl(this.nextElementSibling)">
        <span class="arrow">&#9654;</span>
        <span class="tool-name">${escHtml(t.name||'?')}</span>
        <span class="tool-desc">${escHtml(desc)}</span>
      </div>
      <div class="msg-content"><div class="json-block">${escHtml(schema)}</div></div>
    </div>`;
  }).join('');
}

function renderRequest(req, idx) {
  const statusClass = (req.status && req.status < 400) ? 'ok' : 'err';
  const data = req.data || {};
  const msgCount = (data.messages || []).length;
  const toolCount = (data.tools || []).length;
  const model = data.model || '?';
  const maxTokens = data.max_tokens || '?';

  let sections = '';

  // Metadata
  const meta = { model: data.model, max_tokens: data.max_tokens, stream: data.stream,
                 temperature: data.temperature, top_p: data.top_p, top_k: data.top_k };
  const metaFiltered = Object.fromEntries(Object.entries(meta).filter(([k,v]) => v !== undefined));
  sections += `<div class="section">
    <div class="section-header" onclick="toggleEl(this.querySelector('.arrow'));toggleEl(this.nextElementSibling)">
      <span class="arrow">&#9654;</span><span class="label">Metadata</span>
    </div>
    <div class="section-content"><div class="json-block">${escHtml(JSON.stringify(metaFiltered, null, 2))}</div></div>
  </div>`;

  // System prompt
  const systemBlocks = Array.isArray(data.system) ? data.system.length : (data.system ? 1 : 0);
  sections += `<div class="section">
    <div class="section-header" onclick="toggleEl(this.querySelector('.arrow'));toggleEl(this.nextElementSibling)">
      <span class="arrow">&#9654;</span><span class="label">System Prompt</span>
      <span class="badge">${systemBlocks} block(s)</span>
    </div>
    <div class="section-content">${renderSystemPrompt(data.system)}</div>
  </div>`;

  // Tools
  sections += `<div class="section">
    <div class="section-header" onclick="toggleEl(this.querySelector('.arrow'));toggleEl(this.nextElementSibling)">
      <span class="arrow">&#9654;</span><span class="label">Tools</span>
      <span class="badge">${toolCount}</span>
    </div>
    <div class="section-content">${renderTools(data.tools)}</div>
  </div>`;

  // Messages
  sections += `<div class="section">
    <div class="section-header" onclick="toggleEl(this.querySelector('.arrow'));toggleEl(this.nextElementSibling)">
      <span class="arrow">&#9654;</span><span class="label">Messages</span>
      <span class="badge">${msgCount}</span>
    </div>
    <div class="section-content">${(data.messages||[]).map((m,i) => renderMessage(m, i)).join('')}</div>
  </div>`;

  // Raw JSON
  sections += `<div class="section">
    <div class="section-header" onclick="toggleEl(this.querySelector('.arrow'));toggleEl(this.nextElementSibling)">
      <span class="arrow">&#9654;</span><span class="label">Raw JSON</span>
      <span class="badge">${JSON.stringify(data).length.toLocaleString()} chars</span>
    </div>
    <div class="section-content"><div class="json-block">${escHtml(JSON.stringify(data, null, 2))}</div></div>
  </div>`;

  return `<div class="request-card" id="req-${idx}">
    <div class="request-header" onclick="toggleEl(document.getElementById('body-${idx}'))">
      <span class="method">${escHtml(req.method)}</span>
      <span class="path">${escHtml(req.path)}</span>
      <span class="badge">${escHtml(model)}</span>
      <span class="badge">${msgCount} msgs</span>
      <span class="badge">${toolCount} tools</span>
      <span class="status ${statusClass}">${req.status || '...'}</span>
      <span class="timestamp">${escHtml(req.time)}</span>
    </div>
    <div class="request-body" id="body-${idx}">${sections}</div>
  </div>`;
}

function renderAll() {
  const container = document.getElementById('requests');
  if (requests.length === 0) {
    container.innerHTML = '<div class="empty">Waiting for requests... Run <code>claude-traced</code> in another terminal.</div>';
  } else {
    container.innerHTML = requests.map((r, i) => renderRequest(r, i)).join('');
  }
  document.getElementById('count').textContent = requests.length + ' request(s)';
}

function expandAll() {
  document.querySelectorAll('.request-body,.section-content,.msg-content').forEach(e => e.classList.add('open'));
  document.querySelectorAll('.arrow').forEach(e => e.classList.add('open'));
}
function collapseAll() {
  document.querySelectorAll('.request-body,.section-content,.msg-content').forEach(e => e.classList.remove('open'));
  document.querySelectorAll('.arrow').forEach(e => e.classList.remove('open'));
}
function clearAll() { requests = []; renderAll(); }

// SSE live updates
const evtSource = new EventSource('/events');
evtSource.onmessage = function(event) {
  const data = JSON.parse(event.data);
  if (data.type === 'new_request') {
    requests.push(data.request);
    renderAll();
    // Auto-scroll to bottom
    window.scrollTo(0, document.body.scrollHeight);
  }
};
evtSource.onerror = function() { console.log('SSE reconnecting...'); };
</script>
</body>
</html>"""


class DashboardHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/events':
            self.send_response(200)
            self.send_header('Content-Type', 'text/event-stream')
            self.send_header('Cache-Control', 'no-cache')
            self.send_header('Connection', 'keep-alive')
            self.send_header('Access-Control-Allow-Origin', '*')
            self.end_headers()
            with sse_lock:
                sse_clients.append(self)
            # Keep connection open
            try:
                while True:
                    time.sleep(1)
            except (BrokenPipeError, ConnectionResetError, OSError):
                pass
            finally:
                with sse_lock:
                    if self in sse_clients:
                        sse_clients.remove(self)
            return

        if self.path == '/api/requests':
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            with requests_lock:
                self.wfile.write(json.dumps(requests_log).encode())
            return

        # Serve dashboard
        self.send_response(200)
        self.send_header('Content-Type', 'text/html; charset=utf-8')
        self.end_headers()
        self.wfile.write(DASHBOARD_HTML.encode())

    def log_message(self, fmt, *args):
        pass


class ProxyHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        self._proxy_request("POST")

    def do_GET(self):
        self._proxy_request("GET")

    def do_PUT(self):
        self._proxy_request("PUT")

    def do_DELETE(self):
        self._proxy_request("DELETE")

    def do_PATCH(self):
        self._proxy_request("PATCH")

    def _proxy_request(self, method):
        url = TARGET + self.path
        content_length = int(self.headers.get("Content-Length", 0))
        body = self.rfile.read(content_length) if content_length > 0 else None

        # Parse and store request
        entry = {
            "method": method,
            "path": self.path,
            "time": datetime.now().strftime("%H:%M:%S"),
            "data": {},
            "status": None,
        }

        if body:
            try:
                entry["data"] = json.loads(body)
            except json.JSONDecodeError:
                entry["data"] = {"_raw": body.decode("utf-8", errors="replace")[:5000]}

        log(f">>> {method} {self.path} ({len(body or b'')} bytes)")

        # Build proxied request — strip accept-encoding to prevent gzip
        req = urllib.request.Request(url, data=body, method=method)
        skip = {"host", "transfer-encoding", "connection", "accept-encoding"}
        for key, val in self.headers.items():
            if key.lower() not in skip:
                req.add_header(key, val)
        req.add_header("Host", "api.anthropic.com")
        req.add_header("Accept-Encoding", "identity")

        if PROXY:
            proxy_handler = urllib.request.ProxyHandler({"https": PROXY, "http": PROXY})
            opener = urllib.request.build_opener(proxy_handler)
        else:
            opener = urllib.request.build_opener()

        try:
            resp = opener.open(req, timeout=300)
            status = resp.status
            resp_headers = resp.headers
            resp_body = resp.read()

            entry["status"] = status
            log(f"<<< {status}")

            self.send_response(status)
            for key, val in resp_headers.items():
                if key.lower() not in {"transfer-encoding", "connection", "content-encoding"}:
                    self.send_header(key, val)
            self.send_header("Content-Length", str(len(resp_body)))
            self.end_headers()
            self.wfile.write(resp_body)

        except urllib.error.HTTPError as e:
            entry["status"] = e.code
            log(f"<<< HTTP Error: {e.code}")
            err_body = e.read()
            self.send_response(e.code)
            for key, val in e.headers.items():
                if key.lower() not in {"transfer-encoding", "connection", "content-encoding"}:
                    self.send_header(key, val)
            self.send_header("Content-Length", str(len(err_body)))
            self.end_headers()
            self.wfile.write(err_body)

        except Exception as e:
            entry["status"] = 502
            log(f"<<< Error: {e}")
            err_msg = str(e).encode()
            self.send_response(502)
            self.send_header("Content-Length", str(len(err_msg)))
            self.end_headers()
            self.wfile.write(err_msg)

        # Store and notify dashboard
        with requests_lock:
            requests_log.append(entry)
        notify_sse(json.dumps({"type": "new_request", "request": entry}))

    def log_message(self, fmt, *args):
        pass


def main():
    global PROXY

    parser = argparse.ArgumentParser(description="Claude API Inspector - reverse proxy with HTML dashboard")
    parser.add_argument("--port", type=int, default=4040, help="Proxy port (default: 4040)")
    parser.add_argument("--dashboard-port", type=int, default=4041, help="Dashboard port (default: 4041)")
    parser.add_argument("--no-proxy", action="store_true",
                        help="Skip corporate proxy, connect directly")
    args = parser.parse_args()

    PROXY = None if args.no_proxy else CORPORATE_PROXY

    # Start dashboard server in background thread
    dashboard = HTTPServer(("127.0.0.1", args.dashboard_port), DashboardHandler)
    dash_thread = threading.Thread(target=dashboard.serve_forever, daemon=True)
    dash_thread.start()

    # Start proxy server
    proxy = HTTPServer(("127.0.0.1", args.port), ProxyHandler)

    log(f"Proxy:      http://127.0.0.1:{args.port}")
    log(f"Dashboard:  http://127.0.0.1:{args.dashboard_port}")
    log(f"Upstream:   {TARGET}")
    log(f"Corp proxy: {PROXY or 'disabled (direct)'}")
    log("")
    log("Launch Claude with:  claude-traced")

    try:
        proxy.serve_forever()
    except KeyboardInterrupt:
        log("\nShutting down.")
        proxy.shutdown()
        dashboard.shutdown()


if __name__ == "__main__":
    main()
PYTHONSCRIPT
chmod +x ~/.local/bin/claude-trace
```

---

## Phase 4: Install Claude CLI

Install the official Claude Code binary to `~/.local/bin/claude` (no sudo needed).

```bash
HTTP_PROXY=http://91.84.100.35:3128 HTTPS_PROXY=http://91.84.100.35:3128 \
  curl -fsSL https://claude.ai/install.sh | bash
```

This installs to `~/.local/bin/claude`.

---

## Phase 5: Configure `.bashrc`

Append the following block to `~/.bashrc`. It sets proxy env vars, adds `~/bin` and `~/.local/bin` to PATH, defines the `claude()` shell function for IDE integration, and sets up the `claude-trace` alias.

```bash
cat >> ~/.bashrc << 'BASHRC'

# === Claude + Cursor dev environment ===
# Corporate proxy
export HTTP_PROXY=http://91.84.100.35:3128
export HTTPS_PROXY=http://91.84.100.35:3128

# PATH additions
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"

# Keybindings: Ctrl+Backspace sends ^H in Windows Terminal.
bind '"\C-h": backward-kill-word'
bind '"\C-?": backward-delete-char'

# Claude Code IDE integration with Cursor
claude() {
    if [ -z "$VSCODE_IPC_HOOK_CLI" ]; then
        local latest_sock
        latest_sock=$(ls -t /run/user/$(id -u)/vscode-ipc-*.sock 2>/dev/null | head -1)
        if [ -n "$latest_sock" ]; then
            export VSCODE_IPC_HOOK_CLI="$latest_sock"
        fi
    fi
    if [ -z "$CLAUDE_CODE_SSE_PORT" ]; then
        local sse_port
        for pid in $(pgrep -u "$(id -u)" -f 'bash.*cursor-server.*shellIntegration' 2>/dev/null); do
            sse_port=$(tr '\0' '\n' < /proc/"$pid"/environ 2>/dev/null | grep '^CLAUDE_CODE_SSE_PORT=' | cut -d= -f2)
            if [ -n "$sse_port" ]; then
                export CLAUDE_CODE_SSE_PORT="$sse_port"
                break
            fi
        done
    fi
    no_proxy=localhost,127.0.0.1 NO_PROXY=localhost,127.0.0.1 command claude --ide "$@"
}

# claude-trace: API inspector proxy + dashboard
alias claude-trace='python3 ~/.local/bin/claude-trace'
claude-traced() {
    no_proxy=localhost,127.0.0.1 NO_PROXY=localhost,127.0.0.1 ANTHROPIC_BASE_URL=http://127.0.0.1:4040 claude "$@"
}
# === End Claude + Cursor dev environment ===
BASHRC
```

### What the `claude()` function does

When you run `claude` in a terminal opened from Cursor:
1. **Detects the VS Code IPC socket** — finds the newest `vscode-ipc-*.sock` so Claude can communicate with the Cursor editor (file edits, diagnostics, etc.)
2. **Detects the SSE port** — scans Cursor's shell integration processes for `CLAUDE_CODE_SSE_PORT` so Claude can connect to the extension's SSE server
3. **Bypasses proxy for localhost** — sets `no_proxy=localhost,127.0.0.1` so local IPC connections don't route through the corporate proxy
4. **Launches with `--ide` flag** — tells Claude CLI it's running in IDE mode

---

## Phase 6: Verify

Reload your shell and run these checks:

```bash
# Reload
source ~/.bashrc

# Check Claude CLI is installed and reachable
claude --version

# Check proxy env vars are set
env | grep -i proxy

# Check all bin scripts are executable
ls -la ~/bin/

# Check claude-trace is available
which claude-trace || alias claude-trace

# Test Claude interactively (will connect through proxy)
claude
```

---

## How It All Fits Together

```
Terminal (outside Cursor)          Cursor IDE terminal
        |                                  |
   ~/bin/claude                     claude() function in .bashrc
   (sets proxy vars,                (auto-detects IPC socket +
    finds binary)                    SSE port, then runs
        |                            `command claude --ide`)
        v                                  |
  ~/.local/bin/claude  <-------------------+
  (official Claude CLI binary)
        |
        | HTTP_PROXY / HTTPS_PROXY
        v
  Corporate Proxy (91.84.100.35:3128)
        |
        v
  api.anthropic.com
```

### Cursor Extension Proxy Flow

When Cursor runs its Claude extension natively:

```
Cursor extension host
        |
  anthropic.claude-code-*/claude   (wrapper stub created by fix-cursor-proxy)
        |
  proxy-wrapper.sh                 (sets HTTP_PROXY, HTTPS_PROXY)
        |
  claude.orig                      (original binary)
        |
        v
  Corporate Proxy → api.anthropic.com
```

### API Inspector Flow (`claude-trace`)

```
Terminal 1:  claude-trace           (starts proxy on :4040, dashboard on :4041)
Terminal 2:  claude-traced          (runs claude with ANTHROPIC_BASE_URL=http://127.0.0.1:4040)
                |
                v
          claude-trace proxy (:4040)  ---> Corporate Proxy ---> api.anthropic.com
                |
                v
          Dashboard (:4041)           (live HTML view of all API requests)
```

---

## Maintenance

### After Cursor updates extensions

```bash
fix-cursor-proxy
```

This re-wraps any new extension binaries with proxy settings.

### Changing the proxy address

Update the proxy IP/port in these files:
- `~/bin/claude` (lines 9-14)
- `~/bin/opencode` (lines 4-7)
- `~/.cursor-server/extensions/proxy-wrapper.sh` (lines 11-14)
- `~/.local/bin/claude-trace` (line 24, `CORPORATE_PROXY` variable)
- `~/.bashrc` (the `HTTP_PROXY`/`HTTPS_PROXY` exports)

### Troubleshooting

```bash
# Check if proxy is reachable
curl -x http://91.84.100.35:3128 -s https://api.anthropic.com/ -o /dev/null -w "%{http_code}"

# Check which claude binary is being used
which claude
readlink -f $(which claude)

# Check if Cursor IPC socket exists
ls -la /run/user/$(id -u)/vscode-ipc-*.sock

# Check if Claude can reach the API
HTTP_PROXY=http://91.84.100.35:3128 HTTPS_PROXY=http://91.84.100.35:3128 claude --version
```
