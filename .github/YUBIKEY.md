# YubiKey + GnuPG + SSH + Pinentry

How these dotfiles use a YubiKey for GPG and SSH, what has to be done once per
machine, and how to debug it. Meant to work on Linux (any desktop or none) and
macOS.

## The SSH key: login and signing

One key on the YubiKey's FIDO2 part logs in over SSH and signs git tags and
commits. It is made on the YubiKey and cannot be copied off it, and every
login and every signature asks for the FIDO2 PIN and a touch; nothing
caches either.

### Once per YubiKey

Set a FIDO2 PIN if the key has none (`ykman fido access change-pin`), then
make the key on it. The key's credential stays on the YubiKey (`resident`),
so any machine can fetch it later:

```sh
ssh-keygen -t ed25519-sk -O resident -O verify-required \
  -C "yubikey-1" -f ~/.ssh/id_ed25519_sk
```

Then register the public key,
`~/.ssh/id_ed25519_sk.pub`, everywhere it is used, which is also the list
to go through when a key is lost or replaced:

| Where | As |
|---|---|
| GitHub, Settings, SSH and GPG keys | Once as an authentication key, once as a signing key |
| Codeberg, Settings, SSH / GPG keys | An SSH key, verified as Codeberg asks |
| Servers I log in to | A line in `~/.ssh/authorized_keys`, starting `verify-required ` so the server demands the PIN too |
| `~/.config/git/allowed_signers`, tracked | `git@paroxp.dev namespaces="git" <the .pub line>` |

Do this while the old way of logging in still works.

### On each machine

The files in `~/.ssh` only point at the key on the YubiKey; without the
YubiKey they are useless, so fetching them again is harmless:

```sh
cd ~/.ssh && ssh-keygen -K   # PIN and touch; writes id_ed25519_sk_rk(.pub)
mv id_ed25519_sk_rk id_ed25519_sk && mv id_ed25519_sk_rk.pub id_ed25519_sk.pub
```

ssh tries `~/.ssh/id_ed25519_sk` by itself, and git signs with it
(`user.signingKey`). A machine without it can still commit, but a tag fails
until it has the key or sets `tag.gpgSign false` in its
`~/.config/git/config.local`.

### A backup YubiKey, and losing or retiring one

A key cannot be copied, so a backup is a second YubiKey with a key of its
own, made and registered the same way (`yubikey-2`), its line added to
`allowed_signers`. Either then works everywhere. To use the other one on a
machine, fetch its files there as above.

When a key is worn out or replaced, remove its public key from each place
in the table, except `allowed_signers`: there, add `valid-before="YYYYMMDD"`
after `namespaces="git",` so what it signed before that day stays valid. A
lost key is treated as stolen unless it is known destroyed: delete its line
instead, as whoever has it could sign with an earlier date. A `Good`
signature from git means a key in this file made it, nothing more; GitHub
and Codeberg check against the keys on the account instead. To confirm when it first
happens: whether GitHub and Codeberg keep older signatures verified after
the key is removed from the account.

### Checking

```sh
ssh -T git@github.com                     # PIN, touch, then a greeting
git tag -m test test && git tag -v test   # signs, then: Good "git" signature
git tag -d test
```

## 1. How the pieces fit

```
ssh ──(SSH_AUTH_SOCK)──► gpg-agent ──► scdaemon ──(CCID/USB)──► YubiKey
gpg ──(S.gpg-agent)────►     │
                             └──► pinentry  (asks for the card PIN)
```

- `gpg-agent` is one long-lived process shared by every TTY, terminal window
  and graphical session. On systemd machines it is socket-activated; elsewhere
  the first `gpg` or `gpg-connect-agent` call starts it.
- Keys live on the card; `~/.gnupg/private-keys-v1.d/*.key` are only stubs.
  - `0xC4CE726F8465B7FC` [SC], `0xB712A87560A48C53` [E], `0x10B9CC9B00B9679E` [A, used for SSH]
- **The card caches the PIN, not the agent.** Once verified, the card stays
  unlocked until it is unplugged or scdaemon is reset. `default-cache-ttl` /
  `max-cache-ttl` do not apply to card PINs.

Because one agent serves many terminals, it has to be told *where* to show the
pinentry for each request:

- `gpg` tells it every time (it sends its own `GPG_TTY`, `WAYLAND_DISPLAY`, ...).
- `ssh` **cannot**; the ssh-agent protocol has no field for it. For SSH requests
  the agent uses its "startup TTY": whatever the last
  `gpg-connect-agent updatestartuptty /bye` gave it. The zsh `preexec` hook and
  the `Match exec` line in `~/.ssh/config` exist to keep that current.

Two rules that follow from this, and were the cause of past flakiness:

- Never export `GPG_TTY` from a non-interactive shell. `tty` prints
  `not a tty` there, and a desktop session will happily import that into the
  environment the agent starts with.
- Only one thing may provide `SSH_AUTH_SOCK` (see section 3).

## 2. How `pinentry-auto` decides

`gpg-agent.conf` points at `~/.local/bin/pinentry-auto`, which picks a pinentry
per request. In order:

