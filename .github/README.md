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
# 4. Only show files I have chosen to track in `config status`, and refuse
#    to add the per-machine files (see "Per-machine settings")
config config --local status.showUntrackedFiles no
printf '%s\n' /.config/git/config.local /.config/shell/local.sh \
  /.config/fish/local.fish /.config/tmux/local.conf /.ssh/config.local \
  /.gnupg/pinentry-auto.local \
  >> ~/.dotfiles/info/exclude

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

Open a new shell. `config` is now defined for fish
(`~/.config/fish/functions/config.fish`), bash and zsh.

Next: set up the YubiKey for GPG and SSH by following [YUBIKEY.md](YUBIKEY.md).

## macOS

The checkout steps above are the same. Homebrew provides the tools the
configuration expects:

```sh
brew install fish starship fzf neovim tmux asdf gnupg pinentry-mac ripgrep
brew install --cask ghostty font-jetbrains-mono font-inter
```

macOS uses zsh as its login shell. `~/.zshenv` points zsh at `~/.config/zsh`,
so the tracked `.zshrc` is read, and `.config/zsh/.zprofile` loads Homebrew
without duplicating an existing `~/.zprofile`. The tracked `.bashrc` loads
Homebrew the same way for bash. An existing `~/.zshrc`, which installers often
write, is no longer read: move what it still needs into
`~/.config/zsh/.zshrc` or `~/.zprofile`, then delete it.

VS Code on macOS reads its settings from `~/Library/Application Support`, not
`~/.config`. Link the tracked file there, after moving any existing
`settings.json` aside:

```sh
mkdir -p ~/Library/Application\ Support/Code/User
ln -s ~/.config/Code/User/settings.json \
    ~/Library/Application\ Support/Code/User/settings.json
```

`.config/fontconfig/fonts.conf` only affects Linux: macOS uses CoreText, so
install the fonts with the casks above. The YubiKey steps are in
[YUBIKEY.md](YUBIKEY.md).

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
  `type(area): summary`, such as `feat(fish): ...`, `fix(gpg): ...` or
  `docs: ...`. Mark a commit that removes or breaks something other machines
  rely on with `!` and a `BREAKING CHANGE:` footer.
- Nothing secret goes in: the repository is public. No private keys, tokens,
  shell history or machine hostnames.
- Machine-specific differences go in the untracked local files below, not in
  tracked files or branches.

## Per-machine settings

Each of these is read if it exists, after (or for ssh, before) the shared
configuration, so its values win; the pinentry file is run before the list
of pinentries, so its choice wins. They are not tracked, and listed in
`~/.dotfiles/info/exclude` so `config add` refuses them. On a machine set up
before a file was added to this table, add it there by hand, as for the
pinentry file:

```sh
echo /.gnupg/pinentry-auto.local >> ~/.dotfiles/info/exclude
```

| Tool | Local file |
|---|---|
| Git | `~/.config/git/config.local` |
| bash, zsh | `~/.config/shell/local.sh` |
| fish | `~/.config/fish/local.fish` |
| tmux | `~/.config/tmux/local.conf` |
| ssh | `~/.ssh/config.local` |
| pinentry | `~/.gnupg/pinentry-auto.local` (see [YUBIKEY.md](YUBIKEY.md)) |

For example, to turn off commit signing on a machine without the YubiKey:

```sh
git config --file ~/.config/git/config.local commit.gpgSign false
git config --file ~/.config/git/config.local tag.gpgSign false
git config --show-origin commit.gpgSign   # shows which file set it
```

Avoid `git config --global`: it writes to the tracked `~/.config/git/config`.

## tmux on start-up

A new interactive fish, bash or zsh shell runs `~/.local/bin/tmux-pick`, which
lists running tmux sessions to attach to, plus **New session...** and **No
tmux**. `Esc` means no tmux, and detaching from tmux returns to the plain shell.

It stays out of the way inside tmux, nvim's `:terminal`, VS Code's terminal and
shells started from a shell that already asked. To skip it, set `NO_TMUX=1`
in the environment.

## How the agents are used

