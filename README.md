# Free Disk Space (Ubuntu)

A configurable GitHub composite action that removes selected preinstalled tools and caches from an Ubuntu runner and reports the **net change in available space on `/`**.

> **Important:** This action is destructive by design. Review the inputs before enabling package, Docker-volume, swap, or tool-cache cleanup. It is intended primarily for disposable GitHub-hosted runners. Self-hosted runners require extra care.

## Features

- Remove Android, .NET, and Haskell tool directories.
- Optionally remove .NET, browser, cloud, database, language, LLVM, and graphics APT packages.
- Optionally run `apt-get autoremove` and clear the APT cache.
- Prune unused Docker images, builder cache, and (opt-in) unused volumes.
- Optionally remove `RUNNER_TOOL_CACHE` when its final directory name is `hostedtoolcache` or `_tool` (a safety check for custom/self-hosted paths).
- Optionally disable and remove only the known `/mnt/swapfile` and `/swapfile` swap files; it never runs `swapoff -a`.
- Validate all boolean inputs and avoid embedding expressions directly in shell code.
- Report root filesystem statistics, per-operation net changes, step summary, and action outputs.

## Quick start

```yaml
name: CI
on: [push, pull_request]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Free disk space
        uses: YOUR_ORG/free-disk-space@v1

      - name: Build
        run: ./build.sh
```

Replace `YOUR_ORG/free-disk-space@v1` with the owner, repository, and release tag for your fork.

## Inputs

All inputs are strings containing `true` or `false`. Invalid values fail early. Defaults below favor the original action's common Android/.NET/Haskell/Docker cleanup while keeping broader package and data removal opt-in.

| Input | Default | Description |
|---|---:|---|
| `android` | `true` | Remove `/usr/local/lib/android`. |
| `dotnet` | `true` | Remove `/usr/share/dotnet`. |
| `haskell` | `true` | Remove `/opt/ghc` and `/usr/local/.ghcup`. |
| `large-packages` | `false` | Legacy umbrella switch enabling all package-removal categories and `apt-get autoremove`. |
| `remove-dotnet-packages` | `false` | Remove installed ASP.NET Core and .NET APT packages. |
| `remove-browsers` | `false` | Remove installed `google-chrome-stable` and `firefox` APT packages. |
| `remove-cloud-tools` | `false` | Remove installed Azure CLI, Google Cloud CLI/SDK, and PowerShell APT packages. |
| `remove-database-tools` | `false` | Remove installed MongoDB and MySQL APT packages. |
| `remove-language-packages` | `false` | Remove installed PHP and Mono APT packages. |
| `remove-llvm` | `false` | Remove installed LLVM, Clang, and LLD APT packages. |
| `remove-graphics-packages` | `false` | Remove `libgl1-mesa-dri`; may affect browser/graphics tests. |
| `remove-unused-packages` | `false` | Run `apt-get autoremove -y`; review on self-hosted runners. |
| `apt-cache` | `true` | Run `apt-get clean`. |
| `docker-images` | `true` | Remove all unused Docker images, including unused tagged images. |
| `docker-build-cache` | `false` | Remove all unused cache for the selected Docker builder. |
| `docker-volumes` | `false` | Remove unused Docker volumes, including named volumes. |
| `tool-cache` | `false` | Remove the directory in `RUNNER_TOOL_CACHE`. Later setup actions may redownload tools. |
| `swap-storage` | `false` | Remove only active swap files at `/mnt/swapfile` or `/swapfile`. |

### Example: aggressive cleanup on a disposable GitHub-hosted runner

```yaml
- name: Free disk space
  uses: YOUR_ORG/free-disk-space@v1
  with:
    android: true
    dotnet: true
    haskell: true
    remove-dotnet-packages: true
    remove-browsers: true
    remove-cloud-tools: true
    remove-database-tools: true
    remove-language-packages: true
    remove-llvm: true
    remove-graphics-packages: true
    remove-unused-packages: true
    apt-cache: true
    docker-images: true
    docker-build-cache: true
    docker-volumes: false
    tool-cache: false
    swap-storage: false
```