1. `PINENTRY_USER_DATA=tty` or `=gui` in the requesting shell: obey it. The
   shells set `tty` automatically when logged in over SSH.
2. macOS: GUI (`pinentry-mac`).
3. Request typed on a kernel console (`GPG_TTY=/dev/ttyN`) and the session is
   not `wayland`/`x11`: terminal pinentry, even if the agent still remembers a
   display from another session.
4. A Wayland socket exists or `DISPLAY` is set: GUI.
5. Otherwise: terminal pinentry.

"GUI" is first whatever this machine's `~/.gnupg/pinentry-auto.local`
picks, if there is one (see [A machine's own
pinentry](#a-machines-own-pinentry)). Otherwise it is the first of these
that is installed:
`pinentry-mac`, `pinentry-x11`
(Debian's alternative for the preferred GUI one), `pinentry-gnome3`,
`pinentry-qt`, `pinentry-qt5`, `pinentry-gtk-2`, `pinentry-gtk2`,
`pinentry-gtk`, `pinentry-fltk`. "Terminal" is `pinentry-curses`, then
`pinentry-tty`, then plain `pinentry`. With no GUI pinentry installed it falls
back to the terminal one.

Known limits:

- tmux/screen on a console while a graphical session is also running looks like
  a graphical terminal. `export PINENTRY_USER_DATA=tty` in that shell.
- Rule 4 only checks that the Wayland socket *file* exists; a crashed
  compositor can leave one behind.
- `pinentry-gnome3` needs the GCR prompter over D-Bus. Fine under GNOME, not
  guaranteed under other compositors. If no dialog appears, install
  `pinentry-qt` or `pinentry-gtk2` and, on Debian, select it with
  `sudo update-alternatives --config pinentry-x11`.
- To prefer a different GUI pinentry on one machine, use
  `pinentry-auto.local` rather than reordering the tracked `gui=` list.
- gpg-agent 2.4 expands `~` in `pinentry-program`. If an older GnuPG does not,
  use the absolute path in that machine's `gpg-agent.conf`.

## 3. Per-machine setup (not in the dotfiles)

### Linux with systemd

Several user units each set `SSH_AUTH_SOCK` when they start, and the last one
wins. Mask everything except gpg-agent (skip units that do not exist):

```sh
systemctl --user mask --now ssh-agent.socket ssh-agent.service \
                            gcr-ssh-agent.socket gcr-ssh-agent.service
socket=$(gpgconf --list-dirs agent-ssh-socket) &&
  systemctl --user set-environment SSH_AUTH_SOCK="$socket"
gpgconf --kill all
```

Undo with `systemctl --user unmask <units>`.

### macOS

`brew install gnupg pinentry-mac ykman`. Nothing to mask. Shells are covered by
the dotfiles; graphical apps keep using the launchd ssh-agent.

### Any new machine

1. Install GnuPG, scdaemon, a terminal pinentry, and a GUI pinentry if there is
   a desktop. Debian/Ubuntu:
   `sudo apt install gnupg scdaemon pinentry-curses yubikey-manager` plus
   `pinentry-gnome3` or `pinentry-qt`.
2. Check out the dotfiles; make sure `~/.local/bin/pinentry-auto` is executable.
3. Import the public key: `gpg --recv-keys 0xC4CE726F8465B7FC` (or
   `gpg --card-edit` → `fetch` if the URL is set on the card).
4. Plug in the key and run `gpg --card-status` to create the key stubs.
5. `gpg --edit-key 0xC4CE726F8465B7FC` → `trust` → `5`.
6. Do the platform steps above, open a new shell, then verify.

### A machine's own pinentry

`~/.gnupg/pinentry-auto.local` lets one machine choose its GUI pinentry
without changing the tracked script: to prefer one that is not first in the
list, or to use a desktop's own pinentry while that desktop is running. It
is kept out of the dotfiles repository by `~/.gitignore`.

`pinentry-auto` sources it with `.` only when the request wants a GUI, after
the rules above, before the `gui=` list. What it may do:

- `exec "$prog" "$@"` to hand the request to that pinentry. `"$@"` is what
  gpg-agent passed; pass it on unchanged.
- Return (reach its end, or `return`) to fall through to the `gui=` list.
- Nothing else: it must not `exit`, read standard input (that is the
  request), print to standard output (that is the reply), or set `gui`,
  `tty` or the arguments.

Prefer `pinentry-qt` on this machine:

```sh
if command -v pinentry-qt >/dev/null 2>&1; then
  exec pinentry-qt "$@"
fi
```

Use a desktop's own pinentry only while its prompt service runs, checking
for the process as well as its socket, as a crash can leave the socket
behind (`my-desktop-ask` and the path are examples):

```sh
runtime=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
if [ -S "$runtime/my-desktop-ask" ] &&
  pgrep -u "$(id -u)" -x my-desktop-ask >/dev/null 2>&1 &&
  [ -x /usr/libexec/my-desktop/pinentry ]; then
  exec /usr/libexec/my-desktop/pinentry "$@"
fi
```

A pinentry that is `exec`ed cannot hand back to another: if it fails, GnuPG
reports the failure. `PINENTRY_USER_DATA=tty` in the requesting shell skips
the file, as it skips every GUI.

Install it with the right mode, then check its syntax and which pinentry
answers (`GETINFO flavor` names it: `qt`, `gtk2`, `curses`, ...):

```sh
install -m 600 my-pinentry.sh ~/.gnupg/pinentry-auto.local
sh -n ~/.gnupg/pinentry-auto.local
# With ShellCheck installed, lint the actual machine's hook too
shellcheck -s sh ~/.gnupg/pinentry-auto.local
printf 'GETINFO flavor\nBYE\n' | PINENTRY_USER_DATA=gui ~/.local/bin/pinentry-auto
```

It is run as code with access to the PIN, so it is used only if it is a
regular file, not a link, and both it and `~/.gnupg` (or `$GNUPGHOME`) are
yours and writable by no one else. Otherwise it is ignored, and the check
above prints `pinentry-auto: ignoring ...` on stderr; `chmod 600` the file
and `chmod 700 ~/.gnupg`. A syntax error in it stops every GUI request until
it is fixed; `sh -n` catches one before it does.

## 4. Verifying

```sh
echo $SSH_AUTH_SOCK                # .../S.gpg-agent.ssh
echo $GPG_TTY                      # /dev/ttyN, /dev/pts/N or /dev/ttysNNN
gpg --card-status                  # card visible
ssh-add -L                         # shows "... cardno:..." key
gpg-connect-agent 'scd reset' /bye # lock the card again
ssh -T git@codeberg.org            # pinentry must appear in THIS terminal
```

Repeat the last two lines from a second console, and from a terminal inside a
graphical session (should get a dialog there). On systemd machines,
`systemctl --user show-environment | grep -E 'SSH_AUTH_SOCK|GPG_TTY'` should
show one `SSH_AUTH_SOCK` line pointing at gpg-agent and no `GPG_TTY` line. If
`GPG_TTY` is there, `systemctl --user unset-environment GPG_TTY` and find what
exports it from a non-interactive shell.

## 5. Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `sign_and_send_pubkey: signing failed ... agent refused operation` | Pinentry could not be shown | `gpg-connect-agent updatestartuptty /bye`, then retry. Check `echo $GPG_TTY`. |
| Agent log: `Inappropriate ioctl for device <Pinentry>` | Agent's TTY is wrong or stale | Same as above. |
| Pinentry appears in another terminal or console | Startup TTY points elsewhere | Same as above. |
| Only works after `gpg --card-edit` → `verify` | Same: gpg can show the pinentry, ssh cannot | Same as above. |
| GUI dialog wanted but got curses, or the reverse | `pinentry-auto` guessed wrong | `export PINENTRY_USER_DATA=gui` (or `tty`) in that shell. See section 2. |
| `ssh-add -L`: `The agent has no identities` | Card missing, or wrong agent | Check `gpg --card-status` and `echo $SSH_AUTH_SOCK`. |
| `gpg: selecting card failed: No such device` | Card unplugged, or `pcscd` holds it (after `ykman`, `yubico-piv-tool`) | Replug, or `sudo systemctl stop pcscd; gpgconf --kill scdaemon`. |
| `ykman` cannot connect to the card | scdaemon holds the USB device | `gpgconf --kill scdaemon`, run `ykman`, carry on (scdaemon restarts on demand). |
| Unexpected repeat PIN prompts | Something switched applet on the key (PIV, OTP tools) | Expected after `ykman`; `scdaemon.conf` disables PIV probing by GnuPG itself. |
| Card wedged after suspend or replug | scdaemon lost the device | `gpgconf --kill scdaemon` or `gpg-connect-agent 'scd reset' /bye`. |
| `gpg: signing failed: No secret key` with a different YubiKey | Stubs point at the other card's serial | `gpg-connect-agent 'scd serialno' 'learn --force' /bye` |
| No prompt and it just hangs | Key has a touch policy and is waiting | Touch the key. |

Useful commands (the `journalctl`/`systemctl` ones are systemd only):

```sh
journalctl --user -u gpg-agent -f                       # agent + scdaemon log
gpg-connect-agent 'getinfo std_startup_env' /bye        # where SSH pinentries go
gpg-connect-agent 'scd getinfo reader_list' /bye        # readers scdaemon sees
gpgconf --kill all                                      # restart everything
printf 'GETINFO flavor\nBYE\n' | pinentry-auto          # identify the backend without a PIN
systemctl --user list-units '*ssh*' '*gpg*' '*gcr*'     # who is running
```

A direct PIN request prints the answer to standard output. Use the flavour
check above to identify the backend. Do real authentication yourself, away
from terminal recordings and agent sessions.

For a detailed scdaemon trace, create a private directory with `mktemp -d`
and use the absolute path it prints in place of `/private/directory` below.
Temporarily add these lines to `scdaemon.conf`.

```
log-file /private/directory/scdaemon.log
debug-level guru
```

The log includes raw card traffic (APDUs). Keep it out of commits and chat.
Remove the two settings, restart scdaemon and delete the private trace when
finished.
