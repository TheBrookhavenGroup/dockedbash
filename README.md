# dockedbash

Dockedbash opens an interactive Bash shell in Docker Desktop with a Mac directory as the project root. It includes AWS CLI v2, Codex CLI, Emacs, Git, OpenSSH, Python 3, Terraform, and uv.

The public Docker Hub repository is [marc330/dockedbash](https://hub.docker.com/r/marc330/dockedbash). To pull a published image, choose a `dockedbash-YYYY-MM-DD` tag from the [tags page](https://hub.docker.com/r/marc330/dockedbash/tags).

## Quick start

Start Docker Desktop on your Mac, then run this from the project checkout.

```bash
./dockedbash "/path/to/project"
```

Run `./dockedbash` without an argument to use the current directory. The launcher builds the `dockedbash:local` image and starts a disposable container. Type `exit` to close the shell.

To rebuild the image manually and pull the latest base image layers, add this alias to your Mac’s `~/.zshrc` (adjust the checkout path if needed):

```zsh
alias dockedbash_build='docker build --pull --tag dockedbash:local "$HOME/dev/dockedbash"'
```

Reload the file with `source ~/.zshrc`, then run `dockedbash_build` whenever you want to update the image, including after Codex or other image components have been updated.

Inside the container:

- The selected directory is mounted read-write at `/workspace`. Changes are written directly to the Mac directory.
- Bash runs with your Mac username, UID, and GID. The selected directory is also your home directory, so `~` and bare `cd` go to `/workspace`.
- Interactive Bash loads the project’s `~/.bashrc` if present. For user `alex` and project `example`, the starting prompt is `alex@example:~/`.
- The project’s files, including any shell history or tool configuration written there, persist on the Mac. The container’s other files are removed on exit, except where Docker volumes are attached.

### Project startup and port forwarding

Optional `--publish HOST_PORT:CONTAINER_PORT` arguments publish container ports
on Mac localhost. Repeat the option to publish more than one port. The optional
`--start-script PATH` runs a script from inside the selected project, as the Mac
user, before the interactive shell starts. Absolute script paths and paths
relative to the current directory are accepted, but the script must be inside
the selected project directory.

```bash
./dockedbash --publish 55080:8000 --start-script "$HOME/dev/example/start.bash" \
  "$HOME/dev/example"
```

This example makes container port 8000 available at `http://127.0.0.1:55080`.
The startup script can use `dockedbash-open URL` to ask the Mac launcher to open
the URL in Safari.

### Optional Zsh shortcuts

If you keep your checkout at `~/dev/dockedbash`, add these aliases to your Mac’s `~/.zshrc` and reload it with `source ~/.zshrc`.

```zsh
alias project_shell='"$HOME/dev/dockedbash/dockedbash" "$HOME/dev/example"'
alias project_shell_pg='"$HOME/dev/dockedbash/dockedbash" --host-postgres "$HOME/dev/example"'
```

Run `project_shell` for a regular session. Use `project_shell_pg` to connect to PostgreSQL on the Mac. The `--host-postgres` option sets `PGHOST=host.docker.internal` and `PGPORT=5432` inside the container. PostgreSQL must accept connections from Docker Desktop.

### Publish to Docker Hub

After building `dockedbash:local`, pass your Docker Hub username and repository as one argument.

```zsh
./update_docker_hub.zsh username/repository
```

To save the destination on your Mac, add this alias to `~/.zshrc`. Replace the script path and `username/repository` with your own values.

```zsh
alias dockedbash_update_hub='"$HOME/dockedbash/update_docker_hub.zsh" username/repository'
```

The script uses Docker’s saved credentials. If Docker Hub rejects the push for an authentication or access error, the script runs `docker login` with the supplied username and retries once. If prompted, enter a personal access token with write permission.

The script pushes a tag named `dockedbash-YYYY-MM-DD`, verifies the remote manifest, and opens the repository’s tags page. Publishing again on the same day can replace that day’s remote tag.

## Codex and Safari

Run `codex login` inside Dockedbash. The launcher opens the sign-in URL in Safari on your Mac and forwards the browser callback to Codex. Codex settings, login, and session history are stored in the selected project’s `.codex` directory.

Dockedbash uses the `.codex` directory in the selected project as its Codex home. It does not check or import state from Docker volumes.

Run `codex` with no arguments to open the previous-session picker. It shows all saved sessions and uses your current directory when resuming. To start a fresh session directly, run `command codex`. Subcommands and arguments, such as `codex login` or `codex --version`, go directly to Codex.

To test the browser handoff independently, run:

```bash
xdg-open 'https://example.com'
```

The launcher sets `BROWSER` and provides `xdg-open` and `open` for HTTP and HTTPS links. If Safari does not open during sign-in, open the URL Codex displays and leave Codex running until it receives the callback.

Sessions in the same project share Codex settings and login. Each container has its own daemon sockets. The first session to bind Mac loopback ports `1455` and `1457` can receive browser sign-in callbacks. If either port is busy, the new session starts without callback forwarding. Use `codex login --device-auth` if you need to sign in from that session.

Codex commands run with full access inside the container and can modify the mounted project. Docker’s default seccomp filter remains enabled.

If Codex reports that its daemon executable is missing or the control socket is unavailable, start a fresh dockedbash session. Startup repairs the executable link from older volumes and creates fresh daemon runtime directories while preserving your login and settings. If the daemon still needs to be installed, run `codex app-server daemon start` inside dockedbash, then retry `codex`.

## Python and uv

Dockedbash sets `UV_PROJECT_ENVIRONMENT` to a project-specific path under `/opt/venv/` and prints that path at startup. For a project with a `pyproject.toml`, use the usual uv project commands.

```bash
uv sync
uv run python --version
```

The uv environment is created inside the container and is removed on exit. Launch dockedbash from the root of each Python project to give each one its own environment path.

## SSH, Git, and AWS

OpenSSH reads the selected project’s `~/.ssh/config`, keys, and `known_hosts`. To test GitHub authentication, run `ssh -T git@github.com`. If your key has a custom filename, select it in the project’s SSH config.

```sshconfig
Host github.com
    User git
    IdentityFile ~/.ssh/your_private_key
    IdentitiesOnly yes
```

If `git pull` still names an old key, check for a Git override with `git config --show-origin --get core.sshCommand`.

AWS CLI reads configuration from the project’s `~/.aws`. If you already have an IAM Identity Center profile configured there, you can sign in with `aws sso login --profile PROFILE --use-device-code`.

## Graphical Emacs

Use `emacs -nw filename` in any dockedbash session for terminal editing. To display Emacs windows on your Mac:

1. Install [XQuartz](https://www.xquartz.org/) on the Mac. With Homebrew, run `brew install --cask xquartz`. If the installer asks you to log out and back in, do that before opening XQuartz.
2. In **XQuartz → Settings → Security**, enable **Authenticate connections** and **Allow connections from network clients**, then quit XQuartz with **⌘Q** so the new settings take effect on restart.
3. Start a fresh dockedbash session. The launcher starts XQuartz if needed, looks for its local display socket if necessary, and passes the display address and a temporary authentication cookie into the container.
4. After you see `dockedbash: XQuartz display configured.`, run `emacs -Q` to test a graphical window before loading your Emacs configuration.

If the launcher reports no display after installation, log out of macOS and back in. If it reports a network or authentication problem, check the corresponding XQuartz setting and restart XQuartz before relaunching dockedbash. The current connection uses TCP, so terminal mode is available when XQuartz is configured for local-only connections.
