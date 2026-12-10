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
Pi, Plannotator, Fisher plugins and Rex. They start the standard Docker daemon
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

## Skills and Inbox

After Git authentication, clone the existing skills repository to
`<development-folder>/skills`, without overwriting an existing checkout:

```sh
git clone https://github.com/felixjung/skills.git /YOUR/DEVELOPMENT/FOLDER/skills
```

Pi references that folder. Rex/Plannotator keep their documented integration
installers. Do not copy the Mac's authentication files or Inbox registry.

On Linux, consult `plannotator inbox --help`, then enable its Inbox with
`plannotator inbox --open`. In a headless SSH session it reports the URL and
forwarding instructions. Keep it on loopback. On the Mac, forward the reported
port and open that URL in your browser:

```sh
ssh -N -L PORT:127.0.0.1:PORT HOST
```

Follow the installed guide to expose Inbox to Pi; the managed Fish config enables
its tool. Reload Pi after integration changes. Preserve existing MCP connections;
do not replace them or restart shared Inboxes. Coding reviews are saved without
automatically opening a browser.

Add `ssh://USER@HOST` to the Mac Rex client. Verify `ssh HOST rex version` and
`rex -S ssh://USER@HOST ls`. Test tool launches in real panes after reconnecting.

## Updates and checks

Use `chezmoi diff` and `chezmoi apply --error-on-conflict` for configuration.
Use `brew upgrade`, intentional shared mise pin updates, `pi update` and the
documented Plannotator/Rex installers for binary updates. Restart their owning
services deliberately after updates.

From the checkout run `python3 tests/test_remote_profile.py` and
`make -C dot_config/rex check`. On a disposable systemd VM verify first/repeat
apply, Docker hello-world, Compose/Buildx, persistent gh/Pi login, complete
LazyVim parser/LSP installation, older project Node pins, gopls MCP, Inbox
forwarding and client clipboard delivery. Static renders do not prove live
services or clipboard transport.
