# Setup script spec

**Status:** spec done, no code written yet.
**Next action (2 min):** create `setup/packages.toml` and paste in the seed lists from section 7.

## Build order

Time estimates are rough.

1. [ ] `setup/packages.toml`: seed it from section 7. About 15 min.
2. [x] `setup/packages.schema.json`: section 5. About 45 min, since you haven't written one before.
3. [ ] `setup/install.nu`: section 6. About 2 to 3 hours.
4. [ ] `setup/bootstrap.sh` and `setup/bootstrap.ps1`: section 2. About 30 min each.
5. [x] Run the Windows agent prompt (section 7) and merge its answer into `packages.toml`. About 20 min.

After step 5: push and tell me. I review, findings only, with `file:line`.

## Sections

1. Goal
2. Files
3. nushell/ and nvim/ repos
4. Manifest format
5. Schema file
6. install.nu behavior
7. Seed data and Windows prompt
8. Docs to read
9. Verification

---

## 1. Goal

After a Mac reset, or on a new Windows PC, one command reinstalls your apps.

- Today nothing records what is installed: 12 brew formulae, 5 casks, about 15 apps installed by hand.
- One shared manifest (`packages.toml`) plus one Nushell script (`install.nu`).
- macOS installs with brew. Windows installs with winget, and falls back to scoop.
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
2. You need a TOML language server that reads it: tombi (nvim `lspconfig`, or VS Code "Even Better TOML"). It isn't installed on the Mac yet.
3. Declare draft-07: `"$schema": "http://json-schema.org/draft-07/schema#"`.
4. Use `definitions` and `#/definitions/...`, not `$defs`. `$defs` is draft 2019-09 and later, and the editor doesn't know it under draft-07.
5. tombi's own schema uses draft-07 and `definitions`.

### Rules per table

1. **Shared ID rule:** define `definitions.packageId` once (non-empty string, no spaces). `$ref` it from the `id` of `brew`, `winget` and `scoop`.
2. **`[[package]]`:** `required: ["name"]`, plus `minProperties: 2`. With `additionalProperties: false`, the only other keys are `brew`, `winget` and `scoop`, so two properties means `name` plus at least one manager.
3. **`[[manual]]`:** `os` is an array whose items are an `enum` of `macos` and `windows`.
4. **`[[repo]]`:** `path`, `url` and `ssh` are required.
5. **Every table:** `additionalProperties: false`, so misspelled keys are flagged. Put it inside each `items` object and at the top level. On an array it does nothing.
6. **Each manager table:** `{ id }` with `id` required. `brew` adds `kind`: `{ "enum": ["formula", "cask"], "default": "formula" }`.

### Why it's built this way

- **Same shape for every manager, with `kind` as an enum on `brew`.** Not two booleans (`cask`, `formula`): they are one choice, and both `true` would be a contradiction the schema couldn't catch. The install command and the installed check differ for formula and cask, so `install.nu` reads `kind`.
- **Taps are not a `kind`.** A tap is where a package comes from, and a tap can hold either kind. It goes in the `id` as `owner/tap/name`.
- **`minProperties: 2`, not `anyOf`.** `anyOf` with one `required` branch per manager works, but tombi's error lists every branch ("missing brew, winget, scoop"), which reads as if all are required. `minProperties: 2` gives one short message. (`minProperties: 1` would not work, because `name` counts.)
- **The `2` depends on `name` being the only non-manager key.** If you add another key to `[[package]]`, such as `note`, an entry with `name` and `note` but no manager passes. Raise the number when you add one. Nothing reminds you.

### Open items

1. **tombi's draft support is unverified.** Test it: write `brew = 5` in `packages.toml` and check that it gets flagged.
2. **Tapped names in the installed check.** `brew list` may show `leaf`, while the `id` is `deepanshumishraa/tap/leaf`. Try `brew list --formula --full-name` before relying on it. Not verified.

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
   - `brew list --formula` or `brew list --cask`
   - `winget list --id <id> --exact`
   - `scoop list`
2. If installed, skip. Otherwise install it.
3. Running the script twice must change nothing the second time.
4. With winget, pass `--accept-package-agreements --accept-source-agreements` so it doesn't prompt.
5. If one package fails, keep going.

### Output at the end

1. A summary table: name, manager, status (installed / skipped / failed).
2. The `[[manual]]` entries for this OS, as a checklist.

### Flags and subcommands

1. `--dry-run`: print what would run.
2. `--only <name>`: one package.
3. `install.nu diff`: compare what's installed (`brew leaves`, `brew list --cask`, `winget export`) with the manifest, and list anything missing from the manifest. This keeps the manifest up to date.

---

## 7. Seed data and Windows prompt

### Mac formulae (12)

```
cmake
curl
deepanshumishraa/tap/leaf
git
git-delta
go
jandedobbeleer/oh-my-posh/oh-my-posh
leaf-markdown-viewer
mtr
ninja
nushell
ripgrep
```

### Mac casks (5)

```
font-jetbrains-mono-nerd-font
ghostty
git-credential-manager
openlogi
terminal-browser
```

### Mac manual apps (15)

These are the apps not installed through brew. You chose "list only": the script prints them as a checklist and installs none of them.

- **Chat:** chatterino, Discord, Slack
- **Network and access:** GlobalProtect, RustDesk, Tailscale, Windows App, Proton Pass
- **Tools:** Karabiner-Elements, Obsidian, Rex, FileOS, Xcode
- **Other:** Steam, Zen

(The groups are only for reading here. In the manifest each is one `[[manual]]` entry.)

### Windows: prompt for an agent on the PC

You give this prompt to an agent on the Windows PC, then merge its answer into the manifest.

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
