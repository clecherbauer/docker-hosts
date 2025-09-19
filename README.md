# docker-hosts

Automatically keeps `/etc/hosts` entries in sync with the Docker containers that are running on your machine (or on Docker Desktop). `docker-hosts` watches the Docker daemon, generates predictable hostnames for every container, and removes the entries again when containers stop.

Inspired by [`costela/docker-etchosts`](https://github.com/costela/docker-etchosts).

## Highlights
- Keeps track of container IP/hostname combinations without manual edits to `/etc/hosts`.
- Works with native Docker on Linux as well as Docker Desktop on macOS and Windows.
- Can run as a lightweight container, a background daemon/service, or in the foreground for debugging.
- Cleans up after itself so your hosts file returns to the original state when you stop the service.

## Supported Setups
- Docker container (bind-mounting `docker.sock` and the hosts file)
- Linux with native Docker (tested on Ubuntu 20.04+)
- macOS with Docker Desktop
- Windows with Docker Desktop

## How It Works
`docker-hosts` periodically inspects the Docker daemon for running containers. For each network alias it discovers, it adds a managed section to the configured hosts file. All entries are clearly tagged with `# !!! managed by clecherbauer/docker-hosts !!!`, which allows the tool to safely refresh or remove only its own content.

## Prerequisites
- Docker Engine / Docker Desktop with API access to the local Docker daemon (`/var/run/docker.sock` on Linux/macOS, named pipe on Windows).
- Administrative privileges to modify the hosts file (`/etc/hosts` or the Windows equivalent).
- Python 3.8+ when running from source (standalone binaries via the releases page bundle Python already).

## Installation
You can either run `docker-hosts` in Docker or install it natively. The Docker option is the quickest way to try it out and keeps your host system untouched.

### Option 1: Run inside Docker (recommended)
```bash
docker run -d \
  --name docker-hosts \
  --network none \
  --restart always \
  -v /etc/hosts:/etc/hosts \
  -v /var/run/docker.sock:/var/run/docker.sock \
  registry.gitlab.com/clecherbauer/tools/docker-hosts:v.1.2.3
```

### Option 2: Native installation
Download the platform-specific installer from the [v.1.2.3 release](https://gitlab.com/clecherbauer/tools/docker-hosts/-/releases/v.1.2.3) and follow the instructions below:

- **Linux (tested with Ubuntu 20.04+)**
  ```bash
  wget -q -O - "https://gitlab.com/clecherbauer/tools/docker-hosts/-/raw/v.1.2.3/linux/online-installer.sh" | sudo bash
  ```
  The script installs a `docker-hosts` binary to `/usr/local/bin` and registers it as a daemon using the bundled launcher.

- **macOS**
  Automatic installation is not available yet. Download the macOS archive from the release page, unpack it, and move the `docker-hosts` binary to a directory on your `PATH` (e.g. `/usr/local/bin`).

- **Windows (tested with Windows 10+)**
  Run the installer from an elevated PowerShell session:
  ```powershell
  Set-ExecutionPolicy Bypass -Scope Process -Force; \
  [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; \
  iex ((New-Object System.Net.WebClient).DownloadString('https://gitlab.com/clecherbauer/tools/docker-hosts/-/raw/v.1.2.3/windows/online-installer.ps1'))
  ```
  The installer registers `docker-hosts` as a Windows Service named `DockerHosts`.

## Usage
After installation you can start `docker-hosts` in the background or keep it in the foreground while testing.

### Start and stop
- **Linux/macOS binaries**
  ```bash
  sudo docker-hosts start          # runs as a background daemon (default)
  sudo docker-hosts start --no-daemon  # stays attached to the terminal, useful for debugging
  sudo docker-hosts stop           # stops the daemon and removes managed hosts entries
  ```
- **Windows service**
  ```powershell
  Start-Service DockerHosts
  Stop-Service DockerHosts
  ```
- **Docker container**
  Use `docker logs docker-hosts` to watch activity and `docker stop docker-hosts` to stop the container.

### What gets written to `/etc/hosts`
Given the following `docker-compose.yml` snippet for a project named `someproject`:
```yaml
services:
  someservice:
    networks:
      default:
        aliases:
          - somealias
```
`docker-hosts` will create entries similar to:
```
# !!! managed by clecherbauer/docker-hosts !!!
x.x.x.x      someproject-someservice.someproject_default someservice.someproject_default somealias <container_id>.someproject_default
```
For Docker Desktop environments the container IP is replaced by the VM IP (e.g. `host.docker.internal`). Whenever containers stop or the process exits cleanly, the managed section is removed.

> Docker does not guarantee unique aliases across different services or stacks. The fully qualified names that include the network suffix help avoid collisions when multiple projects define the same short alias.

## Configuration
You can tweak the behaviour of `docker-hosts` using environment variables. These can be set before launching the binary/service or added to the Docker container via `-e` flags.

| Variable | Description | Default |
| --- | --- | --- |
| `DOCKER_HOSTS_MODE` | Controls how IP addresses are resolved. Use `native` to write the container IP directly, or `docker-desktop` to resolve `host.docker.internal`. | Linux: `native`; macOS/Windows: `docker-desktop` |
| `DOCKER_HOSTS_FILE_PATH` | Absolute path to the hosts file to manage. | `/etc/hosts` (Linux/macOS), `C:\Windows\System32\Drivers\etc\hosts` (Windows) |
| `DOCKER_HOSTS_PID_FILE` | Location of the PID file used when running as a daemon (Linux/macOS). | `~/.config/docker-hosts/docker-hosts.pid` |

A manual hosts file path is handy when testing inside a container or when you want to manage an alternate hosts file before performing the real update.

## Troubleshooting
- Run `docker-hosts start --no-daemon` (or attach to the Docker container logs) to view tracebacks if something fails.
- Ensure that no other tool keeps overwriting `/etc/hosts`. Managed lines are always prefixed with the marker comment.
- Conflicting manual entries with the same hostnames should be removed so `docker-hosts` can manage them consistently.
- On Windows, check the Windows Event Viewer (Application log) for service output if the service fails to stay running.
- On Docker Desktop the entries point to the VM IP. Expose services through a proxy (Traefik, nginx, etc.) if you need to reach them from the host network.

## Development
1. Create a virtual environment and install dependencies: `pip install -r requirements_unix.txt` (or `requirements_windows.txt`).
2. Run `python docker_hosts_unix.py start --no-daemon` to execute the watcher in the foreground.
3. Use `python docker_hosts_unix.py stop` to clean up managed entries.

The project ships with a simple `tox` / `flake8` configuration (`tox.ini`) and helper scripts under `linux/` and `windows/` for packaging builds. Contributions are welcome via merge requests.

## License
This project is released under the terms of the [MIT License](LICENSE).
