# Architecture

`cvps` is a Go CLI (module `github.com/achronon/cvps`) for managing remote ClaudeVPS sandboxes (`cmd/cvps/main.go`, `go.mod`).
This public repository (`Achronon/cvps`) holds a copy of the CLI source and CI checks only.
The canonical source lives under `cli/` in the private `Achronon/claudevps` repository, which also publishes release binaries (`docs/distribution.md`, `README.md`).

## Parts

| Path | What it does |
| --- | --- |
| `cmd/cvps` | Program entry point; calls `cmd.Execute()` (`cmd/cvps/main.go`). |
| `internal/cmd` | Cobra command tree for auth (`login`, `logout`, `whoami`), lifecycle (`up`, `down`, `start`, `stop`, `restart`, `deploy`, `status`, `logs`), access (`connect`, `exec`), transfers (`file put`, `migrate`, `sync`), `secret`, `token`, `allow`, `config`, and `version`. |
| `internal/api` | HTTP JSON client (`internal/api/client.go`), error decoding (`internal/api/errors.go`), and typed wrappers for auth, sandboxes, allow rules, runtime profiles, secrets, API keys, files, and terminal setup. |
| `internal/config` | Loads and saves user config, applies environment overrides, and resolves credentials (`internal/config/config.go`). |
| `internal/terminal` | Engine.IO v4 / Socket.IO over WebSocket terminal client (`internal/terminal/socketio.go`), raw TTY and resize helpers (`internal/terminal/tty.go`), and an unused plain WebSocket client (`internal/terminal/websocket.go`). |
| `internal/mutagen` | Wraps the `mutagen` CLI to create, monitor, inspect, list, and stop `cvps-<sandbox-id>` sync sessions (`internal/mutagen/mutagen.go`). |
| `internal/migration` | Local directory scanner with glob excludes (`internal/migration/scanner.go`) and `rsync`-over-SSH uploader (`internal/migration/migrator.go`). |
| `internal/version` | Build version, commit, and date strings injected via `-ldflags` (`internal/version/version.go`). |
| `scripts` | Single-platform static build script (`scripts/build-platform.sh`), release installer (`scripts/install.sh`), and a legacy manual check script (`scripts/verify-up-command.sh`). |

## Data

The CLI uses no local database. It reads and writes these local paths and remote stores:

- `$HOME/.cvps` (directory, mode `0700`): created on save to store user configuration (`internal/config/config.go`).
- `$HOME/.cvps/config.yaml` (file, mode `0600`): stores `api_key`, `access_token`, `token_command`, `api_base_url`, default sandbox sizing, and sync ignore patterns (`internal/config/config.go`). `internal/cmd/root.go` registers a `--config` flag for Viper, but `config.Load` and `config.Save` always read and write `$HOME/.cvps/config.yaml`.
- `./.cvps.yaml` (file, mode `0644`): per-directory context holding `sandbox_id`, `name`, and `created_at`. Written by `cvps up`, read by context-aware commands, and deleted by `cvps down` for the matching sandbox or `--all` (`internal/cmd/up.go`, `internal/cmd/down.go`).
- User-supplied local files and directories (read-only): `cvps secret create --value-file` reads a local file (`internal/cmd/secret.go`). `cvps file put` reads a regular text file up to 5 MiB (`internal/cmd/file.go`). `cvps migrate` scans and uploads a local directory (`internal/cmd/migrate.go`). `cvps sync` syncs a local directory (`internal/cmd/sync.go`).
- Environment variables (read-only, never written to disk): `CVPS_API_TOKEN`, `CVPS_TOKEN`, `CVPS_API_KEY`, `CVPS_TOKEN_COMMAND`, `CVPS_API_URL` (`internal/config/config.go`), and `CVPS_DESTRUCTIVE_GRANT` (`internal/cmd/down.go`). Credential precedence is env token, then `CVPS_TOKEN_COMMAND` or stored `token_command`, then stored `access_token`, then stored `api_key`.
- Remote stores: the ClaudeVPS API stores sandboxes, runtime profiles, secrets, API keys, allow rules, and files uploaded through `PUT /sandboxes/{id}/files/{path}` (`internal/api/`). `cvps migrate` and `cvps sync` write to `/workspace` inside the target sandbox over SSH (`internal/cmd/migrate.go`, `internal/cmd/sync.go`).
- Installer paths (`scripts/install.sh`): downloads the binary and `checksums.txt` into `mktemp` files (removed on exit), sets executable mode with `chmod +x`, and installs to `$CVPS_INSTALL_DIR/cvps`, `/usr/local/bin/cvps` if writable, or `$HOME/.local/bin/cvps`.

## Dependencies

**External programs run by the CLI and installer:**

