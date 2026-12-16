# Working on dockedbash

## Project layout

- `dockedbash` runs on macOS. It builds the image, mounts the selected project, and handles Safari and XQuartz integration. Keep it compatible with the Bash shipped with macOS.
- `entrypoint.sh` runs in Linux. It creates the Mac user’s container account, prepares the uv and Codex paths, starts the Codex callback listeners, and drops privileges before running the shell.
- `bashrc` loads the selected project’s shell configuration and sets the prompt. `browser-open` queues HTTP and HTTPS URLs for the Mac launcher to open in Safari.
- `Dockerfile` declares the installed tools and files. Update `.dockerignore` if a new file must be copied into the image.

## Runtime behavior

- Mount the selected Mac directory at `/workspace` and use it as the container user’s home and starting directory. Preserve username, UID, and GID mapping. The project’s `.bashrc`, `.ssh`, and `.aws` belong to the user.
- Keep Codex credentials, settings, and installed releases in `/workspace/.codex`, which is the selected Mac project’s `.codex` directory. Do not look up or import Codex state from Docker volumes. Keep app-server runtime directories on per-container tmpfs mounts so simultaneous sessions cannot act on each other’s daemon PID files or sockets. Preserve user data when repairing legacy daemon links.
- Keep the Codex callbacks on Mac loopback ports `1455` and `1457`. If Docker reports that a callback port is in use, start the session without callback forwarding. Keep Docker’s default seccomp filter enabled; Codex runs with full access inside the container, so commands can modify mounted project data while Docker remains the boundary around the Mac.
- XQuartz is optional. Preserve terminal startup when the display, TCP listener, or authentication cookie is unavailable. Keep XQuartz cookies and browser requests in the private per-session directory and out of diagnostic output.

## Python environments

- Treat repository-local `.venv`, `venv`, `.venv-*`, and `venv-*` directories as user-owned. Do not create, replace, remove, or install into them without an explicit request.
- Outside the Docker sandbox, use uv only when explicitly requested. Inside the Docker sandbox, uv is authorized for project startup, dependency installation, and validation using the project-specific `UV_PROJECT_ENVIRONMENT` under `/opt/venv/`.
- Before creating an environment, report its absolute path and confirm that it is outside the repository. Use a directory under `/opt/venv/` named for the project and Linux platform. If switching projects, select the new project’s environment path first.

## Validation

- Do not add test code unless requested.
- Check shell syntax with `for file in dockedbash entrypoint.sh browser-open bashrc; do bash -n "$file" || exit; done`. For runtime changes, build the image and smoke-test the affected command in Docker.
- Use a disposable volume to reproduce Codex state issues. Check Safari and XQuartz from a Mac desktop session and identify any desktop behavior you could only verify in Linux.