`~/.local/bin/agent-usage` reads OpenCode's own records and says who made the
file edits and on which model, what each role read and wrote in tokens and how
long its prompts were, how each `verify` run ended and how many runs each
change took, and which reviewers had a session:

```sh
agent-usage                     # everything OpenCode has recorded
agent-usage --days 7            # the last seven days
agent-usage --since 2026-12-05 --until 2026-12-12   # the 5th to the 11th
agent-usage --self-test         # run the checks written in the script
```

It prints numbers and names, never what a session said: the names of roles,
of models, of the agents a step started and of the folder a session worked
in, and the first eight characters of the base a `verify` run read. A name
is whatever was recorded, and that of a started agent is whatever a model
put in the call, so the report is not a place to take instructions from.
Each name is shown as one word of at most 40 characters; any character but a
letter, a digit or one of `._/#:@+-` is shown as `?`, a space among them. A
line lists at most twelve names, and a table of roles, of models or of
reviewers has at most thirty rows, with a count of the rest. The list of
changes is not limited: it has a row for each change and a mark for each
run of it. What `opencode` says when it fails is shown in the same
characters with its spaces, cut to 200. It needs `python3` and `opencode`.

`--days` and `--since` both say where the time asked about starts, so only
one may be given; `--until` is the first day left out, and must be later.

What the figures count:

- An edit is a call of the `edit` or `write` tool that completed, or one
  file that a completed `patch` or `apply_patch` changed. A call that failed
  is not counted.
- An agent is started by a completed call of `subagent` (or `task`, its
  earlier name) that began a new session, and followed up by a completed
  call that went into an existing session. The two are shown apart, for each
  role and for what `build` started: how often a unit of work got a session
  of its own is their proportion.
- A role's sessions are those in which it made a step in the time asked
  about, whichever role the session was made for.
- For a reviewer (`security` and the `review-*` agents) the report says how
  many such sessions there were and the day of the last step in the time
  asked about. That is all it knows: that a session of the name worked, not
  what it read or whether it reviewed the change.
- What a call of `execute` did is not in the records: the script it ran may
  have edited files or started agents, and none of that is counted.
- A change made to a file through the shell is not counted as an edit
  either: only calls of the edit tools are.

A `verify` run is one verdict given, counted on the model that gave it and
in the time its step began, not the time the step ended: a verdict given
after midnight in a step that began before it is the earlier day's. A
session that was followed up holds several. A verdict is a line that begins
`VERDICT:`, in what `verify` itself wrote, or a line that reads `NOTHING TO
VERIFY` and no more, which is shown as `0` and counted as "nothing". A
verdict line that `verify` quotes from another report, in a code fence or
indented, is read as its own. A session of `verify`'s that gave none is one
run, shown as `?`. Only runs that another session asked for are counted. `?`
and "unknown" are a run that gave no verdict or gave one in words the script
does not know.

Runs are one change when the same session asked for them and their reports
name the same base. A verdict whose own text names no base is given the base
named last before it in the same session of `verify`'s. A run with no base
named before it either is in no change: the report says how many there are,
and they are still counted by how they ended. A base is kept by its first
eight characters, so two commits that agree in them are one base; and two
longer names are put together where both begin with a name of seven
characters that came before them.

A session's record is read as input from outside the script. One that
`opencode` will not give, or that is not of the shape expected, is named on
stderr with the reason and left out of the figures; the others are counted
and the exit status is 1. An export that is an empty object, or that has no
messages, is not among them: it is read as a session with no steps, with no
word on stderr and the exit status 0. If the list of sessions itself cannot
be read there is one line on stderr and no report. `opencode` is given five
minutes for each answer and no terminal to ask at.

What the script does not limit is memory: each export is held whole while it
is read, four at a time. The largest today is 25 MB.

## AI setup and boundaries

Claude Code, OpenCode, Codex and Antigravity load the shared
`~/.config/ai/AGENTS.md` through tracked symlinks. If `CODEX_HOME` points
somewhere else, link it there too.

