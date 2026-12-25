# Setup script spec

**Status:** schema done. Windows list collected. `packages.toml` is started but has no entries. Other code not written.
**Next action (10 min):** add the 7 shared tools from section 7A to `setup/packages.toml`.

## Build order

Time estimates are rough.

1. [ ] `setup/packages.toml`: fill it from section 7 (Mac and Windows lists). About 45 min.
2. [x] `setup/packages.schema.json`: section 5. About 45 min, since you haven't written one before.
3. [ ] `setup/install.nu`: section 6. About 2 to 3 hours.
4. [ ] `setup/bootstrap.sh` and `setup/bootstrap.ps1`: section 2. About 30 min each.
5. [x] Run the Windows agent prompt (section 7F). Its answer is in section 7.

After step 4: push and tell me. I review, findings only, with `file:line`.

## Sections

1. Goal
2. Files
3. nushell/ and nvim/ repos
4. Manifest format
5. Schema file
6. install.nu behavior
7. Package lists and Windows prompt
8. Docs to read
9. Verification

---

## 1. Goal

After a Mac reset, or on a new Windows PC, one command reinstalls your apps.

- Today nothing records what is installed. Mac: 11 brew formulae, 5 casks, 16 apps installed by hand. Windows: 51 winget packages, 22 programs installed by hand.
- One shared manifest (`packages.toml`) plus one Nushell script (`install.nu`).
- macOS installs with brew. Windows installs with winget, and falls back to scoop. No app needs scoop today.
- Apps installed by hand are only listed, as a checklist printed at the end.
- Per CLAUDE.md, you write the code. My part is this spec and reviewing your push.

---

## 2. Files

All in `~/.config/setup/` (new folder, same repo as the rest of your config).

| File | Job |
|---|---|
| `packages.toml` | The manifest. Nushell parses TOML natively with `open`. |
| `packages.schema.json` | JSON Schema for editor checking (section 5). |
| `install.nu` | The installer. |
| `bootstrap.sh` | Mac: gets a fresh machine to the point where it can run nu. |
| `bootstrap.ps1` | Windows: same job. |

**Why not inside `nushell/`:** that folder is a separate repo (`justbarnt/nushell-config`). The setup belongs with the whole dotfiles repo.

### Bootstrap steps

On Mac (`bootstrap.sh`):

1. Install Homebrew.
2. `brew install nushell git`
3. Clone `~/.config` over HTTPS with `--recurse-submodules`. There are no SSH keys yet; see `ssh-setup.md`.
4. Clone the `[[repo]]` entries into place (section 3).
5. Run `nu setup/install.nu`.

On Windows (`bootstrap.ps1`): run `winget install Nushell.Nushell Git.Git`, then the same steps 3 to 5.

---

## 3. nushell/ and nvim/ repos

**Recommendation:** keep them as separate repos. The bootstrap clones them. Don't make them submodules.

### What's there now

- Both are their own repos: `justbarnt/nushell-config` and `justbarnt/nvim`.
- `.gitignore` hides them from `~/.config`.
- Only `topiary` and `rex/rex-types` are submodules.
- `.git/modules/nushell` and `.git/modules/nvim` are left over from when they were submodules.
- `nushell/.git` still points into `~/.config/.git/modules/nushell`.

### Why not submodules

- A submodule pins a commit. Every commit to nushell or nvim needs a second commit in `~/.config` to move the pin.
- `git submodule update` leaves them on a detached HEAD.
- You edit both often, so you'd fight that constantly.
- For reinstalling, a plain clone of each repo's default branch is enough.

### How the bootstrap clones them

Add a `[[repo]]` list to the manifest. The bootstrap clones each entry over HTTPS, then runs `git remote set-url --push origin <ssh url>`. Pushing then works once SSH keys exist.

```toml
[[repo]]
path = "nushell"                  # relative to ~/.config
url  = "https://github.com/justbarnt/nushell-config"
ssh  = "git@github.com:justbarnt/nushell-config"
```

