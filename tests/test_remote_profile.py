"""Render real chezmoi templates; never apply to the user's home."""
import json
import shlex
import os
import tempfile
from pathlib import Path
import subprocess
import tomllib
import unittest

ROOT = Path(__file__).resolve().parents[1]
REMOTE = {"chezmoi", "mise", "git", "gh", "git-lfs", "lazygit", "delta",
          "worktrunk", "fish", "starship", "fzf", "ripgrep", "fd", "bat",
          "eza", "jq", "zoxide", "neovim", "tree-sitter-cli",
          "lua-language-server", "stylua", "selene", "rumdl", "shellcheck",
          "pkgconf", "docker", "docker-engine", "docker-compose", "docker-buildx"}

def render(path, profile=None, machine="work", system="linux", content=None, context=None):
    data = {"machine_type": machine, "email": "test@example.com",
            "full_name": "Test", "dev_folder": "/home/test/Developer",
            "signing_key": "", "chezmoi": {"os": system, "arch": "arm64",
                                         "homeDir": "/home/test"}}
    if profile is not None:
        data["profile"] = profile
    if context is not None:
        data["context"] = context
    result = subprocess.run(
        ["chezmoi", "--source", str(ROOT), "--override-data", json.dumps(data),
         "execute-template"], input=content if content is not None else (ROOT / path).read_text(),
        text=True, capture_output=True, check=True)
    return result.stdout