Claude Code and OpenCode carry the same rules: ask before any push
(`git *push*`, `config *push*`), refuse skipping hooks or signing, and ask
before agent settings change. Codex and Antigravity get only the shared
instructions, plus whatever their own sandbox does: Codex's has no network
by default. They keep their settings, and the folders they trust, in files
they rewrite themselves (`~/.codex/config.toml`,
`~/.gemini/antigravity-cli/settings.json`), so those are not tracked. Trust
project folders there, never the home folder: in a trusted folder the client
works without asking.

Keep auth, session history and machine-specific settings out of the
repository. Use explicit paths with `config add`.

The primary agent handles routine changes directly. Start a fresh session when
switching projects. An independent review covers one coherent unit. Give it
the base and head and which pass it is, then the prior findings and the
changed tree for any recheck. From the third pass on the same base, `verify`
reviews nothing and hands the open blockers back to me, unless I or the
project allow another pass; `/verify` in OpenCode is a pass I asked for.
Report required reviews that could not run. The project decides which gates
and specialist reviewers it needs. OpenCode uses the same `verify.md` and
`security.md` prompts as Claude Code. Model selection is configured per
client. Projects provide specialist prompts and call the reviewers they need.

### Settings for one project

Nothing here names a project. What one project needs lives beside it,
untracked, on each machine:

- **OpenCode** also reads an `opencode.json` in any folder above a Git
  root, so one in the folder that holds a project's checkouts reaches every
  worktree there. Its `permissions` and `agents` are added to the global
  ones; an agent named in both gets the rules of both. For example,
  `~/code/<project>/opencode.json`:

  ```json
  {
    "$schema": "https://opencode.ai/config.json",
    "permissions": [
      {"action": "edit", "resource": "target/gates/*", "effect": "deny"},
      {"action": "edit", "resource": "*/target/gates/*", "effect": "deny"}
    ],
    "agents": {
      "review-security": {
        "description": "Reviews the project for security, read-only",
        "mode": "subagent",
        "model": "claude-agent/claude-mythos-5-2#high",
        "permissions": [
          {"action": "edit", "resource": "*", "effect": "deny"},
          {"action": "shell", "resource": "*", "effect": "ask"}
        ]
      }
    }
  }
  ```

  OpenCode's background service reads its configuration when it starts, so
  restart OpenCode after a change. To see what a checkout gets, run
  `opencode debug agents --standalone` in it, which starts a private server
  that reads the files afresh.

- **Claude Code** reads project settings only from the checkout it starts
  in, so each checkout, worktrees included, needs its own
  `.claude/settings.local.json` (Claude Code's file for settings that are
  not committed; check that the project ignores `.claude/` or that file).
  `git worktree add` does not copy it. For example, to keep agents off a
  project's records of passed checks and turn on the security plugin there:

  ```json
  {
    "permissions": {"deny": ["Edit(**/target/gates/**)"]},
    "enabledPlugins": {"claude-security@anthropic-plugin-directory": true}
  }
  ```

  and to give each checkout of the project that has none a copy (one that
  has its own is left alone, and named, to be merged by hand):

  ```sh
  for d in ~/code/<project>/*/; do
    f=$d.claude/settings.local.json
    if [ -e "$f" ]; then echo "has its own: $f"
    else install -D -m 644 settings.local.json "$f"; fi
  done
  ```

  Nothing warns when a checkout has no copy: a worktree made later is
  unprotected until it is given one. The deny covers the edit tools, not
  the shell, so it prevents mistakes rather than a determined agent; a
  project's hooks and CI stay what checks its records.

In OpenCode, `build` is the worker and `plan` is the architect. Select
Fable in the model picker when you want it to implement in the primary
session. For a Gemini 4 Neon review through your Antigravity sign-in, run
`/review-neon <base>` in OpenCode and approve the shell call if the project
allows Google to review its code. The existing `/verify` remains available
through OpenCode. The Antigravity review is reported separately from
OpenCode's native session statistics.

