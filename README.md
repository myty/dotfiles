# dotfiles

Cross-platform dotfiles for [Nushell](https://www.nushell.sh) on macOS, Linux and Windows. Tool versions come from [mise](https://mise.jdx.dev).

## What you get

- **Prompt and navigation:** [starship](https://starship.rs) prompt and [zoxide](https://github.com/ajeetdsouza/zoxide) (`z <dir>` jumps to frequently used directories, `zi` picks one interactively with [fzf](https://github.com/junegunn/fzf)).
- **Completions:** [carapace](https://carapace.sh) completes most CLIs (`git`, `gh`, `docker`, `mise`, `dotnet` and more); fuzzy, case-insensitive matching.
- **Tool versions:** `mise/shell-tools.toml` provides the shell tools globally, and `mise.toml` pins the dev runtimes for this repo.
- **PATH order:** mise tools first, then Homebrew, then everything else, kept that way even when mise or an installer rewrites `PATH`.
- **History:** SQLite-backed, 100k entries.
- **Aliases and commands:** `cls`, `gp`, `gam` (amend without editing), `gpr` (pull with rebase), `up` (update installed tools).

## Prerequisites

Install [Nushell](https://www.nushell.sh/book/installation.html) 0.117 or newer and [mise](https://mise.jdx.dev/getting-started.html). On Windows, creating symlinks requires developer mode or an elevated shell.

## Install

```nu
git clone https://github.com/myty/dotfiles
cd dotfiles
nu install.nu
mise install
```

Run the installer from the checkout root: it links the current directory. Before installing, check whether `~/.config/dotfiles` or `~/.config/mise/conf.d/dotfiles.toml` already exists. The installer leaves existing paths in place; it does not switch them to this checkout.

`mise install` in this directory installs the shell tools and the repo's dev runtimes. Missing shell tools are skipped at startup.

The installer can be re-run. It:

1. Initializes submodules at the commits pinned by this repo and enables recursive submodule updates for future pulls in this checkout only.
2. Symlinks the repo to `~/.config/dotfiles`. Windows needs developer mode or an elevated shell.
3. Appends `source` lines to Nushell's `env.nu` and `config.nu`, if they're missing.
4. Symlinks `mise/shell-tools.toml` into `~/.config/mise/conf.d/`, which mise merges into its global config so the shell tools work from any directory.
5. Seeds `~/.nushellrc` from `examples/.nushellrc.example`, if it doesn't exist.

Open a new Nushell afterwards. Run `nu --version`, `mise --version`, and `which starship zoxide carapace fzf` to check the installation. `mise which starship` can locate a mise-installed binary even before it is on `PATH`.

## How it loads

Nushell starts in this order, and the order matters:

1. `nushell/env.nu` sources `~/.nushellrc`, then refreshes tool init scripts (below).
2. `nushell/config.nu` sets options, then sources `aliases.nu`, `commands.nu` and an optional `local.nu`.
3. Nushell's vendor autoload directory loads the generated scripts alphabetically: `carapace`, `mise`, `starship`, `zoxide`, then `zz-path-priority`.

`nushell/autoload.nu` writes the generated scripts. It regenerates one when missing or when its tool binary is newer; for mise, an outermost shell can also trigger a refresh when non-mise PATH entries are missing from the cache. The `zz-` prefix makes the PATH script sort after mise's, so its hook runs last.

On Nushell 0.118 and newer, the cached mise activation script is also adjusted to remove its deprecated CSV `--no-infer` flag. Earlier Nushell versions retain the flag to preserve string values.

## Layout

| Path | Purpose |
| --- | --- |
| `install.nu` | Idempotent installer |
| `mise/shell-tools.toml` | Shell tools, linked into mise's global `conf.d/` |
| `mise.toml` | Dev runtimes, active only inside this repo |
| `nushell/env.nu` | Refreshes generated init scripts, sources `~/.nushellrc` |
| `nushell/config.nu` | Shell options; loads aliases, commands and `local.nu` |
| `nushell/aliases.nu`, `commands.nu` | Aliases and custom commands |
| `nushell/autoload.nu` | Generates and caches init scripts in the vendor autoload dir |
| `nushell/path-priority.nu` | The PATH ordering logic and its `pre_prompt` hook |
| `nushell/nu_scripts` | Submodule of the `myty/nu_scripts` fork (not loaded by default) |
| `examples/.nushellrc.example` | Template for `~/.nushellrc` |
| `docs/nushell-setup.md` | Machine setup and troubleshooting guide |
| `tests/` | Nushell behavior checks |

## Customize

- **Machine-specific environment:** edit `~/.nushellrc`. It lives outside the repo, and `env.nu` sources it before everything else. It's the place for `$env.EDITOR`, tokens and local-only commands.
- **Machine-specific shell config:** create `nushell/local.nu`. It's gitignored and loaded last by `config.nu`.
- **Check PATH order:** `$env.PATH | first 10` should list mise paths, then Homebrew's.

## Troubleshooting

- **Changes do not appear:** inspect `ls -l ~/.config/dotfiles` and confirm the link points to the checkout you edited. Re-running the installer does not replace an existing link. Open a new shell after changes.
- **Submodule is out of sync:** run `git submodule update --init --recursive` from the repo root. The installer configures future pulls to update initialized submodules automatically.
- **Startup warning in `vendor/autoload/mise.nu`:** `mise activate nu` generates that file; it is not `~/.nushellrc`. On Nushell 0.118+, this repo removes the deprecated `from csv --no-infer` flag on startup, including from an existing cached script. If the warning persists, check that the active `~/.config/dotfiles` points to a checkout containing this fix and that its `env.nu` is sourced.
- **A tool is missing or reports “No version is set for shim”:** run `mise install` from the repo and verify the `~/.config/mise/conf.d/dotfiles.toml` link. Shell tools must be configured globally, not only in the repo's `mise.toml`.
- **Find the files Nushell actually loads:** inspect `$nu.env-path`, `$nu.config-path`, and `($nu.data-dir | path join vendor autoload)`. `nu -c` does not exercise interactive startup; open a new interactive shell to check it.

For machine setup and deeper diagnosis, see [docs/nushell-setup.md](docs/nushell-setup.md). Local configuration can contain secrets; review it before sharing logs or excerpts.

## Maintenance

- **`up`:** updates available Homebrew packages, mise tools, GitHub CLI extensions, global skills, and Copilot and Claude plugins. A failed step does not stop the rest; failures are listed at the end. Pruning is skipped if the mise upgrade fails. Homebrew upgrades and mise pruning run without confirmation. Pruning can remove versions referenced only through environment variables or command-line requests. Run it as your normal user; commands that need elevation may still prompt or fail.
- **CI** (`.github/workflows/check.yml`): runs `install.nu` on Linux, macOS and Windows with current Nushell and the 0.117 minimum, parse-checks Nushell files, and runs the behavior checks in `tests/`.
- **`nu_scripts` fork:** `sync_nu_scripts_fork.yml` fast-forwards `myty/nu_scripts` from upstream daily. It needs a repository secret, `NU_SCRIPTS_FORK_TOKEN`: a fine-grained PAT with Contents read/write on `myty/nu_scripts` only.
- **Dependabot:** checks the submodule daily and GitHub Actions versions weekly. Verified Dependabot PRs for these updates are set to auto-merge with a squash commit after the required checks pass.
- **Auto-merge setup:** in the dotfiles repository settings, enable auto-merge and protect `main` with the required status checks `nu-check (ubuntu-latest)`, `nu-check (macos-latest)`, and `nu-check (windows-latest)`. Apply the rule to administrators too. The workflow fails closed without these settings; after changing them, rerun a failed Dependabot auto-merge workflow. No fork settings changes are required.
- **Actions policy:** GitHub blocks `pull_request_target` by default on public repositories. Allow that event for `.github/workflows/dependabot-auto-merge.yml` and restrict the policy's actors to `dependabot[bot]`. The workflow never checks out PR code.
