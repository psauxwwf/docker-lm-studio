# docker-lm-studio

LM Studio container based on `ghcr.io/psauxwwf/tuxee:latest`. Tuxee provides a browser interface and runs GUI applications on a virtual X11 display; Selkies and KDE are not used.

## Access

| Service | Address |
| --- | --- |
| Tuxee (HTTPS) | `https://127.0.0.1:3001` |
| LM Studio API | `http://127.0.0.1:1234/v1/models` |

Tuxee's local certificate must be trusted or accepted in the browser. Its default user and password are `tuxee` / `tuxee`. Set `TUXEE_PASSWORD` before starting the container and recreate it after changing the password:

```bash
TUXEE_PASSWORD='your-password' docker compose up -d
```

The Tuxee interface is bound to localhost; use an SSH tunnel for remote access. The API is published on all host interfaces, as in the previous configuration. Restrict its port mapping or enable LM Studio API authentication if needed.

After signing in to Tuxee, open a terminal and run:

```bash
lm-studio
```

Tuxee displays the LM Studio window in the browser. The API server starts automatically without opening the GUI.

LM Studio cannot run its GUI and the headless `llmster` daemon at the same time. If the API is already running, the GUI prompts you to quit llmster: select **Quit llmster and continue**. This temporarily stops the API and unloads any models managed by llmster. Once the GUI has opened, start the API again from another Tuxee terminal:

```bash
lms server start --bind 0.0.0.0
```

After exiting the GUI, run the same command to restart the headless API or restart the container.

## Persistent data

`./config` is mounted both at `/config` and `/home/tuxee`. This retains existing absolute `/config` paths from the Selkies image while using the same LM Studio files as the Tuxee user. `./tuxee-state` stores Tuxee state and SSH host keys. Both directories are ignored by Git.

The image's existing `tuxee` user has UID/GID 1000; the base image rejects a different UID/GID for this user. Existing `./config` files must be accessible to that user.

## Run

Build the image locally before starting it:

```bash
task image:build
task up:cpu
```

Alternatively, start with a GPU override:

```bash
task image:build:nvidia
task up:nvidia
```

For AMD or Intel, use the base image:

```bash
task up:amd
task up:intel
```

The hardware-specific tasks use the corresponding `docker-compose.*.yaml` overrides.

## Build and publish

```bash
task image:build
task image:build:nvidia
task image:push
task image:push:nvidia
LM_STUDIO_VERSION=1.2.3 task image:publish
LM_STUDIO_VERSION=1.2.3 task image:publish:nvidia
LM_STUDIO_VERSION=1.2.3 task release:create
```

The base image is `ghcr.io/psauxwwf/docker-lm-studio:latest`; the NVIDIA image is
`ghcr.io/psauxwwf/docker-lm-studio:nvidia-latest`. Versioned tags use `:1.2.3`
and `:nvidia-1.2.3`, respectively. The NVIDIA image adds `libegl1` to the base image.

## Build arguments

Required packages include GTK, Electron runtime libraries, Mesa Vulkan drivers and `rsync`. Optional groups:

- `INSTALL_LMSTUDIO_RUNTIME_PACKAGES=true`: install `nvidia-cuda-toolkit` and `libvulkan-dev` (disabled by default).
- `INSTALL_OPTIONAL_HELPER_PACKAGES=false`: omit `python3` and `xclip` (enabled by default).

The API startup script optionally updates installed runtimes. Disable the update with:

```bash
LMS_UPDATE=false task up:cpu
```

The init script starts `lms server start --bind 0.0.0.0` as the `tuxee` user, then runs `lms runtime get --list --allow-incompatible` and `lms runtime update --all --yes --allow-incompatible` when `LMS_UPDATE` is enabled.

## Auto-Evict

Change Auto-Evict through **Developer → Server Settings → Auto-Evict** in LM Studio. Its setting is stored in `config/.lmstudio/settings.json` under `unloadPreviousJITModelOnLoad`.