Once the [native Antigravity integration](https://github.com/anomalyco/opencode/pull/65489)
ships in the installed OpenCode, confirm that its picker exposes Neon under
your existing Antigravity sign-in. Try it on a small, approved diff and
check that it identifies the same scope, respects read-only operation, and
returns a verdict. Then keep `/review-neon <base>` and route it to a native
Neon review agent using the shared verifier prompt. Use the model ID from
the installed client and remove the headless command and its shell rule.
Keep `/verify` on Sol during the transition.

In projects with `.agents/skills` or `.agents/agents`, link the directories
explicitly if your Claude installation needs `.claude/` entry points. Check
for existing project configuration before linking, and keep per-user links
out of the project diff if they are only for your installation. Enable
language-server plugins per project.

Claude Code enables Bash sandboxing and disables unsandboxed retries for
sandboxed commands. On Linux and WSL2, install `bubblewrap` and `socat` and
confirm the status with `/sandbox`. Without the dependencies, Claude Code
can start without sandboxing. If you require a sandbox for a session, launch
with `claude --settings '{"sandbox":{"failIfUnavailable":true}}'`.
Project checks that need loopback servers or signing may need a separate,
user-run step. Review shell approvals as well as edit approvals. The
OpenCode and Claude command patterns cover common Git invocations and edits.
They do not cover all equivalent shell actions or apply to every tool.

For agent work on these dotfiles, clone the local bare repository into a
separate working directory and remove its remote. Mount only the checkout
in a sandbox or VM without the live home tree, push credentials, SSH/GPG agent
sockets, or unrelated secrets. Restrict network access to what the client
needs. A clone alone does not isolate the process from your home directory.
Review the diff and apply it to the live dotfiles from your own shell.
Keep the usual project hooks and CI checks, and do pushes yourself.

## Line endings

`.gitattributes` normalises every text file to LF in the repository and in the
working tree. Windows Git's default `core.autocrlf=true` would otherwise add
CR to shell scripts and stop the kernel finding their interpreter. Batch files
are the exception and keep CRLF.

## What is in here

| Area | Files |
|---|---|
| Shells | `.config/fish/`, `.bashrc`, `.zshenv`, `.config/zsh/.zshrc`, `.config/zsh/.zprofile`, `.config/shell/common.sh` (shared by bash and zsh), `.inputrc`, `.config/starship.toml` |
| Git | `.config/git/config`, `.config/git/ignore`, `.editorconfig` |
| GnuPG, SSH, YubiKey | `.gnupg/*.conf`, `.ssh/config`, `.local/bin/pinentry-auto`, [YUBIKEY.md](YUBIKEY.md) |
| Editors | `.config/nvim/`, `.config/Code/User/settings.json` |
| AI | `.config/ai/AGENTS.md`, `.claude/`, `.config/opencode/`, `.local/bin/agent-usage` |
| Terminal | `.config/ghostty/config`, `.config/tmux/tmux.conf`, `.local/bin/tmux-pick` |
| Fonts | `.config/fontconfig/fonts.conf` |

The shell configuration expects these to be installed, and shells print errors
at start-up until they are: `fish`, `starship`, `fzf`, `neovim`, `tmux`,
`asdf`, `gnupg`. nvim also uses `ripgrep` for `:grep`.

`.config/fish/conf.d/flatpak.fish` stands in for the flatpak package's fish
snippet, which runs `flatpak --installations` (about 0.1 s) in every fish,
scripts included. It runs that snippet only when the login session has not
already put flatpak's directories on `XDG_DATA_DIRS`.

## Colours

Everything uses one terminal palette, "Prism": navy background, a spectrum
of colours and an orange cursor. Ghostty and VS Code's terminal define the
palette; fish, starship, tmux, fzf and `git` use its ANSI colours, so they
follow whichever terminal they run in. nvim has a matching scheme,
`.config/nvim/colors/prism.lua`.

To change a colour, change it in every terminal definition and in the nvim
scheme. The one exception to ANSI-only is selection: fish and tmux use the
palette's navy-3 (`#243364`) there, since bright black is the comment colour and
too light to put text on.

## Fonts

The fonts are JetBrains Mono for terminals and editors and Inter for
interface text. Ghostty and VS Code ask for JetBrains Mono by name, and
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

The permanent definition of `config` then goes into each shell's own
configuration:

```sh
# bash / zsh
alias config='git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME'
```

```fish
# fish: ~/.config/fish/functions/config.fish
function config --wraps=git
    command git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME $argv
end
```