- `ssh`: invoked directly via `syscall.Exec` by `cvps connect` (`internal/cmd/connect.go`) and used as the `rsync` transport by `cvps migrate` (`internal/migration/migrator.go`).
- `mutagen`: invoked by `cvps sync`, `cvps sync status`, and `cvps sync stop` (`internal/mutagen/mutagen.go`).
- `rsync`: invoked by `cvps migrate` (`internal/migration/migrator.go`).
- `/bin/sh` (or `cmd /C` on Windows): runs `token_command` or `CVPS_TOKEN_COMMAND` so the resolved token stays in memory (`internal/config/config.go`).
- System browser launcher (via `github.com/pkg/browser`): opens the OAuth verification URL during `cvps login` (`internal/cmd/login.go`).
- Installer tools (`scripts/install.sh`): `curl` or `wget`, `sha256sum` or `shasum`, `awk`, and `mktemp`.

**Network services called:**

- ClaudeVPS HTTPS API (default base URL defined in `internal/config/config.go`, overridden by `api_base_url` or `CVPS_API_URL`): authenticated with `Authorization: Bearer` or `X-API-Key` (`internal/api/client.go`). Calls `/auth/*`, `/users/me`, `/sandboxes/*`, `/runtime-profiles/slug/*`, `/secrets/*`, and `/api-keys/*` (`internal/api/`).
- Socket.IO v4 over WebSocket (`/socket.io/?EIO=4&transport=websocket` at the URL returned by `POST /sandboxes/{id}/terminal`): used by `cvps connect` in websocket mode and by `cvps exec` (`internal/terminal/socketio.go`, `internal/cmd/connect.go`, `internal/cmd/exec.go`).
- Direct SSH to the sandbox address and port returned by the API: used by `cvps connect`, `cvps sync`, and `cvps migrate`.
- GitHub Releases for `Achronon/cvps` (overridable via `CVPS_REPO`): fetched by `scripts/install.sh` for binaries and `checksums.txt`.

**Direct Go dependencies (versions in `go.mod`):**

- `github.com/spf13/cobra`: CLI command tree and flags (`internal/cmd/`).
- `github.com/spf13/viper`: YAML config file reading (`internal/config/config.go`, `internal/cmd/root.go`).
- `gopkg.in/yaml.v3`: YAML encoding and decoding for `config.yaml` and `.cvps.yaml` (`internal/config/config.go`, `internal/cmd/up.go`, `internal/cmd/config.go`).
- `github.com/gorilla/websocket`: WebSocket terminal transport (`internal/terminal/socketio.go`, `internal/terminal/websocket.go`).
- `golang.org/x/term`: TTY checks, raw mode, terminal size, and hidden prompts (`internal/terminal/tty.go`, `internal/cmd/login.go`, `internal/cmd/secret.go`).
- `github.com/pkg/browser`: opens OAuth URLs in the user's browser (`internal/cmd/login.go`).
- `github.com/briandowns/spinner`: wait spinners during `up` and `down` (`internal/cmd/up.go`, `internal/cmd/down.go`).
- `github.com/fatih/color` (pinned with a `replace` in `go.mod`): colored status and warning output (`internal/cmd/status.go`, `internal/cmd/down.go`).
- `github.com/gobwas/glob`: glob matching for migration exclusions (`internal/migration/scanner.go`).
- `github.com/schollz/progressbar/v3`: progress bar setup in `cvps migrate` (`internal/cmd/migrate.go`).

## How it ships

- **Canonical publisher:** `Achronon/claudevps` owns the canonical `cli/` source and publishes versioned binaries and `checksums.txt` to `Achronon/cvps` GitHub Releases (`docs/distribution.md`, `Makefile`). Nothing is released from this repo; `make release` prints this and exits with code 2.
- **Local builds:** `make build` builds `bin/cvps` with `Version` and `Commit` via `-ldflags`. `make build-all` invokes `scripts/build-platform.sh` (`CGO_ENABLED=0`) to build static binaries in `dist/` for `darwin-amd64`, `darwin-arm64`, `linux-amd64`, and `linux-arm64` with `Version`, `Commit`, and UTC `Date`. `make check` runs `go test -v ./...` and `make build-all`. `make install` copies `bin/cvps` to `/usr/local/bin/` (`Makefile`, `scripts/build-platform.sh`).
- **CI artifacts only:** `.github/workflows/ci.yml` runs on pushes and pull requests to `main` with `contents: read` permissions. It runs `make check`, rebuilds the four darwin and linux binaries, and uploads them as GitHub Actions artifacts. It does not run on version tags or publish releases (`docs/distribution.md`).
- **End-user install:** macOS and Linux users install via `scripts/install.sh` (verifies SHA256 against `checksums.txt`) or Homebrew via `brew tap Achronon/tap && brew install cvps` (`README.md`, `docs/distribution.md`). `Achronon/homebrew-tap` updates its formula on its own schedule by polling `Achronon/cvps` releases; `docs/homebrew-formula.rb` in this repo is only a template with placeholder hashes. Users can also download release binaries directly (including `cvps-windows-amd64.exe`, per `docs/distribution.md`) or build from source with `go install github.com/achronon/cvps/cmd/cvps@latest` (`README.md`).
- **Rollback:** nothing is deployed from this repo. Users downgrade by passing `CVPS_VERSION=vX.Y.Z` to `scripts/install.sh` (`Makefile`, `README.md`).