### Optional cleanup (you do this)

`nushell/.git` is a pointer file. The real data is in `~/.config/.git/modules/nushell`, and its `core.worktree` is `../../../nushell`. Deleting that folder would break the nushell repo.

1. `rm nushell/.git`
2. `mv .git/modules/nushell nushell/.git`
3. `git -C nushell config --unset core.worktree`
4. `git -C nushell status` to check it works.
5. Delete `.git/modules/nvim`. It's safe because `nvim/.git` is already a real folder.

---

## 4. Manifest format

```toml
#:schema ./packages.schema.json

[[package]]
name   = "ripgrep"                              # display name
brew   = { id = "ripgrep" }                     # kind defaults to "formula"
winget = { id = "BurntSushi.ripgrep.MSVC" }
# scoop = { id = "..." }                        # only when winget has no package

[[package]]
name = "Ghostty"
brew = { id = "ghostty", kind = "cask" }        # macOS app or font

[[manual]]
name    = "Xcode"
os      = ["macos"]                 # macos | windows
source  = "Mac App Store"
url     = "https://..."
note    = "optional"
```

- A package with no key for the current OS is skipped silently.
- Every manager (`brew`, `winget`, `scoop`) has the same shape: a table with a required `id`.
- `brew` also takes `kind`: `"formula"` (CLI tools, the default) or `"cask"` (macOS apps and fonts).
- Taps (third-party repos) go in the `id` as `owner/tap/name`. `brew install` adds the tap automatically.
- `install.nu` must treat a missing `kind` as `formula`. The schema's `default` is only an editor hint.

---

## 5. Schema file

File: `setup/packages.schema.json`.

### Setup

1. Put `#:schema ./packages.schema.json` as the first line of `packages.toml`.
2. You need a TOML language server that reads it. You use tombi, and it flags wrong values.
3. Declare draft-07: `"$schema": "http://json-schema.org/draft-07/schema#"`.
4. Use `definitions` and `#/definitions/...`, not `$defs`. `$defs` is draft 2019-09 and later, and the editor doesn't know it under draft-07.

### Rules per table

1. **Shared ID rule:** define `definitions.packageId` once (non-empty string, no spaces). `$ref` it from the `id` of `brew`, `winget` and `scoop`.
2. **`[[package]]`:** `required: ["name"]`, plus `minProperties: 2`. With `additionalProperties: false`, the only other keys are `brew`, `winget` and `scoop`, so two properties means `name` plus at least one manager.
3. **`[[manual]]`:** `required: ["name", "os", "source"]`. `url` is optional. `os` is an array whose items are an `enum` of `macos` and `windows`.
4. **`[[repo]]`:** `path`, `url` and `ssh` are required.
5. **Every table:** `additionalProperties: false`, so misspelled keys are flagged. Put it inside each `items` object and at the top level. On an array it does nothing.
6. **Each manager table:** `{ id }` with `id` required. `brew` adds `kind`: `{ "enum": ["formula", "cask"], "default": "formula" }`. `winget` adds an optional `args`: `{ "type": "array", "items": { "type": "string" } }`.

### Why it's built this way

- **Same shape for every manager, with `kind` as an enum on `brew`.** Not two booleans (`cask`, `formula`): they are one choice, and both `true` would be a contradiction the schema couldn't catch. The install command and the installed check differ for formula and cask, so `install.nu` reads `kind`.
- **Taps are not a `kind`.** A tap is where a package comes from, and a tap can hold either kind. It goes in the `id` as `owner/tap/name`.
- **`minProperties: 2`, not `anyOf`.** `anyOf` with one `required` branch per manager works, but tombi's error lists every branch ("missing brew, winget, scoop"), which reads as if all are required. `minProperties: 2` gives one short message. (`minProperties: 1` would not work, because `name` counts.)
- **The `2` depends on `name` being the only non-manager key.** If you add another key to `[[package]]`, such as `note`, an entry with `name` and `note` but no manager passes. Raise the number when you add one. Nothing reminds you.

