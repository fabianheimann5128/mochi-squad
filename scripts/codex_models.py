#!/usr/bin/python3
"""Makes sure Codex knows its models, so the app can offer them right after sign-in.

  codex_models.py [account]    prints {"ok": true|false}

Codex writes models_cache.json only once it has run. A freshly signed-in Codex has none, and the app could offer no
model. `codex debug models` fetches the catalog without starting a model (it costs nothing) and writes that file.
Nothing happens without a sign-in, and a list the app can use is left alone. An empty or unreadable one is set aside
and fetched again; if that brings nothing usable, the old file is put back.
"""
import fcntl
import json
import os
import subprocess
import sys

import common

TIMEOUT = 45
CACHE = "models_cache.json"
LIMIT = 16_000_000


def offered(model):
    """One entry the app can offer: the same fields CodexCatalog.Model in Core/Agent.swift needs."""
    if not isinstance(model, dict) or model.get("visibility") != "list":
        return False
    slug, name, levels = model.get("slug"), model.get("display_name"), model.get("supported_reasoning_levels")
    return (isinstance(slug, str) and bool(slug) and (name is None or isinstance(name, str)) and isinstance(levels, list)
            and all(isinstance(level, dict) and isinstance(level.get("effort"), str) for level in levels))


def usable(path):
    """True when the file holds at least one model the app can offer. Existing alone is not enough."""
    try:
        if path.is_symlink() or not path.is_file() or path.stat().st_size > LIMIT:
            return False
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return False
    models = data.get("models") if isinstance(data, dict) else None
    return isinstance(models, list) and any(offered(model) for model in models)


def ensure(account=None, data=None):
    """True when the subscription has a list the app can use, fetched if need be."""
    return fetch(account, data)[0]


def fetch(account=None, data=None):
    """(ok, reason). Fetches of the same subscription wait for each other (a lock on its folder, so no file is left
    behind), and the second one finds the list ready."""
    home = common.checked_account_home(account, "codex", data=data) if account else common.codex_home()
    if home is None:
        return False, "folder"
    cache = home / CACHE
    if usable(cache):
        return True, ""
    binary = common.find_client("codex")
    if not binary or not (home / "auth.json").is_file():
        return False, "signed-out"
    folder = os.open(home, os.O_RDONLY)
    try:
        fcntl.flock(folder, fcntl.LOCK_EX)
        if usable(cache):
            return True, ""
        aside = cache.with_name(CACHE + ".unusable")
        moved = cache.exists() or cache.is_symlink()
        if moved:
            os.replace(cache, aside)
        env = common.client_path_env()
        env["CODEX_HOME"] = str(home)
        try:
            subprocess.run([binary, "debug", "models"], env=env, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                           stderr=subprocess.DEVNULL, timeout=TIMEOUT, check=False, cwd=str(home))
        except (OSError, subprocess.SubprocessError):
            pass
        ok = usable(cache)
        if moved:
            if ok:
                aside.unlink(missing_ok=True)
            else:
                # Nothing usable came: the earlier list comes back, and an unusable new one is kept beside it to look at.
                if cache.exists() or cache.is_symlink():
                    os.replace(cache, cache.with_name(CACHE + ".failed"))
                os.replace(aside, cache)
        return ok, "" if ok else "fetch"
    finally:
        os.close(folder)


def main(argv):
    account = argv[0] if argv and argv[0] else None
    try:
        ok, reason = fetch(account)
    except (ValueError, OSError):
        ok, reason = False, "folder"
    print(json.dumps({"ok": ok, "reason": reason}))


if __name__ == "__main__":
    main(sys.argv[1:])
