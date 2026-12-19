#!/usr/bin/env python3
# Runs before gnome-keyring-daemon starts. Proton VPN's CLI can store
# multi-line secrets (certificates) in the plain-text keyring, which makes
# gnome-keyring reject the whole file and prompt to create a new keyring.
# Drop only the entries with broken lines; back the file up first.
import glob, os, re, shutil, time
d = os.path.expanduser("~/.local/share/keyrings")
sec = re.compile(r"^\[[^\]]+\]$"); kv = re.compile(r"^[A-Za-z0-9:_.\-]+=")
for path in glob.glob(os.path.join(d, "*.keyring")):
    with open(path, "rb") as f:
        raw = f.read()
    if raw.startswith(b"GnomeKeyring"):
        continue  # encrypted binary keyring, not ours to touch
    text = raw.decode("utf-8", "surrogateescape")
    secs, cur = [], None
    for line in text.split("\n"):
        if sec.match(line) or cur is None:
            cur = [line]; secs.append(cur)
        else:
            cur.append(line)
    keep = [s for s in secs if not any(l and not kv.match(l) for l in s[1:])]
    if len(keep) == len(secs):
        continue
    bk = os.path.join(d, "repair-backups"); os.makedirs(bk, mode=0o700, exist_ok=True)
    shutil.copy2(path, os.path.join(bk, f"{os.path.basename(path)}.{int(time.time())}"))
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8", errors="surrogateescape") as f:
        f.write("\n".join("\n".join(s) for s in keep))
    os.chmod(tmp, 0o600); os.replace(tmp, path)
    print(f"repaired {path}: dropped {len(secs) - len(keep)} broken entries")