class RemoteProfileTests(unittest.TestCase):
    def test_explicit_remote_package_set(self):
        for machine in ("work", "personal"):
            script = render(".chezmoiscripts/run_onchange_before_linux-install-packages.sh.tmpl", "remote", machine)
            packages = {json.loads(line[5:]) for line in script.splitlines() if line.startswith("brew ")}
            self.assertEqual(packages, REMOTE)
            self.assertNotIn("tap ", script)

    def test_dev_server_reuses_system_docker_and_installs_rex(self):
        packages = render(".chezmoiscripts/run_onchange_before_linux-install-packages.sh.tmpl",
                          "remote", "dev-server")
        formulas = {json.loads(line[5:]) for line in packages.splitlines() if line.startswith("brew ")}
        self.assertEqual(formulas, REMOTE - {"docker", "docker-engine", "docker-compose", "docker-buildx"})
        script = render(".chezmoiscripts/run_onchange_after_20-linux-remote-services.sh.tmpl",
                        "remote", "dev-server")
        with tempfile.TemporaryDirectory() as temporary:
            folder = Path(temporary)
            log = folder / "commands"
            commands = {
                "systemctl": '#!/bin/sh\ntest "$*" = "is-active --quiet docker.service"\n',
                "getent": '#!/bin/sh\necho test:x:1:1:test:/home/test:/custom/fish\n',
                "rex": '#!/bin/sh\nprintf "%s\\n" "$*" >> "$COMMAND_LOG"\n',
                "sudo": '#!/bin/sh\nexit 99\n',
            }
            for name, content in commands.items():
                path = folder / name
                path.write_text(content)
                path.chmod(0o755)
            script = "\n".join(line if not line.startswith("export PATH=") else
                "export PATH=" + shlex.quote(str(folder) + ":/usr/bin:/bin") for line in script.splitlines())
            subprocess.run(["bash"], input=script, text=True,
                           env=dict(os.environ, COMMAND_LOG=str(log)), check=True)
            self.assertEqual(log.read_text().splitlines(), ["server install"])

    def test_remote_mise_reuses_pins_and_limits_globals(self):
        for machine in ("work", "personal"):
            config = tomllib.loads(render("dot_config/mise/config.toml.tmpl", "remote", machine))
            self.assertEqual(set(config["tools"]), {"node", "go", "go:golang.org/x/tools/gopls",
                "golangci-lint", "java", "npm:pnpm", "npm:pi-mcp-adapter"})
            self.assertEqual(len(config["tools"]["java"]), 1)
            self.assertTrue(config["tools"]["java"][0].startswith("temurin-25"))
            full = tomllib.loads(render("dot_config/mise/config.toml.tmpl", None, machine))
            for tool in ("node", "go", "golangci-lint", "go:golang.org/x/tools/gopls"):
                self.assertEqual(config["tools"][tool], full["tools"][tool])

    def test_existing_mac_defaults_match_explicit_full(self):
        for machine in ("work", "personal"):
            for path in (".chezmoiscripts/run_onchange_before_darwin-install-packages.sh.tmpl",
                         "dot_config/mise/config.toml.tmpl",
                         "dot_pi/private_agent/private_settings.json.tmpl",
                         "dot_config/git/config.tmpl", ".chezmoiexternal.yaml.tmpl",
                         "dot_config/npm/npmrc.tmpl", "dot_pi/private_agent/private_models.json.tmpl",
                         "dot_config/fish/conf.d/aliases.fish.tmpl", "dot_config/gh/private_config.yml.tmpl"):
                self.assertEqual(render(path, "full", machine, "darwin"),
                                 render(path, None, machine, "darwin"), path)

    def test_remote_pi_omits_local_only_features(self):
        for machine in ("work", "personal"):
            settings = json.loads(render("dot_pi/private_agent/private_settings.json.tmpl", "remote", machine))
            self.assertFalse(any("ollama/" in model for model in settings["enabledModels"]))
            self.assertNotIn("npm:@juicesharp/rpiv-voice", settings["packages"])
            self.assertIn("/home/test/Developer/skills", settings["skills"])
            models = json.loads(render("dot_pi/private_agent/private_models.json.tmpl", "remote", machine))
            self.assertNotIn("ollama", models["providers"])
            self.assertIn("npm:pi-cursor-sdk", settings["packages"]) if machine == "work" else None

    def test_bootstrap_scripts_and_shell_syntax(self):
        for path in ROOT.joinpath(".chezmoiscripts").glob("*.tmpl"):
            for profile in ("full", "remote"):
                rendered = render(str(path.relative_to(ROOT)), profile)
                if rendered.strip():
                    subprocess.run(["bash", "-n"], input=rendered, text=True, check=True)
        for path in ROOT.joinpath("dot_config/fish").rglob("*.fish"):
            subprocess.run(["fish", "--no-config", "--no-execute", str(path)], check=True)
        for path in ROOT.joinpath("dot_config/fish").rglob("*.fish.tmpl"):
            for profile in ("full", "remote"):
                rendered = render(str(path.relative_to(ROOT)), profile)
                subprocess.run(["fish", "--no-config", "--no-execute"], input=rendered, text=True, check=True)
        for name in ("10-linux-remote-tools", "20-linux-remote-services"):
            path = ".chezmoiscripts/run_onchange_after_" + name + ".sh.tmpl"
            self.assertEqual(render(path, "full").strip(), "")
            self.assertIn("set -euo pipefail", render(path, "remote"))

    def test_remote_managed_targets_exclude_personal_hooks(self):
        with tempfile.TemporaryDirectory() as home:
            data = {"profile": "remote", "machine_type": "work",
                    "chezmoi": {"os": "linux", "arch": "amd64", "homeDir": home}}
            result = subprocess.run(["chezmoi", "--source", str(ROOT),
                "--destination", home, "--override-data", json.dumps(data),
                "managed", "--include=files"], text=True, capture_output=True, check=True)
            targets = result.stdout.splitlines()
            for omitted in (".claude/", ".config/fish/functions/agent_ssh_agent.fish", ".config/zsh/", ".local/bin/agent-secret", ".config/gh/hosts.yml", ".config/rex/gui-settings.plist", ".config/op/", ".config/zellij/", ".config/wezterm/",
                            ".config/fish/conf.d/pi.fish", ".codex/"):
                self.assertFalse(any(omitted in target for target in targets), omitted)
            self.assertTrue(any("nvim/lua/plugins/java.lua" in target for target in targets))

    def test_codex_install_config_and_service_share_the_personal_remote_scope(self):
        unit = ".config/systemd/user/codex-remote.service"
        roles = {f".codex/agents/{role}.toml" for role in
                 ("default", "explorer", "oracle", "researcher", "reviewer", "worker")}
        cases = (("remote", "linux", "personal", None, True),
                 ("remote", "linux", "work", None, False),
                 ("remote", "linux", "dev-server", None, False),
                 ("remote", "linux", "dev-server", "personal", True),
                 ("remote", "linux", "dev-server", "work", False),
                 ("remote", "linux", "personal", "work", False),
                 ("full", "linux", "personal", None, False),
                 ("full", "darwin", "personal", None, False),
                 ("remote", "darwin", "personal", None, False))
        hook = ".chezmoiscripts/run_after_30-linux-personal-codex.sh.tmpl"
        hook_content = (ROOT / hook).read_text() if (ROOT / hook).is_file() else ""
        with tempfile.TemporaryDirectory() as home:
            folder = Path(home)
            log = folder / "systemctl.log"
            systemctl = folder / "systemctl"
            systemctl.write_text('#!/bin/sh\nprintf "%s\\n" "$*" >> "$COMMAND_LOG"\n')
            systemctl.chmod(0o755)
            for profile, system, machine, context, expected in cases:
                with self.subTest(profile=profile, system=system, machine=machine, context=context):
                    data = {"profile": profile, "machine_type": machine,
                            "chezmoi": {"os": system, "arch": "amd64", "homeDir": home}}
                    if context is not None:
                        data["context"] = context
                    result = subprocess.run(["chezmoi", "--source", str(ROOT),
                        "--destination", home, "--override-data", json.dumps(data),
                        "managed", "--include=dirs,files,symlinks"], text=True,
                        capture_output=True, check=True)
                    targets = set(result.stdout.splitlines())
                    self.assertEqual(unit in targets, expected)
                    self.assertEqual(".config/systemd/user" in targets, expected)
                    codex_targets = {t for t in targets if t.startswith(".codex/")}
                    expected_targets = {".codex/AGENTS.md"} if expected or profile == "full" else set()
                    if expected:
                        expected_targets |= roles | {".codex/config.toml", ".codex/agents"}
                    self.assertEqual(codex_targets, expected_targets)

                    bundle = render(".chezmoiscripts/run_onchange_before_linux-install-packages.sh.tmpl",
                                    profile, machine, system, context=context)
                    self.assertEqual('cask "codex"' in bundle.splitlines(), expected)
                    self.assertNotIn('cask "codex-app"', bundle)
                    if machine == "dev-server":
                        self.assertNotIn('brew "docker-engine"', bundle)

                    script = render(hook, profile, machine, system, content=hook_content, context=context)
                    log.write_text("")
                    subprocess.run(["/bin/bash"], input=script, text=True, check=True,
                        env=dict(os.environ, PATH=home + ":/usr/bin:/bin", COMMAND_LOG=str(log)))
                    self.assertEqual(log.read_text().splitlines(),
                        ["--user enable --now codex-remote.service"] if expected else [])

    def test_codex_config_retains_automatic_approval_and_agent_limits(self):
        path = ROOT / "dot_codex/private_config.toml"
        self.assertTrue(path.is_file(), "The personal remote Codex config is missing")
        config = tomllib.loads(path.read_text())
        self.assertEqual(config["sandbox_mode"], "workspace-write")
        self.assertEqual(config["approval_policy"], "on-request")
        self.assertIn(config["approvals_reviewer"], ("auto_review", "guardian_subagent"))
        self.assertEqual(config["agents"]["max_concurrent_threads_per_session"], 4)
        self.assertEqual(config["agents"]["max_depth"], 1)

    def test_fish_shell_registration_is_a_complete_line(self):
        script = render(".chezmoiscripts/run_onchange_after_20-linux-remote-services.sh.tmpl", "remote")
        line = next(line for line in script.splitlines() if "| sudo tee -a /etc/shells" in line)
        fmt = shlex.split(line)[1]
        entry = subprocess.check_output(["sh", "-c", 'printf "$1" "$2"',
                                         "sh", fmt, "/example/bin/fish"], text=True)
        self.assertEqual(entry, "/example/bin/fish" + chr(10))

    def test_full_profile_does_not_install_empty_remote_hook(self):
        self.assertIn(".config/fish/conf.d/000-remote.fish",
                      render(".chezmoiignore", "full").splitlines())

    def test_profile_initialization_validation(self):
        command = ["chezmoi", "--source", str(ROOT), "execute-template", "--init",
                   "--promptString", "email=test@example.com,Full name=Test,Dev Folder=/home/test/Developer,Machine Type (work/personal)=work",
                   "--file", str(ROOT / ".chezmoi.yaml.tmpl")]
        for profile, system, valid in (("remote", "linux", True), ("full", "darwin", True),
                                       ("typo", "linux", False), ("remote", "darwin", False)):
            data = {"profile": profile, "signing_key": "", "chezmoi": {"os": system}}
            if profile == "remote" and system == "linux":
                data["context"] = "personal"
            result = subprocess.run(command + ["--override-data", json.dumps(data)],
                                    text=True, capture_output=True)
            self.assertEqual(result.returncode == 0, valid, result.stderr)
            if valid:
                self.assertIn('    profile: "' + profile + '"', result.stdout.splitlines())
                if "context" in data:
                    self.assertIn('    context: "personal"', result.stdout.splitlines())

    def test_fresh_fish_path_before_brew_hook(self):
        with tempfile.TemporaryDirectory() as temporary:
            prefix = Path(temporary)
            (prefix / "bin").mkdir()
            brew = prefix / "bin/brew"
            brew.write_text("#!/bin/sh\nprintf '%s' " + shlex.quote(temporary) + "\n")
            brew.chmod(0o755)
            first = render("dot_config/fish/conf.d/000-remote.fish.tmpl", "remote").splitlines()[0]
            first = first.replace("/home/linuxbrew/.linuxbrew", temporary)
            env = dict(os.environ, XDG_CONFIG_HOME=str(prefix / "fish-config"))
            result = subprocess.run(["fish", "--no-config", "-c",
                "set -gx PATH /usr/bin /bin; " + first + "; source $argv[1]; command -s brew",
                str(ROOT / "dot_config/fish/conf.d/homebrew.fish")],
                env=env, text=True, capture_output=True, check=True)
            self.assertEqual(result.stdout.strip(), str(brew))
            self.assertEqual(result.stderr, "")

    def test_existing_docker_unit_is_started_without_regeneration(self):
        script = render(".chezmoiscripts/run_onchange_after_20-linux-remote-services.sh.tmpl", "remote")
        with tempfile.TemporaryDirectory() as temporary:
            folder = Path(temporary)
            bin_dir = folder / "bin"
            bin_dir.mkdir()
            log = folder / "commands"
            dropin = folder / "10-path.conf"
            dropin.write_text('[Service]\nEnvironment="PATH=/home/linuxbrew/.linuxbrew/bin:/home/linuxbrew/.linuxbrew/sbin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"\n')
            commands = {
                "systemctl": '#!/bin/sh\necho "$*" >> "$COMMAND_LOG"\ncase "$*" in\n"is-active "*|"is-enabled "*) exit 1;;\n"cat homebrew.docker-engine.service") echo manual-unit; exit 0;;\nesac\nexit 0\n',
                "getent": '#!/bin/sh\ncase "$1" in group) echo docker:x:1:test;; passwd) echo test:x:1:1:test:/home/test:/custom/fish;; esac\n',
                "id": '#!/bin/sh\ncase "$1" in -un) echo test;; -nG) echo "test docker";; esac\n',
                "sudo": '#!/bin/sh\nexec "$@"\n',
            }
            for name, content in commands.items():
                path = bin_dir / name
                path.write_text(content)
                path.chmod(0o755)
            script = script.replace("/var/run/docker.sock", str(folder / "docker.sock"))
            script = script.replace("/etc/systemd/system/homebrew.docker-engine.service.d/10-path.conf", str(dropin))
            script = "\n".join(line if not line.startswith("export PATH=") else
                "export PATH=" + shlex.quote(str(bin_dir) + ":/usr/bin:/bin") for line in script.splitlines())
            subprocess.run(["bash"], input=script, text=True,
                           env=dict(os.environ, COMMAND_LOG=str(log)), check=True)
            calls = log.read_text()
            self.assertIn("enable --now homebrew.docker-engine.service", calls)
            self.assertNotIn("brew services", calls)
            self.assertIn("manual-unit", subprocess.check_output([str(bin_dir / "systemctl"),
                          "cat", "homebrew.docker-engine.service"], env=dict(os.environ, COMMAND_LOG=str(log)), text=True))

    def test_remote_authentication_and_externals(self):
        config = render("dot_config/git/config.tmpl", "remote")
        self.assertNotIn('insteadOf = https://github.com/', config)
        self.assertIn("gh auth git-credential", config)
        self.assertNotIn("_authToken", render("dot_config/npm/npmrc.tmpl", "remote"))
        externals = render(".chezmoiexternal.yaml.tmpl", "remote")
        self.assertEqual([line for line in externals.splitlines() if line.startswith('"')],
                         ['".agents/skills/plannotator-tui/SKILL.md":'])
        ignored = render(".chezmoiignore", "remote")
        for path in (".config/op", ".config/zellij", ".config/tmux", ".config/wezterm"):
            self.assertIn(path, ignored)

if __name__ == "__main__":
    unittest.main()
