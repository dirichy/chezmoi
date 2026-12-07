#!/usr/bin/env python3
"""Check apply maintenance and manual resource initialization in a minimal, fully isolated source tree."""

import os
from pathlib import Path
import shutil
import subprocess
import sys

repo, temporary = map(Path, sys.argv[1:])
root = temporary / "maintenance"
source, home = root / "source", root / "home"
source.mkdir(parents=True)
home.mkdir()
log = root / "events"
log.write_text("")
files = [
    "run_after_reconcile-user-services.sh.tmpl",
    "run_once_before_configure-chezmoi-git-hooks.sh.tmpl",
    ".chezmoitemplates/install-app-resources",
    ".chezmoitemplates/preferChezmoiDownloads",
    "ignore/bin/dotfiles-packages",
    "dot_config/nvim/init.lua",
]
for name in files:
    target = source / name
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(repo / name, target)
# Only the manual entry uses the mock application commands.
(source / ".chezmoiignore").write_text(".config\nignore\n")
helper = source / "ignore/bin/dotfiles-services"
helper.parent.mkdir(parents=True, exist_ok=True)
helper.write_text('#!/bin/sh\nprintf "services\\n" >> "$TEST_MAINTENANCE_LOG"\n')
helper.chmod(0o755)
(home / ".config/yazi").mkdir(parents=True)
(home / ".config/yazi/package.toml").write_text("")
for name in ("nvim/init.lua", "mihomo/config.yaml"):
    target = home / ".config" / name
    target.parent.mkdir()
    target.touch()
(source / ".chezmoitemplates/install-common").write_text(
    'printf "system:%s\\n" {{ .checkOnly }} >> "$TEST_MAINTENANCE_LOG"\n'
)
config = root / "config.toml"
fixture = (repo / "ignore/tests/fixtures/linux-headless.toml").read_text()
fixture = fixture.replace('[data.apps.mihomo]\nenabled = false', '[data.apps.mihomo]\nenabled = true')
config.write_text(fixture)
subprocess.run(["git", "init", "-q", str(source)], check=True)
# Functions take precedence over standard Homebrew PATH entries on macOS too.
shell_env = root / "bash-env"
shell_env.write_text('''
nvim() { printf 'nvim\\n' >> "$TEST_MAINTENANCE_LOG"; return "${TEST_NVIM_EXIT:-0}"; }
ya() { printf 'yazi\\n' >> "$TEST_MAINTENANCE_LOG"; }
mihomo() { printf 'mihomo\\n' >> "$TEST_MAINTENANCE_LOG"; }
''')
env = {key: value for key, value in os.environ.items() if not key.startswith("DOTFILES_")}
env.update(HOME=str(home), XDG_CONFIG_HOME=str(home / ".config"),
           XDG_CACHE_HOME=str(home / ".cache"), XDG_DATA_HOME=str(home / ".local/share"),
           XDG_STATE_HOME=str(home / ".local/state"), BASH_ENV=str(shell_env),
           TEST_MAINTENANCE_LOG=str(log))
options = ["--destination", str(home), "--config", str(config), "--cache", str(root / "cache"),
           "--persistent-state", str(root / "state"), "--refresh-externals=never", "--no-tty"]
apply = ["chezmoi", "--source", str(source), *options, "apply", "--keep-going"]
packages = ["bash", str(source / "ignore/bin/dotfiles-packages")]


def run(command, extra=None, expected=0):
    log.write_text("")
    result = subprocess.run(command, env=dict(env, **(extra or {})), capture_output=True, text=True)
    assert result.returncode == expected, result
    return log.read_text().splitlines()


# Skip flags only affect this apply; they must not consume run_once state.
assert run(apply, dict(DOTFILES_SKIP_HOOKS="1", DOTFILES_SKIP_SERVICES="1")) == []
assert run(apply) == ["services"]
assert subprocess.check_output(["git", "-C", str(source), "config", "--get", "core.hooksPath"], text=True).strip() == ".githooks"
assert run(apply) == ["services"]
plugin = source / "dot_config/nvim/init.lua"
plugin.write_text(plugin.read_text() + "\n-- fixture configuration change\n")
assert run(apply) == ["services"]
assert run([*packages, "--check", *options]) == ["system:true"]
assert run([*packages, "--system-only", *options]) == ["system:false"]
assert run([*packages, *options]) == ["system:false", "yazi", "nvim", "mihomo"]
# A failed app initializer still allows the others to run.
assert run([*packages, "--resources-only", *options], dict(TEST_NVIM_EXIT="7"), expected=1) == ["yazi", "nvim", "mihomo"]
assert run([*packages, *options], dict(DOTFILES_SKIP_APP_INIT="1")) == ["system:false"]
# A future change to daily service capabilities is picked up without reinstalling.
helper.write_text(helper.read_text() + 'printf "new-service-capability\\n" >> "$TEST_MAINTENANCE_LOG"\n')
assert run(apply) == ["services", "new-service-capability"]
print("Maintenance: apply hooks and manual resource initialization passed")
