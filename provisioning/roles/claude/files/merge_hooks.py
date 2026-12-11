#!/usr/bin/env python3
"""Merge dotfiles-managed settings into ~/.claude/settings.json.

Usage: merge_hooks.py <hooks.json> <settings.json> [--statusline <command>]
                       [--defaults <defaults.json>]

Hooks from <hooks.json> are merged additively: only commands not already
present for their event (compared by the inner "command" string) are
added — every other key and every other hook already in <settings.json>
is left untouched.

When --statusline is given, settings["statusLine"] is set to
{"type": "command", "command": <command>} whenever it differs from the
current value, so the dotfiles-managed statusline command stays in sync
across machines (this one field is overwritten rather than merged, since
there's no meaningful per-machine customization to preserve for it).

When --defaults is given, every key from <defaults.json> that is missing
in <settings.json> is added (recursively into nested objects). Keys that
already exist are never touched, so per-machine changes (e.g. switching
the theme) survive re-runs.

Idempotent: re-running never duplicates hook entries and never rewrites
statusLine unless it actually changed. Prints "changed" or "unchanged"
on the last line so the calling Ansible task can set changed_when
correctly.
"""
import json
import sys
from pathlib import Path


def add_missing(target, defaults):
    """Copy keys from defaults that target lacks; recurse into dicts."""
    changed = False
    for key, value in defaults.items():
        if key not in target:
            target[key] = value
            changed = True
        elif isinstance(value, dict) and isinstance(target[key], dict):
            changed = add_missing(target[key], value) or changed
    return changed


def main():
    hooks_path, settings_path = sys.argv[1], sys.argv[2]
    opts = dict(zip(sys.argv[3::2], sys.argv[4::2]))
    statusline_command = opts.get("--statusline")

    with open(hooks_path) as f:
        canonical = json.load(f)

    settings_file = Path(settings_path)
    if settings_file.exists() and settings_file.stat().st_size > 0:
        with open(settings_file) as f:
            settings = json.load(f)
    else:
        settings = {}

    hooks = settings.setdefault("hooks", {})
    changed = False

    for event, commands in canonical.items():
        entries = hooks.setdefault(event, [])
        for command in commands:
            already_present = any(
                h.get("command") == command
                for entry in entries
                for h in entry.get("hooks", [])
            )
            if not already_present:
                entries.append({"hooks": [{"type": "command", "command": command}]})
                changed = True

    if statusline_command is not None:
        desired = {"type": "command", "command": statusline_command}
        if settings.get("statusLine") != desired:
            settings["statusLine"] = desired
            changed = True

    if "--defaults" in opts:
        with open(opts["--defaults"]) as f:
            changed = add_missing(settings, json.load(f)) or changed

    if changed:
        settings_file.parent.mkdir(parents=True, exist_ok=True)
        with open(settings_file, "w") as f:
            json.dump(settings, f, indent=2)
            f.write("\n")

    print("changed" if changed else "unchanged")


if __name__ == "__main__":
    main()
