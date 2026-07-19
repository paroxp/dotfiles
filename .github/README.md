# dotfiles

My configuration files, tracked in a bare Git repository at `~/.dotfiles` with
`$HOME` as the work tree. Files live where programs expect them. The
`config` command points Git at this repository. The AI instruction files use
relative symlinks to share one source.

The technique is from Atlassian's
[Dotfiles: best way to store in a bare Git repository](https://www.atlassian.com/git/tutorials/dotfiles).

## Install on a new machine

Needs only `git`. The commands work in bash, zsh and sh; run them from `$HOME`.
The steps are the same on Linux and macOS; on macOS, install the tools with
Homebrew first (see [macOS](#macos)).

```sh
cd ~

# 1. Clone as a bare repository (HTTPS, so no key is needed yet)
git clone --bare https://codeberg.org/paroxp/dotfiles.git "$HOME/.dotfiles"

# 2. Temporary helper for this shell (the real one arrives with the checkout)
config() { git --git-dir="$HOME/.dotfiles/" --work-tree="$HOME" "$@"; }

# 3. Check the files out into $HOME
config checkout
```

If step 3 stops with `The following untracked working tree files would be
overwritten by checkout`, the machine already has some of these files (a stock
`.bashrc`, usually). Move them aside and try again:

```sh
config checkout 2>&1 | grep -E '^[[:space:]]+[^[:space:]]' | awk '{print $1}' |
  while read -r f; do
    mkdir -p ".dotfiles-backup/$(dirname "$f")" && mv "$f" ".dotfiles-backup/$f"
  done
config checkout
```

Then finish the set-up:

```sh
# 4. Show only tracked files in `config status`. The checked-out .gitignore
#    separately keeps machine settings, credentials and histories out of Git.
config config --local status.showUntrackedFiles no

# 5. A bare clone has no remote-tracking branch; add it
config config --local remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
config fetch origin
config branch --set-upstream-to=origin/main main

# 6. Push over SSH (YubiKey), keep fetching over HTTPS
config remote set-url --push origin ssh://git@codeberg.org/paroxp/dotfiles.git

# 7. Git keeps only the executable bit, not who may read or write files;
#    ssh and gpg refuse or warn about files others can access
chmod 700 ~/.gnupg ~/.ssh
chmod 600 ~/.ssh/config ~/.gnupg/*.conf
```

On Linux and WSL2, Claude Code needs `bubblewrap` and `socat` for its
sandbox, and does not start without them (see "AI setup and boundaries");
Git uses `git-delta` as its diff pager:

```sh
sudo apt install bubblewrap socat git-delta
```

zsh is the shell to use. For its colours and suggestions as you type, and to
make it the login shell (ending the session afterwards):

```sh
sudo apt install zsh zsh-syntax-highlighting zsh-autosuggestions
chsh -s "$(command -v zsh)"
```

Open a new Bash or zsh shell to use `config`.

If you used Fish with an older checkout, switch shells before updating.
Move any settings you still need from `~/.config/fish/local.fish` to
`~/.config/shell/local.sh` using Bash and zsh syntax. The old local file
and Fish history remain ignored.

Next: make or fetch the SSH key on the YubiKey, which logs in and signs, by
following [YUBIKEY.md](YUBIKEY.md).

## macOS

The checkout steps above are the same. Homebrew provides the tools the
configuration expects:

```sh
brew install starship fzf neovim tmux asdf gnupg pinentry-mac ripgrep \
  git-delta zsh-syntax-highlighting zsh-autosuggestions
brew install --cask ghostty font-jetbrains-mono font-inter
```

macOS uses zsh as its login shell. `~/.zshenv` points zsh at `~/.config/zsh`,
so the tracked `.zshrc` is read, and `.config/zsh/.zprofile` loads Homebrew
without duplicating an existing `~/.zprofile`. The tracked `.bashrc` loads
Homebrew the same way for bash. An existing `~/.zshrc`, which installers often
write, is no longer read: move what it still needs into
`~/.config/zsh/.zshrc` or `~/.zprofile`, then delete it.

`.config/fontconfig/fonts.conf` only affects Linux: macOS uses CoreText, so
install the fonts with the casks above. Ghostty sets
`macos-option-as-alt = left` so Left Option drives `Alt` shortcuts (word
movement, tmux panes) while Right Option stays free for accented characters.
The YubiKey steps are in [YUBIKEY.md](YUBIKEY.md).

## Everyday use

`config` takes any `git` command:

```sh
config status
config diff
config add ~/.config/foo/foo.conf      # start tracking, or stage a change
config commit -m "feat(foo): add config"
config push
config pull
config ls-files                        # everything that is tracked
config rm --cached ~/.config/foo/foo.conf   # stop tracking, keep the file
```

Rules of thumb:

- Always add files by name. `config add .` and `config add -A` would try to add
  the whole home directory.
- Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/):
  `type(area): summary`, such as `feat(zsh): ...`, `fix(gpg): ...` or
  `docs: ...`. Mark a commit that removes or breaks something other machines
  rely on with `!` and a `BREAKING CHANGE:` footer.
- Nothing secret goes in: the repository is public. No private keys, tokens,
  shell history or machine hostnames.
- Machine-specific differences go in the untracked local files below, not in
  tracked files or branches.
- Commits are not signed by default; tags are. Sign a merge, or any commit
  worth vouching for, with `-S` (`git merge -S`, `git commit -S`). A signature
  on a tag or merge covers every commit beneath it, as each commit's hash
  includes its parent's.

## Checking a checkout

From the root of a trusted, isolated checkout run `.local/bin/dotfiles-check`.
It needs Python 3.11 or newer with PyYAML (`python3-yaml` on Debian),
Git, sh, bash, zsh, Neovim, tmux and ShellCheck. The pin checker parses
workflow YAML with PyYAML to distinguish actions from text in scripts.
The checks run offline with a temporary home, mock `gh` and pinentry
programs and synthetic OpenCode records. They cover shell syntax,
ShellCheck, path order, private file exclusions, AI rules and prompt/skill links, editor and
terminal configuration, the shared palette and `agent-usage --self-test`,
plus `betterleaks` when installed. The rule checks are static.
Live client enforcement and hardware need separate checks.

Review the staged paths with `config diff --cached --name-only` before
committing. In a regular checkout, `betterleaks git --staged --redact`
scans the staged changes without printing secret values.

## Per-machine settings

Each of these is read if it exists, after (or for ssh, before) the shared
configuration, so its values win; the pinentry file is run before the list
of pinentries, so its choice wins. The tracked [home .gitignore](../.gitignore)
keeps these files, keys, shell histories and private agent state out of
ordinary adds. Its rules apply to the dotfiles work tree. The rules in
`~/.config/git/ignore` apply to every repository.

On existing machines, preserve any personal `~/.gitignore` before checkout.
Keep machine-only exclusions in `~/.dotfiles/info/exclude`. Older entries
there can stay. Ignore rules cannot protect files already tracked. Check
`config diff --cached --name-only` before committing.

| Tool | Local file | What to ask on a new machine |
|---|---|---|
| Git | `~/.config/git/config.local` | Which email here? Is the YubiKey used here, to sign? Does another `delta` shadow `git-delta`? |
| bash, zsh | `~/.config/shell/local.sh` | Anything only this machine needs on `PATH` or in the environment? |
| tmux | `~/.config/tmux/local.conf` | Anything different here? |
| ssh | `~/.ssh/config.local` | Hosts reached only from here? |
| pinentry | `~/.gnupg/pinentry-auto.local` (see [YUBIKEY.md](YUBIKEY.md)) | A desktop with a pinentry of its own, to use first? |

For example, to turn off tag signing on a machine without the YubiKey:

```sh
git config --file ~/.config/git/config.local tag.gpgSign false
git config --show-origin tag.gpgSign   # shows which file set it
```

Or if another tool named `delta` (such as Zed's `~/.local/bin/delta`) sits
earlier on `PATH` than `git-delta`:

```sh
git config --file ~/.config/git/config.local core.pager /usr/bin/delta
git config --file ~/.config/git/config.local interactive.diffFilter "/usr/bin/delta --color-only"
```

Avoid `git config --global`: it writes to the tracked `~/.config/git/config`.

### Setting a machine up with an agent

After the install steps above, Claude Code can do the rest. Start it in a
new, empty folder, not in `$HOME`: its sandbox then keeps Bash from writing
anywhere else, and its permission rules hold the edit tools. Say:

> Set this machine up from `~/.github/README.md`. Ask me the questions in
> the table under "Per-machine settings", one at a time. Show me each
> answer as the text of its file and write it once I agree; leave a file
> out if I have nothing for it, and where one exists, ask only whether to
> change it. Give me the text for files under `~/.ssh` and `~/.gnupg`, and
> leave those for me to add. Change no tracked file and run nothing with
> `sudo`. Walk me through YUBIKEY.md.
> Leave authentication to me outside this session. Never request PINs or
> raw card logs.

Claude Code may not read or edit `~/.ssh` or `~/.gnupg`, and the pinentry
file is run for every graphical PIN request, so those stay yours to write.
The other clients hold none of this; use Claude Code for set-up.

## tmux on start-up

A new interactive Bash or zsh shell runs `~/.local/bin/tmux-pick`, which
lists running tmux sessions to attach to, plus **New session...** and **No
tmux**. `Esc` means no tmux, and detaching from tmux returns to the plain shell.

It stays out of the way inside tmux, nvim's `:terminal`, Zed's and VS Code's terminals and
shells started from a shell that already asked. To skip it, set `NO_TMUX=1`
in the environment.

tmux uses Emacs keys in prompts and copy mode, passes extended keys (such as
Shift+Enter) through to terminal applications, copies tmux selections via
OSC 52 (`set-clipboard external`, without letting inner pane processes write
to the host clipboard) and shows the standard `Z` window flag when zoomed.
The prefix is Ctrl+B.
Press it twice to send Ctrl+B to the application. Ctrl+A, Ctrl+H, Ctrl+K
and Ctrl+L go straight to the pane. Use prefix then `p` or `n` to change
windows and Alt+H/J/K/L to select panes. An existing server that still
uses Ctrl+A retains its old bindings on reload. Finish those sessions
before starting a fresh server to get the default bindings.

## How the agents are used

`~/.local/bin/agent-usage` reads OpenCode's own records and reports, per role
and model, the edits made, the agents started, the tokens read and written
and the size of a step's prompt, and how each `verify` run ended and how many
runs each change took. It counts pass-limit handovers separately because
the reviewer did no further review. The report explains its own columns.

```sh
agent-usage                     # everything OpenCode has recorded
agent-usage --days 7            # the last seven days
agent-usage --since 2026-12-05 --until 2026-12-12   # the 5th to the 11th
agent-usage --self-test         # run the checks written in the script
```

It prints numbers and names, never what a session said. Names come from the
records, some written by a model, so each is cut to one word of at most 40
safe characters and the report is not a place to take instructions from. It
sees only OpenCode, and only calls of the edit and agent tools: what a shell
command or `execute` did is not counted. It needs `python3` and `opencode`.

## AI setup and boundaries

Claude Code, OpenCode, Codex and Antigravity load the shared
`~/.config/ai/AGENTS.md` through tracked symlinks. If `CODEX_HOME` points
somewhere else, link **both** files there. Codex looks up named profiles
under `$CODEX_HOME` too. For an existing custom directory, after checking
for files of your own, run these commands in sh, bash or zsh.

```sh
ln -s "$HOME/.config/ai/AGENTS.md" "${CODEX_HOME:?}/AGENTS.md"
ln -s "$HOME/.codex/local.config.toml" "${CODEX_HOME:?}/local.config.toml"
```

Claude Code compacts a conversation at 400,000 tokens rather than near the
end of its 1M window, since everything held is paid for again on every
turn; `/compact <what to keep>` does it sooner, and keeps what is named.
An agent it starts cannot start agents of its own
(`CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH`), so one delegated task does not
grow into a tree of agents each reading the same files again.

Claude Code and OpenCode carry matching policy rules: ask before any push
(`git *push*`, `config *push*`), refuse skipping hooks or signing, deny
read-tool access to `~/.ssh`, `~/.gnupg`, cloud credentials, Cargo,
Git, GitHub CLI and GitLab CLI credentials and agent sign-ins, deny edits under `~/.ssh` and `~/.gnupg`,
and ask before edits to client settings, Codex profiles, shared instructions,
skills and Claude reviewer prompts, including copies in isolated dotfiles
checkouts, and to git's settings and list of signing keys. Claude Code also
enforces the private-path and write boundaries in
its OS sandbox for Bash; OpenCode has no OS sandbox, so its read/edit rules
guard only its file tools, not `shell`. OpenCode also denies its agents its
own database and service files, which hold its tokens and API password.
`plan`, `explore`, `verify` and `security` get no shell at all. Even so, the
read denials alone don't keep secrets from them: `grep` checks only its
pattern and returns lines from every file under the folder it searches, and
a read rule matches the path as written, so `/proc/self/root/...` misses it.
These agents therefore leave the project only for `~/code`, the Claude Code
scratchpad, `~/.config/ai`, `~/.github`, Cargo's registry, Rust toolchains
and `/usr`, and `plan` also for its plans in `~/.opencode/plan`, which it
may not write as `AGENTS.md` or `CLAUDE.md`. Anywhere else is refused
without asking. Keeping those folders free of credentials is a rule to
follow, not something checked: a `.env` file in `~/code`, or a log with a
token in the scratchpad, becomes readable to them. Start OpenCode in a
project, never in the home folder, which would make all of it the project.
One gap stays open: OpenCode follows a symlink without checking its
target, so a link inside the project, or inside one of those folders, could
point at a key. What these agents read goes to their model's provider and
into their reports. `verify`, which reads untrusted diffs on another lab's
model, has no web access, so it can't send anything elsewhere itself;
`plan`, `explore` and `security` can, by fetching a URL.
Codex and Antigravity get only the shared
instructions, plus whatever their own sandbox does: Codex's has no network
by default. They keep their settings, and the folders they trust, in files
they rewrite themselves (`~/.codex/config.toml`,
`~/.gemini/antigravity-cli/settings.json`), so those are not tracked. Trust
project folders there, never the home folder: in a trusted folder the client
works without asking.

Keep auth, session history and machine-specific settings out of the
repository. Git can store plaintext credentials in `~/.git-credentials`
or `~/.config/git/credentials`. Both default paths are ignored. If you
use a custom store or XDG directory, protect that path separately.
Use explicit paths with `config add`.

All four clients read the [review guide](../.config/ai/REVIEW.md) when
requesting or doing a review. In an isolated environment, supply a trusted
copy alongside the instructions. Give the shell-free security reviewer
the bounded diff as well as the base, head and pass number. Check the diff
for secrets and provider restrictions first.

OpenCode and Claude Code share the reviewer prompts in
`~/.config/ai/agents/`. OpenCode loads `verify.md` and `security.md` from
there. Claude Code's copies in `~/.claude/agents/` add the front matter it
needs, and `dotfiles-check` makes sure the text after it stays the same.
Model selection stays per client. After two passes on one base, outstanding
blockers and serious concerns come back to me for a decision. OpenCode's
`/verify` is an explicit request for another pass.

Reusable [Agent Skills](https://agentskills.io/specification) live in
`~/.config/ai/skills/` (`pull-requests`, `repo-ci`, `dependabot-pr-review`,
adapted under MIT from [`huwd/skills`](https://github.com/huwd/skills)) and
are exposed through relative symlinks at `~/.claude/skills` and
`~/.agents/skills` (read by Codex and OpenCode). Agents load them
automatically when a task matches their description, and both Claude Code
and OpenCode protect `~/.config/ai/` and `~/.agents/` from unasked edits.

### OpenCode roles and models

Each role runs on the first model in its chain that OpenCode can reach.
A model shown in plain text, not as an ID, is not available yet and is
skipped. The Gemini entries wait for OpenCode to reach Google directly.
OpenCode has no automatic failover: when a chain's head becomes
available or a model is withdrawn, `/radar` says so and the assignment
in `opencode.jsonc` changes by hand. `dotfiles-check` requires each
role's model to be the first ID in its chain, and `verify` to be from
another lab than `build`.

| Role | Mode | Chain, first available first | Boundaries |
|---|---|---|---|
| `build` | primary, default | `claude-agent/opus#high` → `claude-agent/fable#medium` → `openai/gpt-6.3-astra#high` | Project read and write, and shell; asks before pushes and agent configuration edits; refuses to skip hooks or signing |
| `plan` | primary or subagent | `openai/gpt-6.3-astra#high` → `claude-agent/fable#high` → Gemini 4 Neon high | Reads and searches the project and folders kept free of credentials (see above) without asking, and uses the web; may also ask you, start `explore` and write Markdown plans in `~/.opencode/plan/`; everything else refused |
| `verify` | subagent and `/verify` | Gemini 4 Neon high → `opencode-go/kimi-k3.1-pro#high` → `openai/gpt-6.3-astra#high` → `claude-agent/fable#high` | Reads and searches the project and folders kept free of credentials (see above) without asking; no web; everything else refused; reviews the diff it is given, and `/verify` supplies the one since the upstream |
| `security` | subagent | `claude-agent/claude-mythos-5-2#high` → Gemini 4 Neon xhigh → `claude-agent/fable#high` → `openai/gpt-6.3-astra#high` | Reads and searches the project and folders kept free of credentials (see above) without asking, and uses the web; everything else refused |
| `explore` | subagent | `claude-agent/haiku#low` → Gemini 4 Hydrogen low → `openai/gpt-6-luna#low` → `opencode-go/deepseek-v4.1-flash#low` | Reads and searches the project and folders kept free of credentials (see above) without asking, and uses the web; everything else refused |

The built-in `general` agent is disabled. The chains are checked
separately, so a fallback can put `verify` in the same lab as `build`;
when you move a role down its chain, choose `verify`'s model from
another lab than the one `build` is on. If only one lab can be reached,
`dotfiles-check` fails on purpose: running `verify` in `build`'s lab is
your decision, recorded by changing that check in the same commit.

### Local commands in Codex

Start in a trusted checkout with `codex --profile local`. The
[local profile](../.codex/local.config.toml) runs project commands without
approval prompts and denies requests for more access. Sandboxed commands
can write to the workspace and temporary directories and can read files
outside the checkout. The workspace's `.git` stays read-only.

Network access is off for sandboxed commands, including scripts, so they
cannot push to a network remote or download dependencies. Cargo needs the
toolchain and dependencies available locally. The profile also disables
web search. Apps and MCP servers have separate permissions.

### Settings for one project

Nothing here names a project. What one project needs lives beside it,
untracked, on each machine:

- **OpenCode** reads an `opencode.json` in any folder above a Git root, so
  one in `~/code/<project>/` reaches every checkout and worktree there. Its
  `permissions` and `agents` are added to the global ones. OpenCode reads
  configuration when its background service starts, so restart it after a
  change; `opencode debug agents --standalone`, run in a checkout, shows
  what that checkout gets.

- **Claude Code** reads project settings only from the checkout it starts
  in, so each checkout, worktrees included, needs its own
  `.claude/settings.local.json` (check that the project ignores it), and
  `git worktree add` does not copy it:
  a worktree made later has none, and nothing warns. It takes the same keys
  as `~/.claude/settings.json` (a project's own denies, plugins, sandbox
  exceptions), which are added to the global ones. To give every checkout
  that has none a copy:

  ```sh
  for d in ~/code/<project>/*/; do
    f=$d.claude/settings.local.json
    if [ -e "$f" ]; then echo "has its own: $f"
    else install -D -m 644 settings.local.json "$f"; fi
  done
  ```

  Where worktrees share one `.git`, list that folder under
  `sandbox.filesystem.allowWrite`, or git cannot write to it from a
  worktree; the sandbox still refuses writes to its hooks and config. A
  project whose checks cannot run in the sandbox at all (they start a
  sandbox of their own, say) can let them out as a last resort, with
  `sandbox.excludedCommands`, for example `["tools/check.sh *"]`: those
  commands, and everything they run, which the agent can change, then run
  unsandboxed, judged only by the permission mode.

In OpenCode, `build` is the worker and `plan` is the architect. Select
Fable in the model picker when you want it to implement in the primary
session. `/verify` runs the reviewer on request. There is no separate
Gemini review: Neon heads the `verify` chain under "OpenCode roles and
models", for when OpenCode can reach it. OpenCode still asks before
running `agy`, which would send code to Google under your Antigravity
sign-in.

In projects with `.agents/skills` or `.agents/agents`, link the directories
explicitly if your Claude installation needs `.claude/` entry points. Check
for existing project configuration before linking, and keep per-user links
out of the project diff if they are only for your installation. Enable
language-server plugins per project.

Claude Code runs Bash in a sandbox. It writes only in the folder it
started in and blocks writes to agent settings and the dotfiles repository.
It restricts reads of private paths including SSH, GnuPG, cloud and agent
credentials. Blocking `~/.config/gh/hosts.yml` can prevent file-backed
GitHub CLI sign-in. Credentials from the environment or an accessible
keyring may still work. Any allowed host can receive data, including
GitHub, Codeberg and crates.io. The Read tool has matching
denials for the sandbox's private paths. Edit rules deny changes under
`~/.ssh` and `~/.gnupg` and ask before editing the other per-machine files
or anything in `~/.config/git`.
Claude Code refuses to start without `bubblewrap` and `socat`; `/sandbox`
shows its state. In the folder it runs in, the sandbox puts placeholder files
where a missing `.bashrc`, `.gitconfig`, `.mcp.json` and the like would be,
which `git add -A` refuses; a project whose scripts run it lists them in its
`.git/info/exclude`. Rules on command text, in either client, catch the
usual forms of a command, not every way to do the same thing.

For agent work on these dotfiles, clone the local bare repository into a
separate working directory and remove its remote. Mount only the checkout
in a sandbox or VM without the live home tree, push credentials, SSH/GPG agent
sockets, or unrelated secrets. Restrict network access to what the client
needs. A clone alone does not isolate the process from your home directory.
Review the diff and apply it to the live dotfiles from your own shell.
Keep the usual project hooks and CI checks, and do pushes yourself.

## Zed

Zed reads `.config/zed/settings.json` on Linux and macOS. The settings turn off
telemetry and edit predictions, which send the code around the cursor to
Zed's servers; Zed's agent panel is separate and keeps working. They set
JetBrains Mono, rulers at 80 and 120 columns, soft wrap, relative line
numbers, saving when focus leaves a file, formatting on save, LF for new
files and the Prism palette for the terminal under One Dark. Formatting on
save rewrites a whole file with the project's formatter or language server,
so turn it off in a project's `.zed/settings.json` if the project isn't
formatted that way.

Zed on Windows reads `%APPDATA%\Zed\settings.json` instead, and writes its
WSL connections (`wsl_connections`) and agent servers (`agent_servers`) into
it, so the tracked file is not linked there. Copy the tracked settings into
it by hand, keeping those two keys, and copy them again after changing the
tracked file. Install JetBrains Mono on Windows too. A project opened in
WSL takes the Windows settings: the WSL side's `~/.config/zed/settings.json`
overrides only server-side settings, such as language server paths.

## Line endings

`.gitattributes` normalises every text file to LF in the repository and in the
working tree. Windows Git's default `core.autocrlf=true` would otherwise add
CR to shell scripts and stop the kernel finding their interpreter. Batch files
are the exception and keep CRLF.

## What is in here

| Area | Files |
|---|---|
| Shells | `.bashrc`, `.zshenv`, `.config/zsh/.zshrc`, `.config/zsh/.zprofile`, `.config/shell/common.sh` (shared by bash and zsh), `.inputrc`, `.config/starship.toml` |
| Git | `.gitignore`, `.config/git/config`, `.config/git/ignore`, `.editorconfig` |
| GnuPG, SSH, YubiKey | `.gnupg/*.conf`, `.ssh/config`, `.local/bin/pinentry-auto`, [YUBIKEY.md](YUBIKEY.md) |
| Editors | `.config/nvim/`, `.config/zed/settings.json` |
| AI | `.config/ai/AGENTS.md`, `.config/ai/REVIEW.md`, `.config/ai/agents/`, `.config/ai/skills/`, `.agents/skills`, `.claude/`, `.codex/`, `.config/opencode/`, `.local/bin/agent-usage` |
| Terminal | `.config/ghostty/config`, `.config/tmux/tmux.conf`, `.local/bin/tmux-pick` |
| Local checks | `.local/bin/dotfiles-check` |
| Fonts | `.config/fontconfig/fonts.conf` |

Bash and zsh start with their own prompts if Starship is missing.
Starship shows directory and Git information without running custom
user or root checks. Install fzf 0.48 or later for shell shortcuts.
The tmux picker works without fzf and skips machines without tmux.

The shared setup uses `neovim`, `asdf` and `gnupg`.
Neovim uses `ripgrep` for `:grep`. Its normal-mode `==` reindents the
current line and `_` moves to the first nonblank character. To insert
a blank line above or below, press `O` or `o` followed by Esc.

Git uses `delta` (`git-delta`)
for syntax-highlighted diffs (`n`/`N` jumps between files;
`git -c delta.side-by-side=true diff` for side-by-side; `git recent-branches`
lists the 15 most recently touched local branches); if another tool named
`delta` sits earlier on `PATH` on a machine, point `core.pager` and
`interactive.diffFilter` at the `git-delta` binary in
`~/.config/git/config.local` (see "Per-machine settings"). `LESS` is set to
`--RAW-CONTROL-CHARS --mouse --wheel-lines=3` in Bash and zsh so
`less`, `man`, `git` and `delta` scroll with the mouse wheel (hold `Shift`
while dragging to select text inside `less`). In zsh, `zsh-syntax-highlighting`
colours commands as you type. With `zsh-autosuggestions`,
Right or End accepts the grey suggestion and Alt+Right accepts one word.
In zsh, Up and Down search history for the prefix you typed. In both Bash
and zsh, Tab cycles through completions and Shift+Tab goes back.
Zsh uses non-modal Emacs editing. Ctrl+Left and Ctrl+Right
move by word like Alt+Left and Alt+Right. Ctrl+A and Ctrl+E jump to the
start and end of the line. Ctrl+K cuts to the end, Ctrl+Y restores the
cut text and Ctrl+L redraws the screen.

Bash and zsh put `~/.local/bin` on `PATH`, ahead of the system's
directories, so the scripts here and tools installed there (pipx, Claude
Code) run by name. asdf's shims come first. At startup each shell puts
these two directories in order once, even if it inherited either one.
Other directories keep their order. Both shells use `.config/shell/common.sh`.
Git ignores your personal `~/.tool-versions` in the dotfiles checkout.
Project `.tool-versions` files can be committed with the project.

## Colours

Everything uses one terminal palette, "Prism": navy background, a spectrum
of colours and an orange cursor. Ghostty and Zed's terminal define the
palette; zsh, starship, tmux, fzf and `git` use its ANSI colours, so they
follow whichever terminal they run in. nvim has a matching scheme,
`.config/nvim/colors/prism.lua`. Zed follows the system's light or dark
mode and applies Prism to the terminal only under One Dark; under One
Light, and for the cursor and selection, it uses the theme's own colours.

To change a colour, change it in every terminal definition and in the nvim
scheme. The one exception to ANSI-only is selection: zsh and tmux use the
palette's navy-3 (`#243364`) there, since bright black is the comment colour and
too light to put text on.

## Fonts

The fonts are JetBrains Mono for terminals and editors and Inter for
interface text. Ghostty and Zed ask for JetBrains Mono by name, and
`.config/fontconfig/fonts.conf` makes them the default `monospace` and
`sans-serif` for every other program. Until they are installed, programs fall
back to the system fonts. On Debian:

```sh
sudo apt install fonts-jetbrains-mono fonts-inter
```

On macOS the casks above install them (`font-jetbrains-mono` and `font-inter`);
fontconfig is not used there.

## Starting from scratch

For reference, this is how such a repository is created in the first place:

```sh
git init --bare "$HOME/.dotfiles"
config() { git --git-dir="$HOME/.dotfiles/" --work-tree="$HOME" "$@"; }
config config --local status.showUntrackedFiles no
config remote add origin ssh://git@codeberg.org/<user>/dotfiles.git
config add ~/.bashrc
config commit -m "feat(bash): add bashrc"
config push -u origin main
```

Bash and zsh share the permanent definition in `~/.config/shell/common.sh`:

```sh
alias config='git --git-dir="$HOME/.dotfiles/" --work-tree="$HOME"'
```
