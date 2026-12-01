# Design

## Parts

| Part | File | Runs as |
|---|---|---|
| CLI | `bin/face-unlock` | user |
| PAM gate | `lib/pam-gate` | user (lock screen), root (sudo, opt-in) |
| Shared helpers | `lib/common.sh` | both |
| PAM include | `share/pam/face-unlock` | PAM |
| Lock screen patch | `lockscreen/face-unlock.patch` | Quickshell |
| Bar widget | `plugin/boeycorp.face-unlock` | Quickshell |
| Sudo banner | `plugin/boeycorp.face-unlock/SudoPrompt.qml` (service) | Quickshell |
| Attention daemon | `lib/attention.py` | user (systemd user service) |
| Pose guide | `lib/posecheck.py` | user |
| Update hook | `share/hooks/face-unlock.hook` | user |

## PAM flow

```
omarchy-lock-fingerprint
  └─ include face-unlock
       1. pam-gate check   refuse: privacy mode, lid closed, lockdown, lockout
       2. pam_howdy        match -> skip step 3
       3. pam-gate fail    count the failure, start a lockout at the limit, die
       4. pam-gate pass    clear the count, success
```

## sudo flow (opt-in)

```
/etc/pam.d/sudo
  1. pam-gate check     refuse: privacy mode, lid closed, lockdown, lockout (banner notice)
  2. pam-gate prompt    as root: read the sudo process tree, refuse SSH
                        as user: show the banner over IPC; no banner -> password
  3. pam_howdy          match -> 6, miss -> 4, error -> 5
  4. pam-gate fail      count the failure, banner "not recognized" -> password
  5. pam-gate abort     close the banner -> password
  6. pam-gate confirm   banner "matched", wait for Allow
                        Deny or timeout: SIGINT to sudo (as Ctrl+C)
  7. pam-gate pass      clear the count, success
```

The banner and pam-gate talk through two channels:

| Direction | Channel |
|---|---|
| pam-gate to banner | `omarchy-shell boeycorp.face-unlock.sudo request|update|notice` |
| banner to pam-gate | `$XDG_RUNTIME_DIR/face-unlock/sudo/answer` (`id=N`, `answer=1` Allow or `2` Deny) |

The banner finds the window that ran sudo by the process ids of the sudo
process and its parents. A terminal that runs all its windows in one process
(Ghostty, kitty with single-instance) gives the window you used last.

## Lock screen states

| State | Meaning |
|---|---|
| `waiting` | Grace period after the lock |
| `scanning` | The PAM stack runs Howdy now |
| `ready` | Between scans |
| `matched` | Face recognized. Unlock in 350 ms |
| `rejected` | Face not recognized. Shows for 1.2 s |
| `paused` | Scan limit reached. Press Enter to scan |
| `lockout` | The PAM gate refuses scans. Countdown on screen |
| `lockdown` | Password only until the next unlock |

## Ideas from glance-linux

1. The display layer cannot unlock (the plugin only shows status).
2. Lockout after repeated failures.
3. A patch plus a post-update hook, not a fork.
4. A plain threat model.
5. Guided enrollment by head pose.
6. A self-test command.
7. Pinned model hashes.
8. Attention mode (opt-in).
