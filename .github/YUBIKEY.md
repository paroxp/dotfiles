# YubiKey: SSH and signing

How these dotfiles use a YubiKey: one SSH key on it logs in and signs git
tags and commits. GnuPG is kept only for what it signed and encrypted
before. Last, what to do when a new YubiKey arrives.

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

## A machine the YubiKey cannot reach

WSL cannot see a USB YubiKey unless it is attached with `usbipd-win`. Until
it is, such a machine can keep logging in with a key gpg-agent holds. That
key is a file on the machine, weaker than one on the YubiKey: keep it
registered only where this machine needs it, and remove it once the
YubiKey reaches the machine. Set it up straight after pulling the change
that retired GnuPG, in the same shell; before, these files would clash
with the tracked ones that change removes:

```sh
echo enable-ssh-support >> ~/.gnupg/gpg-agent.conf
chmod 600 ~/.gnupg/gpg-agent.conf
cat >> ~/.config/shell/local.sh <<'EOF'
export SSH_AUTH_SOCK="$(gpgconf --list-dirs agent-ssh-socket)"
# Where the agent asks for the key's passphrase, if it has one; starts it too
if t=$(tty 2>/dev/null); then
  export GPG_TTY="$t"
  gpg-connect-agent updatestartuptty /bye >/dev/null 2>&1
fi
unset t
EOF
echo /.gnupg/gpg-agent.conf >> ~/.dotfiles/info/exclude
gpgconf --kill gpg-agent
```

For fish, the same goes in `~/.config/fish/local.fish`:

```fish
set -gx SSH_AUTH_SOCK (gpgconf --list-dirs agent-ssh-socket)
if isatty stdin
    set -gx GPG_TTY (tty)
    gpg-connect-agent updatestartuptty /bye >/dev/null 2>&1
end
```

Then open a new shell: `ssh-add -L` shows the key. The machine cannot sign; set `tag.gpgSign
false` in its `config.local`, as the README shows, or sign tags where the
YubiKey is.

## GnuPG, kept for what it signed

GnuPG no longer logs in or signs. `~/.gnupg/gpg.conf` stays so its old
signatures can still be checked, and anything encrypted to it opened, with
the YubiKey's OpenPGP part as before; to decrypt in a terminal, tell it
which one: `GPG_TTY=$(tty) gpg --decrypt <file>`. Keep its public key on GitHub,
Codeberg and the keyservers, so the commits it signed stay verified. If it
is ever revoked, revoke it as no longer used, not as compromised, or its
old signatures stop counting; keep the revocation certificate from
`~/.gnupg/openpgp-revocs.d/` somewhere safe.

## Moving from GnuPG to the SSH key

Once, in this order, so that nothing locks me out:

1. Make the key and register it everywhere, as above, while GnuPG still
   logs in. Add its line to `allowed_signers` and commit that.
2. Try it on its own, past gpg-agent:
   `ssh -o IdentityAgent=none -o IdentitiesOnly=yes -i ~/.ssh/id_ed25519_sk -T git@github.com`,
   and the same for `codeberg.org`.
3. On each machine, check that `ssh -V` says 9.9 or later, as older ssh
   refuses the new config and connects nowhere; then pull the dotfiles. Where the YubiKey cannot reach, set
   the machine up as above straight after, and stop there.
4. Elsewhere, stop gpg-agent answering for SSH, as it keeps its old
   settings and keys until stopped:
   `gpgconf --kill gpg-agent` and
   `systemctl --user mask --now gpg-agent-ssh.socket`. Where a login file
   sets `SSH_AUTH_SOCK` to gpg-agent's socket
   (`grep -r SSH_AUTH_SOCK ~/.config/environment.d ~/.pam_environment`),
   remove it there, then `systemctl --user unset-environment SSH_AUTH_SOCK`.
   Agents masked for gpg-agent (`ssh-agent`, `gcr-ssh-agent`) can stay
   masked: ssh needs none. Restart tmux, whose new panes keep the old
   variable, and open new shells. Close any connection an earlier
   connection-sharing setting left open: `ssh -O exit <host>`.
5. Delete what is left on those machines: `~/.gnupg/pinentry-auto.local` and
   `~/.gnupg/sshcontrol`.
6. Check: `ssh-add -L` lists no keys, and `ssh -v -T git@github.com` and
   `ssh -v -T git@codeberg.org` log in with `id_ed25519_sk`.
7. Remove GnuPG's authentication key from the places in the table, but for
   a machine still logging in with it as above. Leave its signing key.

## When a new YubiKey arrives

- **A spare or a replacement of the same kind:** make and register a key on
  it as above, named for it. For a replacement, retire the old one as
  above.
- **One with post-quantum keys** (Yubico's has ML-DSA in FIDO2): SSH can use
  that only once OpenSSH has a security-key type for it, listed by
  `ssh -Q key | grep -i mldsa` as an `sk-` type, and GitHub and Codeberg
  accept it for logging in and signing. Until then, make an `ed25519-sk`
  key on it as above. Once they do:
  1. Make a key of the new type on each YubiKey; register it everywhere
     next to the `ed25519-sk` ones.
  2. Point ssh at it with `IdentityFile` in `~/.ssh/config`, as ssh does not
     try a new type's file by itself, and git with `user.signingKey`.
  3. Once it works everywhere, retire the `ed25519-sk` keys as above.
- Either way, check then what is still to confirm above: whether GitHub
  and Codeberg keep older signatures verified after a key is removed.
