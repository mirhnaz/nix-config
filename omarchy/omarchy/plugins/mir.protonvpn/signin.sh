#!/bin/bash
set -euo pipefail

username=$(gum input --prompt "Proton username: " --placeholder "user@proton.me")
[[ -n $username ]] || exit 1

password=$(gum input --password --prompt "Password: " --placeholder "Enter password")
[[ -n $password ]] || exit 1

PROTON_PASS="$password" python3 - "$username" <<'PY'
import os, pty, select, sys, termios, tty

username = sys.argv[1]
password = os.environ.pop("PROTON_PASS", "")

pid, master_fd = pty.fork()
if pid == 0:
    os.execvp("protonvpn", ["protonvpn", "signin", username])

stdin_fd = sys.stdin.fileno()
is_tty = os.isatty(stdin_fd)
old_tty = termios.tcgetattr(stdin_fd) if is_tty else None
sent_password = False
buf = b""

try:
    if is_tty:
        tty.setraw(stdin_fd)
    while True:
        fds = [master_fd] + ([stdin_fd] if is_tty else [])
        r, _, _ = select.select(fds, [], [])
        if master_fd in r:
            try:
                data = os.read(master_fd, 4096)
            except OSError:
                break
            if not data:
                break
            os.write(sys.stdout.fileno(), data)
            if not sent_password:
                buf += data
                if b"password" in buf.lower() and b":" in buf:
                    os.write(master_fd, (password + "\n").encode())
                    sent_password = True
                    buf = b""
        if is_tty and stdin_fd in r:
            user_data = os.read(stdin_fd, 4096)
            if not user_data:
                break
            os.write(master_fd, user_data)
finally:
    if old_tty is not None:
        termios.tcsetattr(stdin_fd, termios.TCSADRAIN, old_tty)

_, status = os.waitpid(pid, 0)
sys.exit(os.waitstatus_to_exitcode(status))
PY