### Open items

None.

### The schema doesn't run at install time

It only helps while you edit. `install.nu` still validates the manifest when it loads it. A missing `name`, an unknown key or an unknown `os` stops the script with a clear error. Otherwise a misspelled key would skip a package silently.

---

## 6. install.nu behavior

### Startup

1. Detect the OS with the existing `nushell/modules/platform/mod.nu`. It exports `is_mac`, `is_windows` and `is_linux`. Don't write a new check.
2. A fresh machine has no nushell config yet, so load the module by a path relative to the script: `use ../nushell/modules/platform`.
3. `use` is resolved when the script is parsed, so the bootstrap must clone the nushell repo before it runs `install.nu`.
4. Clone `~/.config` with `--recurse-submodules` so `topiary` and `rex/rex-types` come along.

### Per package

1. Check whether it's installed:
   - `brew list --formula --full-name` or `brew list --cask --full-name`. Without `--full-name`, a tapped formula shows as `leaf`, not `deepanshumishraa/tap/leaf` (checked on this Mac for formulae).
   - `winget list --id <id> --exact`
   - `scoop list`, only if the manifest has a `scoop` entry. Skip it otherwise, so a PC without scoop still works.
2. If installed, skip. Otherwise install it.
3. Running the script twice must change nothing the second time.
4. With winget, pass `--accept-package-agreements --accept-source-agreements` so it doesn't prompt, then the entry's `args`.
5. If one package fails, keep going.

Scoop: no entry uses it today. If you add an app from a bucket other than `main`, add the bucket first (`scoop bucket add <bucket>`) and write the `id` as `<bucket>/<name>`.

### Visual Studio

winget passes extra arguments to the installer: `--override` replaces its default arguments, `--custom` adds to them.

```toml
[[package]]
name   = "Visual Studio Community"
winget = { id = "Microsoft.VisualStudio.Community", args = ["--override", "--passive --wait --config {repo}\\vs-config\\.vsconfig"] }
```

`install.nu` replaces `{repo}` with the absolute path of `~/.config`. Not tested on the PC yet.

### Output at the end

1. A summary table: name, manager, status (installed / skipped / failed).
2. The `[[manual]]` entries for this OS, as a checklist.

### Flags and subcommands

1. `--dry-run`: print what would run.
2. `--only <name>`: one package.
3. `install.nu diff`: compare what's installed (`brew leaves`, `brew list --cask`, `winget export`) with the manifest, and list anything missing from the manifest. This keeps the manifest up to date.

---

## 7. Package lists and Windows prompt

Mac list checked 2026-12-21. Windows list is from the agent run on the PC. I haven't checked any winget ID from this Mac: for anything that fails, run `winget show --id <id> --exact` on the PC.

- 7A: on both OSes
- 7B: macOS only
- 7C: Windows only, winget (no scoop apps today)
- 7D: manual installs
- 7E: proposed to leave out
- 7F: the Windows agent prompt

### 7A. On both OSes: one `[[package]]` each

**Tools (7)**

| Name | brew `id` | `kind` | winget `id` |
|---|---|---|---|
| CMake | `cmake` | formula | `Kitware.CMake` |
| Git | `git` | formula | `Git.Git` |
| Git Credential Manager | `git-credential-manager` | cask | `Git.GCM` |
| Go | `go` | formula | `GoLang.Go` |
| Nushell | `nushell` | formula | `Nushell.Nushell` |
| Oh My Posh | `jandedobbeleer/oh-my-posh/oh-my-posh` | formula | `JanDeDobbeleer.OhMyPosh` |
| ripgrep | `ripgrep` | formula | `BurntSushi.ripgrep.MSVC` |

**delta (1):** `brew = { id = "git-delta" }` and `winget = { id = "dandavison.delta" }`.

**Apps in winget, manual on the Mac (7).** Each gets a winget-only `[[package]]` (the Mac skips it) and a `[[manual]]` with `os = ["macos"]`.

