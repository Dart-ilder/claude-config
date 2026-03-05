---
name: sync-servers
description: Transfer files or directories between Ligandpro and Selectel-Lobachevsky servers. Use when the user asks to send, sync, transfer, copy, or move data between servers, or mentions "sync to selectel", "send to ligandpro", "transfer data", or "rsync between servers".
---

# Server Data Transfer

Transfer files and directories between two connected servers: **Ligandpro** (hostname: `drug`) and **Selectel-Lobachevsky** (hostname: `Lobachevsky`).

## Setup

Both servers have SSH key-based authentication configured:
- Ligandpro connects to selectel via: `ssh selectel-lobachevsky`
- Selectel connects to ligandpro via: `ssh ligandpro`

Default projects directory on both: `/mnt/ligandpro/data/sharov/projects`

## Procedure

### Step 1: Detect current server

Run `hostname` to determine which server you are on:
- `drug` → you are on **Ligandpro**, remote is `selectel-lobachevsky`
- `Lobachevsky` → you are on **Selectel-Lobachevsky**, remote is `ligandpro`

### Step 2: Determine what to transfer

Ask the user if not clear:
- **Source path**: file or directory to send. If a relative path or project name is given, resolve it under `/mnt/ligandpro/data/sharov/projects/`.
- **Destination path**: where to put it on the remote. Default: same relative path under `/mnt/ligandpro/data/sharov/projects/` on the other server.
- **Direction**: push (default, send from here to remote) or pull (fetch from remote to here).

### Step 3: Execute transfer

Use `rsync` for transfers. Build the command following this pattern:

```bash
# Push to remote (default)
rsync -avzP --stats <source_path> <remote_host>:<dest_path>

# Pull from remote
rsync -avzP --stats <remote_host>:<source_path> <dest_path>
```

Flags:
- `-a`: archive mode (preserves permissions, timestamps, symlinks)
- `-v`: verbose
- `-z`: compress during transfer
- `-P`: show progress and allow resume of partial transfers
- `--stats`: show transfer summary

### Step 4: Verify

After transfer, run `ssh <remote_host> "ls -lh <dest_path>"` to confirm the data arrived.

## Rules

- ALWAYS detect the current server first via `hostname` before building any command.
- ALWAYS show the user the rsync command you plan to run and get confirmation before executing, as transfers can be large and time-consuming.
- For large transfers (whole directories, datasets), suggest using `--dry-run` first so the user can review what will be transferred.
- If transferring a directory, ensure the trailing slash is correct: `dir/` syncs contents, `dir` syncs the directory itself.
- Use `--exclude` to skip unnecessary files if the user mentions it (e.g., `__pycache__`, `.git`, `*.pyc`, `wandb/`).
- If a transfer fails or stalls, it is safe to re-run the same rsync command — it will resume where it left off.
