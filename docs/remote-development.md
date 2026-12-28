# Remote development

Targets: Ubuntu/Debian with systemd, sudo and an amd64 or arm64 CPU.
Applications use Linuxbrew; project tools use mise; LazyVim stays intact.
The whole host is an agent development sandbox. Use only credentials you are
willing to share with agents.

## First install

Log in as the non-root development account. Install the initial prerequisites:

```sh
sudo apt-get update
sudo apt-get install -y build-essential procps curl file git ca-certificates openssh-client unzip xz-utils locales iptables iproute2
mkdir -p "$HOME/.local/bin"
sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "$HOME/.local/bin" init felixjung
"$HOME/.local/bin/chezmoi" apply --error-on-conflict
```

Choose `remote` at the installation-profile prompt and `work` or `personal`
independently. Supply an absolute development-folder path. Leave the SSH signing
key blank unless you provisioned a dedicated agent signing key. An already
initialized checkout can set `data.profile: remote` in its local chezmoi config;
missing profiles keep the full installation.

Scripts install the prerequisites, Linuxbrew subset, selected mise tools,
Pi, plannotator-tui, Fisher plugins and Rex. They start the standard Docker daemon
and a personal Rex server. Fresh Bash accounts switch to Fish; nonstandard
login shells are preserved. Existing binaries are not forcibly upgraded.
Conflicting Docker services or manual service edits stop setup without replacing
them. On Proxmox guests with `data.machine_type: dev-server`, the guest
Ansible playbook provides Docker, Compose and Buildx. Chezmoi checks that the
system Docker service is running, skips the Homebrew Docker packages and daemon,
and continues setting up Fish and Rex. Reconnect after Docker group membership changes.

Node and Go are project defaults. JDK 25 supports the existing Java language
server. For other project toolchains use the repository's mise configuration or
`.tool-versions` and `mise install`. Project pins do not change Pi's Node.

## Agent credentials

No personal vault references, biometric aliases, personal SSH-agent forwarding
or vault service-account token are configured remotely. Authenticate gh and Pi
once with dedicated agent credentials. For gh, use `gh auth login --git-protocol
https` and complete the device login in your Mac browser using credentials
agents may share. Without a keyring, gh can store its token in plaintext.
`gh auth status` reports its storage; keep the file private and unmanaged.

Alternatively provision a dedicated classic token from your Mac over stdin:

```sh
agent-secret 'op://Agents/GitHub Agent PAT/token' |
  ssh HOST 'gh auth login --hostname github.com --git-protocol https --with-token'
```

Fine-grained PATs should follow gh's documented `GH_TOKEN` workflow instead.
Never globally export real secrets from shell startup. Keep repository/API
and package-registry credentials separate. Private npm credentials belong in
unmanaged `~/.npmrc`; the managed global config supplies registry mappings.
Use a tool's login or a command-specific environment for other credentials.
No secrets are copied automatically.

Start Pi in a project and use `/login` and `/mcp login` as needed.
Work/personal model defaults remain shared; Ollama and voice are omitted.

## Codex Remote on personal hosts

On Linux with `data.profile: remote` and a personal context, chezmoi installs
the `codex` cask via Linuxbrew, manages the Codex settings and subagent roles,
and enables and starts `codex-remote.service` as the development user. The
existing macOS installation is unchanged.

Set `context: personal` under `data` in your local chezmoi config
(`chezmoi edit-config`) to opt in on a Proxmox guest. Keep
`machine_type: dev-server` so Proxmox continues to own Docker. If no context
is set, the existing `machine_type: personal` selects personal behavior.
Work and unclassified remote hosts do not get Codex provisioning.

Run `chezmoi diff` and check for local Codex changes before
`chezmoi apply --error-on-conflict`. Do not add `~/.codex` wholesale. ChatGPT
credentials, iPhone pairing, session state, and locally approved command rules
remain on the host. For a new host, complete `codex login --device-auth` and
`codex remote-control pair` yourself. If the pair command reports that the
service isn't available or enrolled after signing in, run
`systemctl --user restart codex-remote.service` and retry pairing.

For boot startup without an SSH or Rex login, check lingering with
`loginctl show-user "$USER" -p Linger`. If needed, enable it once with
`sudo loginctl enable-linger "$USER"`. The unit starts and stops Codex's own
daemon; `active (exited)` means the start command succeeded, not that the app
can reach the host. Use `journalctl --user -u codex-remote.service` for service
output. If Codex has active work, let it finish and run
`systemctl --user stop codex-remote.service` before rebooting; the system's
user manager can cut a slow stop short at shutdown.

After a planned reboot, open an existing project from Codex on your phone and
run `hostname` before logging in to the server. To opt out on a provisioned
host, change its context and run `systemctl --user disable --now codex-remote.service`.
Chezmoi won't install or start Codex on an ineligible host, but switching
contexts doesn't uninstall existing software or remove local settings.

## Skills and terminal reviews

After Git authentication, clone the existing skills repository to
`<development-folder>/skills`, without overwriting an existing checkout:

```sh
git clone https://github.com/felixjung/skills.git /YOUR/DEVELOPMENT/FOLDER/skills
```

Pi references that folder. Chezmoi also installs the upstream
`plannotator-tui` skill and configures Rex Annotate on the remote host.
Keep authentication files on their owning hosts.

From the originating agent pane in Rex, open a gated document or diff review:

```sh
plannotator-tui rex open docs/plans/example.md --gate
plannotator-tui rex review --gate
```

The review opens in a split in the same tab. Use Ctrl+A, then Z, to zoom
or restore the pane. Send returns feedback to the originating agent and
Approve signs off on the version under review.

In plain SSH, run `plannotator-tui docs/plans/example.md --gate` directly
in the interactive terminal and relay the result in the originating agent
session. For `pisbx`, open the shared worktree's document or diff on the
host, using Rex to send the decision back to the Pi pane.

Add `ssh://USER@HOST` to the Mac Rex client. Verify `ssh HOST rex version` and
`rex -S ssh://USER@HOST ls`. Test tool launches in real panes after reconnecting.

## Updates and checks

Use `chezmoi diff` and `chezmoi apply --error-on-conflict` for configuration.
Use `brew upgrade`, intentional shared mise pin updates, `pi update` and the
documented Rex installer for binary updates. After an intentional
`plannotator-tui` binary update, rerun `plannotator-tui rex install` and
`rex config reload` to refresh the Rex module.

From the checkout run `python3 tests/test_remote_profile.py` and
`make -C dot_config/rex check`. On a disposable systemd VM verify first/repeat
apply, Docker hello-world, Compose/Buildx, persistent gh/Pi login, complete
LazyVim parser/LSP installation, older project Node pins, gopls MCP, and
terminal review feedback and approval delivery to the intended Rex pane.