| Name | winget `id` |
|---|---|
| Chatterino | `ChatterinoTeam.Chatterino` |
| Obsidian | `Obsidian.Obsidian` |
| Proton Pass | `Proton.ProtonPass` |
| Slack | `SlackTechnologies.Slack` |
| Tailscale | `Tailscale.Tailscale` |
| Zen Browser | `Zen-Team.Zen-Browser` |
| Steam | `Valve.Steam` |

### 7B. macOS only (brew)

**Formulae (4):**

```
curl
deepanshumishraa/tap/leaf
mtr
ninja
powershell
```

On Windows, `leaf` is not in winget, so it also gets a `[[manual]]` entry (7D).

**Casks (4):**

```
font-jetbrains-mono-nerd-font
ghostty
openlogi
terminal-browser
```

`leaf-markdown-viewer` was on the earlier list and is no longer installed.

### 7C. Windows only

**winget: dev tools and shells (14)**

```
JFrog.Conan                                  Conan Package Manager
jqlang.jq                                    jq
Microsoft.DotNet.SDK.8                       .NET SDK 8
Microsoft.DotNet.SDK.9                       .NET SDK 9
Microsoft.DotNet.SDK.11                      .NET SDK 11
KirillOsenkov.MSBuildStructuredLogViewer     MSBuild Structured Log Viewer
Microsoft.NuGet                              NuGet CLI
Microsoft.PowerShell                         PowerShell
Rustlang.Rustup                              Rustup
Microsoft.VisualStudio.Community             Visual Studio Community 2026 (needs args, section 6)
Microsoft.WindowsTerminal.Preview            Windows Terminal Preview
BrechtSanders.WinLibs.POSIX.UCRT             WinLibs (POSIX threads, UCRT)
zig.zig                                      Zig
Microsoft.WebDeploy                          Web Deploy 4.0 (?) (see 7E)
```

**winget: CLI tools (5)**

```
rsteube.Carapace      Carapace
sharkdp.fd            fd
junegunn.fzf          fzf
pnpm.pnpm             pnpm
ajeetdsouza.zoxide    zoxide
```

**winget: editors and apps (8)**

```
Canva.Affinity            Affinity
Anthropic.Claude          Claude
Voidstar.FilePilot        File Pilot
Notepad++.Notepad++       Notepad++
Microsoft.PowerToys       PowerToys
TaskSlinger.TaskSlinger   TaskSlinger
brianlima.uwphook         UWPHook
ZedIndustries.Zed         Zed
```

**winget: hardware (3)**

```
Logitech.OptionsPlus    Logi Options+
Logitech.GHUB           Logitech G HUB
SteelSeries.GG          SteelSeries GG
```

**winget: game launchers (6)**

```
Blizzard.BattleNet              Battle.net
ElectronicArts.EADesktop        EA app
EpicGames.EpicGamesLauncher     Epic Games Launcher
EpicGames.EpicOnlineServices    Epic Online Services (?) (see 7E)
HypixelStudios.Hytale           Hytale Launcher
Ubisoft.Connect                 Ubisoft Connect
```

### 7D. Manual installs: `[[manual]]` entries

The script prints these as a checklist and installs none of them.

**On both OSes (4):** `os = ["macos", "windows"]`

```
Discord           Discord Inc.
GlobalProtect     Palo Alto Networks
RustDesk          Purslane Tech
Rex               Superlogical, Inc.
```

**macOS, winget on Windows (7):** the apps in the second table of 7A, `os = ["macos"]`.

**macOS only (5):** `os = ["macos"]`

```
FileOS
Karabiner-Elements
Shoji
Windows App
Xcode
```

`Shoji` is new since the first list. It isn't a brew cask here.

**Windows only, dev and system tools (9):** `os = ["windows"]`