Only enable browser/tool removals when later steps do not need those tools. `docker-volumes: true` deletes unused named volumes and should be treated as destructive.

### Example: keep browsers and tool cache

```yaml
- uses: YOUR_ORG/free-disk-space@v1
  with:
    android: true
    dotnet: true
    haskell: true
    docker-images: true
    remove-browsers: false
    tool-cache: false
```

## Outputs

| Output | Description |
|---|---|
| `space-before-bytes` | Available bytes on `/` before cleanup. |
| `space-after-bytes` | Available bytes on `/` after cleanup. |
| `space-gained-bytes` | Net change in available bytes on `/`; can be negative. |
| `space-gained-mib` | Net change in available MiB on `/`; can be negative. |

Example:

```yaml
- name: Free disk space
  id: disk
  uses: YOUR_ORG/free-disk-space@v1

- name: Print result
  env:
    SPACE_GAINED_MIB: ${{ steps.disk.outputs.space-gained-mib }}
  run: echo "Net available space change: ${SPACE_GAINED_MIB} MiB"
```

The action also writes a Markdown report to `$GITHUB_STEP_SUMMARY`.

## Measurement semantics

Measurements use `df --output=... -k /` and therefore represent available space on the root filesystem only. They deliberately do not sum values from other mounts or pseudo-filesystems. Per-operation and total values are **net changes in available space** between measurements; they are not exact sums of deleted file sizes. Other processes and filesystem activity can affect the result.

## Safety and compatibility

- Ubuntu is checked using `/etc/os-release`; non-Ubuntu systems fail rather than attempting an unsupported cleanup.
- Input values are passed through environment variables and validated as strict booleans.
- Directory deletion rejects empty, relative, symlink, and protected root/system paths.
- `swapoff -a` is never used. Only the two documented runner swap-file paths are considered.
- Docker volumes, APT autoremove, tool-cache deletion, broad package categories, and swap cleanup are opt-in (except Docker images, which retain the original default).
- This action does not run `apt-get update` because package indexes are not needed for removals and updating them would consume time and disk space.
- Ubuntu runner images evolve. Test the exact cleanup configuration against the Ubuntu versions used by your workflow.
- Tool-cache deletion is restricted to `/opt/hostedtoolcache` or the standard self-hosted runner `.../_work/_tool` layout; custom paths are skipped as a safety measure.
- On self-hosted runners, understand the contents of `RUNNER_TOOL_CACHE`, Docker, APT, and swap before enabling destructive options.

## Development

Requirements: Bash, `df`, `awk`, `numfmt`, Bats, and ShellCheck. `shfmt` is also recommended for formatting. On Ubuntu, these can be installed with APT (package availability may vary by release).

```bash
make check
make format-check
```

The Bats tests exercise helper behavior without deleting runner directories or invoking real APT/Docker cleanup. The manually triggered `Composite action integration` workflow runs the action with all cleanup disabled and verifies its output contract on Ubuntu 24.04 and 26.04.

## Repository layout

```text
.
├── action.yml
├── scripts/
│   ├── cleanup.sh
│   ├── lib/common.sh
│   └── cleanup/
│       ├── android.sh
│       ├── dotnet.sh
│       ├── haskell.sh
│       ├── packages.sh
│       ├── docker.sh
│       ├── tool-cache.sh
│       └── swap.sh
├── tests/
├── .github/
│   ├── dependabot.yml
│   └── workflows/
│       ├── ci.yml
│       └── integration.yml
├── LICENSE
├── CONTRIBUTING.md
├── SECURITY.md
├── RELEASING.md
├── CHANGELOG.md
├── Makefile
├── .gitattributes
└── .gitignore
```

## License

MIT. See [LICENSE](LICENSE).
