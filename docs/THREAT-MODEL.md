# Threat model

## Summary

Face unlock makes it faster to unlock the screen. It does not make the computer
more secure than the password alone. Every attack that works on the password
still works. Face unlock adds new attacks, listed below.

## What face unlock protects against

| Attack | Protection |
|---|---|
| A printed photo | The IR camera sees a printed photo differently from skin. Howdy usually rejects it. |
| A photo or video on a phone screen | Most phone screens show little or no image to the IR camera. |
| Repeated guesses with different faces | The lockout stops face scans after `lockout_failures` failures. |
| A person who holds the closed laptop to your face | The lid check refuses a scan while the lid is closed. |
| Coercion, or a lock in a risky place | Lockdown (`Super + Alt + L`) turns face unlock off until the next password unlock. |

## What face unlock does NOT protect against

| Attack | Why |
|---|---|
| A person who holds the open laptop up to your face | The camera sees your real face. Use lockdown if this is a risk. |
| A close relative, or a twin | Howdy uses a simple face embedding. It can confuse similar faces. |
| A 3D mask, or an IR-printed photo | Howdy has no real liveness check. The tuning settings of Howdy are not a liveness check. |
| Malware that runs as your user | It can edit the face-unlock config and state files. It can also read your session, so it does not need face unlock. |
| Root access | Root can change PAM and the models. |
| Malware that runs as your user, with face for sudo on | It can press Allow in the sudo banner (it can write the answer file or send Enter). Then your face alone gives it root. Face for sudo stops a script that runs `sudo` while you sit there, and an approval by mistake. It does not stop malware. |

## Trust boundaries

1. The lock screen runs PAM as your user. `pam-gate` runs as your user there.
2. The state files are in `/run/user/<uid>/face-unlock`. Only your user can write
   there. A person at the lock screen cannot change them. A reboot clears them.
3. Under `sudo` (only if you turn it on), `pam-gate` runs as root. It reads the
   process tree of the `sudo` process as root. Then it drops to your user before
   it reads or writes a file in your home or runtime directory.
4. The sudo banner (`SudoPrompt.qml`) runs in the Omarchy shell, as your user. It
   only asks. `pam-gate confirm` gives success only for an Allow for the current
   request id, after a face match. A Deny, or no answer in `sudo_confirm_seconds`,
   stops the `sudo` process. If the shell does not show the banner, sudo asks for
   the password.
5. `pam-gate prompt` refuses a request from SSH (`PAM_RHOST`, or `sshd` or
   `mosh-server` in the process tree). The person at the screen is not the person
   who asks.
6. The lock screen plugin and the bar widget only show the state. They cannot
   unlock the computer.
7. The camera priority rule (`/etc/udev/rules.d/70-face-unlock.rules`) is owned by
   root. Only `face-unlock camera priority`, with `sudo`, writes it. A person at
   the lock screen cannot change the order.
8. A rank follows a USB port, not a camera. A ranked USB port with no camera is
   open: a person with the laptop in hand can plug in a device that acts as an
   IR camera and sends recorded frames. Rank the built-in camera first, or remove
   an external port from the list when you do not use that camera.
9. The sudo block in `/etc/pam.d/sudo` jumps by line counts. If another tool adds
   a line inside it (for example `linux-enable-ir-emitter setup-howdy`), a jump
   can land on `pam-gate pass`. So under sudo, `pass` succeeds only with a
   one-time ticket. Root writes the ticket in `/run/face-unlock-allow` (root
   only, mode 700) after Allow. The ticket names the sudo process (pid and start
   time) and the user, and it expires after 30 s. Without a ticket, `pass`
   fails and sudo asks for the password. `selftest` shows `FAIL sudo` when the
   block has added lines.
10. With linux-enable-ir-emitter v7, `pam-gate check` runs
   `/usr/bin/linux-enable-ir-emitter run` as the user, after all gate checks
   pass, with a 3 s limit. The path is fixed. It never runs as root.

## Recommendations

1. Do not use face unlock for `sudo`. It is off by default. If you turn it on, read
   the Allow line in the table above.
2. Do not use face unlock for polkit or SDDM. The keyring needs the password at login.
3. Use lockdown when you leave the laptop in a public place.
4. Pin the models after you download them, and run `face-unlock selftest` after updates.
5. Photos of failed attempts photograph other people. Turn this feature on only where
   that is legal and fair. It is off by default.

## Notes on PAM

- The lock screen stack (`omarchy-lock-fingerprint`) is used only for
  `pam_authenticate`. Quickshell does not call `pam_setcred` on it. If another
  program calls `pam_setcred` on this stack and Howdy returns `PAM_IGNORE`,
  the call fails with `PAM_PERM_DENIED`. That is safe: it can never grant access.
- Never add `pam_permit.so` to the `auth` lines of this stack. It would let
  `pam_authenticate` succeed without a face.
