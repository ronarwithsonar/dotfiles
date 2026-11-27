#!/usr/bin/env bash
# Dracula custom plugin: show current focus task in tmux status bar.
#
# Called by dracula.sh as custom:dracula-todo.sh: tmux.nix copies this file
# into the Nix dracula plugin's scripts/ dir, where dracula looks for it.
#
# Selection order:
#   1. Any task tagged 'wip:1' (set via ctrl-w in the todo-fzf popup) –
#      shown with a ▶️ prefix to make the "working on this" state obvious.
#   2. Otherwise, first priority-A task (legacy behaviour).
#   3. Otherwise, "no tasks".
#
# Task text is stripped of priority prefix, spec-position creation date,
# +project / @context tags, and key:value metadata, then truncated to 40 chars.

todo.sh -p -d "$HOME/.config/todo/config" ls 3>/dev/null \
  | awk '
      # --- Selection: prefer wip:1, else first (A) ---
      /^--$/       { exit }
      /^TODO:/     { exit }
      NF == 0      { next }
      $2 == "x"    { next }

      /(^| )wip:1( |$)/ && !wip_line { wip_line = $0; next }
      /\(A\)/ && !a_line             { a_line = $0 }

      END {
        if (wip_line) { line = wip_line; prefix = " ▶ " }
        else if (a_line) { line = a_line; prefix = " " }
        else { print " no tasks"; exit }

        sub(/^[0-9]+ /, "", line)                                    # drop line number
        while (sub(/^\([A-Z]\) +/, "", line)) {}                     # drop leading priority (handles duplicates)
        sub(/^[0-9]{4}-[0-9]{2}-[0-9]{2} /, "", line)                # drop leading spec-position creation date
        gsub(/ +[A-Za-z][A-Za-z0-9_]*:[A-Za-z0-9_+\-]+/, "", line)   # drop all key:value metadata
        gsub(/ +\+[^ ]+/, "", line)                                  # drop +project tags
        gsub(/ +@[^ ]+/, "", line)                                   # drop @context tags
        sub(/[[:space:]]+$/, "", line)                               # trim trailing whitespace
        sub(/-.*/, "", line)                                        # strip " -" and everything after
        print prefix substr(line, 1, 40)
      }
  '
