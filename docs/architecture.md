# Architecture

`cvps` is a command line tool in Go. It manages ClaudeVPS sandboxes through the ClaudeVPS API. It has no server and no database.

This public repo holds a copy of the source and its CI. The source of record is `cli/` in the private `Achronon/claudevps` repo. See [distribution.md](distribution.md).

## Parts

| Path | What it does |
| --- | --- |
| `cmd/cvps` | Program entry point |
| `internal/cmd` | The commands |
| `internal/api` | HTTP client for the ClaudeVPS API |
| `internal/config` | Loads and saves the user config, and decides which credential is used |
| `internal/terminal` | The WebSocket terminal behind `cvps connect` and `cvps exec` |
| `internal/mutagen` | Runs the `mutagen` program for `cvps sync` |
| `internal/migration` | Scans a folder and uploads it with `rsync` for `cvps migrate` |
| `internal/version` | Version, commit and build date, set at build time |
| `scripts` | Build one platform, install a release, and an old check of `cvps up` |

## Data

**On your machine**

- `~/.cvps/config.yaml`: API address, default sizes, sync settings, and the API key, access token or `token_command`. The file is created with mode 0600 in a folder created with mode 0700 (`Save` in `internal/config/config.go`). Keys and tokens are stored as plain text.
- `./.cvps.yaml`: the ID and name of the sandbox that belongs to this folder. `cvps up` writes it and `cvps down` removes it (`internal/cmd/up.go`, `internal/cmd/down.go`).
- `cvps sync` changes your local folder too, because it syncs both ways by default. With `--one-way=local-to-remote` it only sends changes from your folder to the sandbox, and leaves files that were changed or added in the sandbox alone.
- **Do not use `cvps sync --one-way=remote-to-local`.** A bug makes it work the wrong way round: it overwrites `/workspace` in the sandbox with your local folder and deletes files that exist only in the sandbox (`CreateSession` in `internal/mutagen/mutagen.go`).
- `cvps file put`, `cvps migrate` and `cvps secret create --value-file` only read local files.

**Environment variables**

- The values of `CVPS_API_TOKEN`, `CVPS_TOKEN`, `CVPS_API_KEY` and `CVPS_TOKEN_COMMAND` are used but never saved: they sit in fields that `Save` leaves out (`envToken` and `envTokenCommand` in `internal/config/config.go`).
- `CVPS_API_URL` replaces the API address in the loaded config. `login`, `logout` and `config set` save that config, so the address then stays in `config.yaml` (`applyEnvOverrides` in the same file).

The credential used is the first one found: a token from the environment, the token command, the stored access token, the stored API key (`ResolveCredential`).

**In ClaudeVPS**

The API holds sandboxes, secrets, API keys and allow rules. `cvps sync` and `cvps migrate` write to `/workspace` in the sandbox over SSH. `cvps migrate` uploads the whole folder: its exclude patterns change only the summary it prints, because `rsync` gets no exclude list (`internal/cmd/migrate.go`, `internal/migration/migrator.go`).

## Dependencies

- **ClaudeVPS API**: `https://api.claudevps.com` unless the config says otherwise. API keys go in the `X-API-Key` header, other tokens in `Authorization: Bearer` (`internal/api/client.go`).
- **WebSocket terminal**: the address comes from the API. `cvps exec` always uses it. `cvps connect` uses it when SSH is not available or when asked.
- **Programs**: `ssh` for `connect`, `mutagen` for `sync`, `rsync` and `ssh` for `migrate`, a browser for `login`, and `/bin/sh` for the token command (`cmd` on Windows).
- **SSH host keys**: `connect` and `migrate` keep no record of them, so they do not notice when a sandbox's key changes (`UserKnownHostsFile=/dev/null` in `internal/cmd/connect.go` and `internal/migration/migrator.go`).
- **Go modules**: listed in `go.mod`.

## How it ships

Nothing is released from this repo. `Achronon/claudevps` publishes the binaries and `checksums.txt` to the GitHub releases here, and `Achronon/homebrew-tap` updates its formula on its own schedule ([distribution.md](distribution.md)).

`.github/workflows/ci.yml` runs on pull requests to `main` and pushes to `main`. It runs `make check` (the tests and four builds: macOS and Linux, each for amd64 and arm64), then builds the four again to keep them as CI artifacts.

`scripts/install.sh` downloads a release and installs it only if its SHA-256 matches `checksums.txt` from the same release. `CVPS_VERSION=vX.Y.Z` selects an older one.