```
Composer                                   getcomposer.org
Neovim 0.13.0                              neovim.io
NVM for Windows 1.1.12                     Ecor Ventures LLC
Qt 4.11.0                                  The Qt Company Ltd
WezTerm 20251025                           Wez Furlong
Windows SDK 10.0.22621 and 10.0.26100      Microsoft (?) (see 7E)
Windows SDK AddOn                          Microsoft (?) (see 7E)
X64 and X86 Debuggers And Tools            Microsoft (?) (see 7E)
IIS 10.0 Express                           Microsoft (?) (see 7E)
```

**Windows only, `leaf` (1):** `os = ["windows"]`

```toml
[[manual]]
name   = "leaf"
os     = ["windows"]
source = "Install script"
url    = "https://leaf.dipxsy.app/docs/install"
note   = "PowerShell: irm https://leaf.dipxsy.app/install.ps1 | iex"
```

**Windows only, apps and utilities (4):**

```
EmulationStation         no publisher listed
Representative Console   BeyondTrust, work remote support (?)
Samsung Magician         Samsung Electronics
Wallpaper Engine         Wallpaper Engine Team
```

**Windows only, hardware and launchers (4):**

```
AMD Chipset Software     AMD (?)
NVIDIA App               NVIDIA (?)
Jagex Launcher           Jagex Ltd
Riot Client              Riot Games
```

### 7E. Proposed to leave out (you confirm)

These are my guesses. They stay listed until you decide.

1. Windows SDK, SDK AddOn, Debuggers, IIS Express, Web Deploy: they look like Visual Studio workload parts.
2. Epic Online Services: it looks like part of the Epic launcher.

Keep the launchers themselves.

Games are left out. The launchers download them again.

**Already left out by the agent:** Edge, App Installer, DirectX, .NET Native Runtime, VC++ redistributables, VCLibs, UI.Xaml, WindowsAppRuntime, Desktop Runtime 6, OLE DB Driver, CLR Types, GameInput, PhysX, NVIDIA drivers, FrameView SDK, Visual Studio components (Installer, Tools for Applications, vs_CoreEditorFonts, the bundled .NET SDK), Logi Download Assistant and Plugin Service, Denuvo Anti-Cheat, Mozilla Maintenance Service, Xbox Service, Microsoft Update Health Tools, Application Compatibility Fix Database.

### 7F. Windows: prompt for an agent on the PC

Already run once. Keep it for the next time you refresh the list.

> Read-only task: list what is installed on this Windows PC so I can write a reinstall manifest.
> Don't install, uninstall or change anything.
> 1. Run `winget export -o $env:TEMP\winget-pkgs.json --include-versions` and
>    `winget list --source winget`. List each package as `name`, winget ID.
>    Leave out drivers, runtimes and redistributables (VC++ redist, .NET runtimes, WebView2)
>    and anything the OS installed (Microsoft Store system apps, Edge).
> 2. If scoop is installed, run `scoop export` and list each app as `name`, scoop name, bucket.
> 3. List the programs that neither winget nor scoop manages: read the uninstall registry keys
>    (`HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*`, the `WOW6432Node` one and
>    the `HKCU` one), then drop anything already in steps 1-2 and the same system items.
>    For each, give name and publisher.
> 4. Answer as three lists: winget packages, scoop apps, manual programs. Mark anything you
>    aren't sure belongs on the list with (?).

---

## 8. Docs to read

1. Nushell book, "Scripts": `def main`, and subcommands such as `def "main diff"`. Also `nu --help`.
2. Nushell `open` for reading TOML.
3. Nushell `complete` for capturing exit codes from external commands.
4. `winget install --help` and `winget list --help`.
5. `brew help bundle` (for comparison only).

---

## 9. Verification

You run these. I check them during review.

1. `nu-check setup/install.nu`: it parses.
2. `nu setup/install.nu --dry-run` on this Mac: every package shows as already installed.
3. `nu setup/install.nu`: nothing installs, and the summary table and manual checklist print.
4. `nu setup/install.nu diff` on this Mac: reports nothing missing.
5. On Windows: `--dry-run`, then a real run.
