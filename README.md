# dotfiles-win

Personal Windows configurations for PowerShell, Oh My Posh, Neovim, Codex, OpenCode, Git, Windows Terminal, GlazeWM, and Zebar.

## Install

Use PowerShell 7.3+ and install the applications first. Zebar requires Node.js 22.12+ to build its bar. Neovim requires Neovim 0.12+, ripgrep, and fd. Install 0xProto Nerd Font and open Windows Terminal once before setup. GlazeWM and Zebar configuration links require Developer Mode or an elevated shell.

Review the curated environment with `.\scripts\packages.ps1`. Add `-InstallMissing` to install missing tools, `-Upgrade` to update selected manager-owned tools, or `-DryRun` to preview either operation. Both installation and upgrades are opt-in. See [package setup](config/packages/packages.md) for groups, individual selections, the WinGet export, and runtime prerequisites.

```powershell
git clone --recurse-submodules https://github.com/TenofHearts/dotfiles-win.git dotfiles
cd dotfiles
.\install.ps1 -DryRun
.\install.ps1
. $PROFILE.CurrentUserCurrentHost
```

Installers skip existing target files, directories, and links by default. Add `-Force` (or `--force`) to update or replace them, for example `.\install.ps1 --force` or `.\scripts\codex.ps1 -Action install --force`. Use `-Force -DryRun` to preview updates. Forced updates do not create backups; Git and Windows Terminal retain their selective merge behavior. Zebar skips building when its target configuration already exists, and preserves an existing menu-bar pack unless forced. Restore actions and the `-Manifest` and `-StatePath` options have been removed.

Keep the checkout in a stable location. Add `-SkipNvim`, `-SkipCodex`, `-SkipOpenCode`, `-SkipGit`, `-SkipTerminal`, `-SkipGlazeWM`, or `-SkipZebar` to omit an application.

## Configurations

Run these commands from the repository root to load individual configurations.

| Configuration | Purpose | Load |
| --- | --- | --- |
| PowerShell / Oh My Posh | Shell profile and prompt theme. | `.\scripts\links.ps1 -Action install` |
| Neovim | Code editor configuration. | `.\scripts\nvim.ps1 -Action install` |
| Codex | Shared CLI profile and preferences. | `.\scripts\codex.ps1 -Action install` |
| OpenCode | Shared server overlay, personal instructions, and CLI settings. | `.\scripts\opencode.ps1 -Action install` |
| Git | Shared preferences and ignore rules. | `.\scripts\git.ps1 -Action install` |
| Windows Terminal | Terminal appearance and keybindings. | `.\scripts\terminal.ps1 -Action apply` |
| GlazeWM | Tiling window management. | `.\scripts\glazewm.ps1 -Action install` |
| Zebar | Workspace and system-status menu bar. | `.\scripts\zebar.ps1 -Action install` |

Reload PowerShell and restart Neovim, GlazeWM, and Zebar after loading their configurations. For custom locations, use the corresponding `*Path` option in `install.ps1` or `-ConfigPath` in an application script (`-ProfilePath` for PowerShell).

## Update

Shared AI agent settings live in the `config/ai` [configuration submodule](https://github.com/TenofHearts/ai-config), with one directory per agent. It is also used by [dotfiles](https://github.com/TenofHearts/dotfiles). Currently, the Codex installer symlinks only `config/ai/codex/dotfiles.config.toml` into `$env:CODEX_HOME` (or `$HOME/.codex` when unset), preserving local `config.toml`, credentials, sessions, and plugins. The link requires Developer Mode or an elevated shell. Use `-CodexPath` in `install.ps1` or `-ConfigPath` in `scripts/codex.ps1` to choose another destination file; `-Action status` verifies the link. To repair a link from the previous layout, run `.\scripts\codex.ps1 -Action install -Force`.

Reload PowerShell to activate the `cx` function, which forwards arguments to Codex with `--profile dotfiles`. Matching shared preferences override local settings. Invoke `codex` directly to use local defaults. Restart Codex after updating the profile. Commit shared preference changes inside `config/ai` first, then update the parent repository's submodule reference.

### OpenCode

Install OpenCode separately. The installer links `dotfiles.config.json`, `personal-instructions.md`, and `cli.json` from the shared submodule, following the [macOS setup](https://github.com/TenofHearts/dotfiles-apple/blob/main/README.md). The links require Windows Developer Mode or an elevated shell.

```powershell
.\scripts\opencode.ps1 -Action install -DryRun
.\scripts\opencode.ps1 -Action install
.\scripts\opencode.ps1 -Action status
. $PROFILE.CurrentUserCurrentHost
oc
```

`oc` forwards arguments and runs `opencode --standalone` with the shared server overlay. Plain `opencode` uses its usual server configuration. Both commands use the linked CLI preferences. Keep the gateway key in the local `$HOME/.config/opencode/thirdparty.key` file.

The installer and `oc` look in `$env:XDG_CONFIG_HOME/opencode` when set and `$HOME/.config/opencode` otherwise. The shared overlay references the instructions and key under `$HOME/.config/opencode`, so keep those paths available if you use a different config root. Use `-Force` to replace conflicting files.

```powershell
git pull
git submodule sync --recursive
git submodule update --init --recursive
.\install.ps1 -Force
. $PROFILE.CurrentUserCurrentHost
```

Restart Neovim, GlazeWM, and Zebar to load updates.
