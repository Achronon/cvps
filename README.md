# CVPS CLI

## What it is

Command-line interface for managing ClaudeVPS sandboxes.

This public repo holds a copy of the CLI source, its CI builds and the release downloads. The source of record and the release job are in the private `Achronon/claudevps` repo; see [`docs/distribution.md`](docs/distribution.md).

### Commands

| Command | Description |
|---------|-------------|
| `cvps login` | Authenticate with ClaudeVPS |
| `cvps logout` | Log out |
| `cvps whoami` | Show the current user |
| `cvps up` | Provision new sandbox |
| `cvps down` | Terminate sandbox |
| `cvps start`, `stop`, `restart` | Start, stop or restart a sandbox |
| `cvps deploy` | Deploy an image to a service sandbox |
| `cvps status` | Show sandbox status |
| `cvps logs` | Show recent sandbox logs |
| `cvps connect` | Open terminal to sandbox |
| `cvps exec` | Run a command in a sandbox non-interactively (exit code propagated) |
| `cvps sync` | Start file synchronization |
| `cvps file put` | Upload one text file |
| `cvps migrate` | Upload local workspace |
| `cvps config` | Manage configuration |
| `cvps token` | Mint/manage API tokens for agents (scopes enforced by the backend) |
| `cvps secret` | Create/list/delete secrets and attach/detach them to running sandboxes |
| `cvps allow` | Manage same-tenant sandbox-to-sandbox reachability rules |

## Run it

### Installation

#### macOS (Homebrew)

```bash
# Requires public tap repo: Achronon/homebrew-tap
brew tap Achronon/tap
brew install cvps
```

#### Quick Install Script (macOS/Linux)

```bash
curl -fsSL https://raw.githubusercontent.com/Achronon/cvps/main/scripts/install.sh | sh
```

The installer verifies SHA256 checksums from the GitHub release before install.

#### Linux

```bash
# AMD64
curl -L https://github.com/Achronon/cvps/releases/latest/download/cvps-linux-amd64 -o /usr/local/bin/cvps
chmod +x /usr/local/bin/cvps

# ARM64
curl -L https://github.com/Achronon/cvps/releases/latest/download/cvps-linux-arm64 -o /usr/local/bin/cvps
chmod +x /usr/local/bin/cvps
```

#### Alpine / Minimal Linux

```bash
apk add --no-cache curl ca-certificates
update-ca-certificates
curl -fsSL https://raw.githubusercontent.com/Achronon/cvps/main/scripts/install.sh | sh
```

#### Windows

Download from [GitHub Releases](https://github.com/Achronon/cvps/releases)
or use winget:

```powershell
# Coming soon
# winget install achronon.cvps
```

#### Distribution Setup (Maintainers)

See `docs/distribution.md` for public Homebrew tap and release automation setup.

#### From Source

```bash
git clone https://github.com/Achronon/cvps.git
cd cvps
make build   # writes bin/cvps
```

`go install ...@latest` does not work, because `go.mod` has a `replace` line.

### Quick Start

```bash
# Login
cvps login

# Create sandbox
cvps up --name my-project

# Check status
cvps status

# Connect
cvps connect

# Sync files
cvps sync

# Terminate
cvps down
```

If `cvps status` says no sandbox context, either create one with `cvps up`, list all with
`cvps status --all`, or pass an explicit sandbox ID like `cvps status sbx-abc123`.

`cvps connect <arg>` treats `<arg>` as a sandbox ID. To connect by name, use the
exact name:

```bash
cvps connect --name <sandbox-name>
```

`cvps connect` uses SSH when the sandbox offers it and `ssh` is installed, and a
WebSocket terminal otherwise. `--method ssh` or `--method websocket` picks one.

### Configuration

Config file: `~/.cvps/config.yaml`

```yaml
api_key: cvps_xxx
api_base_url: https://api.claudevps.com
# Optional: resolve the token on demand instead of storing it on disk
# token_command: op read op://vault/cvps/token

defaults:
  cpu_cores: 1
  memory_gb: 2
  storage_gb: 5
```

### Headless / agent auth

No browser, no TTY, token never on argv:

```bash
# Option 1: environment variable (fresh shell, no config file needed)
export CVPS_API_TOKEN=cvps_xxx
cvps status

# Option 2: persist a token read from stdin (mirrors gh auth login --with-token)
cvps login --with-token < token.txt

# Option 3: resolve the token on demand (never touches disk)
cvps config set token_command "op read op://vault/cvps/token"
```

Credential precedence: env (`CVPS_API_TOKEN` > `CVPS_TOKEN` > `CVPS_API_KEY`)
> `token_command` > stored config (`access_token` then `api_key`).

Pass `--no-interactive` and commands that would ask a question (`login`,
`connect` without a login, `down`, `migrate`, `secret create`, `secret rm`) fail
with an error instead of waiting for an answer.

Attach an existing secret to a running sandbox and roll the workload so
environment variables are re-read:

```bash
cvps secret attach TELEGRAM_BOT_TOKEN --sandbox cortex-brain
cvps secret detach TELEGRAM_BOT_TOKEN --sandbox cortex-brain
```

Allow one sandbox to reach another same-tenant sandbox on a TCP port:

```bash
cvps allow cortex-brain --to cortex-worker:8788
cvps allow list cortex-brain
cvps allow revoke cortex-brain --to cortex-worker:8788
```

### Environment Variables

| Variable | Description |
|----------|-------------|
| `CVPS_API_TOKEN` | API token (highest-precedence credential) |
| `CVPS_TOKEN` | API token (alias; injected by the provisioner for in-sandbox use) |
| `CVPS_API_KEY` | API key (legacy alias) |
| `CVPS_TOKEN_COMMAND` | Shell command whose stdout is the token (overrides `token_command`) |
| `CVPS_API_URL` | API URL (overrides config; `login`, `logout` and `config set` save it to the config file) |

## Check it

```bash
make setup   # download the Go modules
make check   # the tests and the four platform builds, the same as CI
make test    # only the tests
make lint    # golangci-lint, not part of CI
```

`make build` builds `bin/cvps` for this machine. `make clean` removes `bin/` and `dist/`.

## Ship it

Nothing is released from this repo. `Achronon/claudevps` publishes the binaries and checksums to the GitHub releases here, and `Achronon/homebrew-tap` picks them up on its own schedule. `make release` only prints this. See [`docs/distribution.md`](docs/distribution.md).

To go back to an older version, install that release:

```bash
curl -fsSL https://raw.githubusercontent.com/Achronon/cvps/main/scripts/install.sh | CVPS_VERSION=vX.Y.Z sh
```

## Where things are

| Path | What it is |
|---|---|
| `cmd/cvps/` | Program entry point |
| `internal/` | All packages; [`docs/architecture.md`](docs/architecture.md) lists each one |
| `scripts/install.sh` | The installer that the command above downloads |
| `scripts/build-platform.sh` | Builds one platform, used by `make check` and CI |
| `scripts/verify-up-command.sh` | Old one-off check of `cvps up` |
| `docs/architecture.md` | Parts, data, dependencies and how it ships |
| `docs/authentication.md` | Login methods in detail |
| `docs/distribution.md` | Release and Homebrew setup |
| `docs/up-command-implementation.md` | Record of how `cvps up` was first built |
| `AGENTS.md` | Rules and facts for agents |

### License

Proprietary - ClaudeVPS SaaS
