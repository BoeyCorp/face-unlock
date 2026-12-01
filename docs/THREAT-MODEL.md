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

## Trust boundaries

1. The lock screen runs PAM as your user. `pam-gate` runs as your user there.
2. The state files are in `/run/user/<uid>/face-unlock`. Only your user can write
   there. A person at the lock screen cannot change them. A reboot clears them.
3. Under `sudo` (only if you turn it on), `pam-gate` runs as root. It reads your
   config file with a strict parser. It does not follow symlinks.
4. The lock screen plugin and the bar widget only show the state. They cannot
   unlock the computer.

## Recommendations

1. Do not use face unlock for `sudo`. It is off by default.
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
