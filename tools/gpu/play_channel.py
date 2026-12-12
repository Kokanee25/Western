"""The live play channel (#1853): a branch `claude/play-<name>` that carries a critic's turns to the GPU
runner and the game's answers back. The session writes only `in/NNNN.txt` (a turn: bridge commands,
one a line); the runner writes only `out/` (`status.json`, `NNNN.jsonl` the answers, `NNNN/*.jpg` the
screenshots). Neither side has a working tree on it: each commit is made with git's plumbing on top of
the branch as it is on GitHub, so the two never conflict (disjoint paths) and a push that lost a race
is simply made again on the new tip. Stdlib only.

Why a branch and not a socket: the session's network reaches only allow-listed hosts over HTTPS (no
raw TCP, no pod address), and the pod's key stays on the runner, which holds the SSH tunnel to the
game's 127.0.0.1:8737. GitHub is the one place both can reach.
"""
import json
import os
import re
import subprocess
import tempfile
import time

NAME_OK = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_-]{0,40}$")
PREFIX = "claude/play-"


def branch_of(name):
    if not NAME_OK.match(name):
        raise SystemExit(f"a play's name is letters, digits, _ and - (got {name!r})")
    return PREFIX + name


class Channel:
    def __init__(self, root, branch, remote="origin", ident=("saltcreek-play", "play@saltcreek.invalid")):
        self.root, self.branch, self.remote = root, branch, remote
        self.ident = ident
        self.ref = f"refs/play/{branch}"   # our copy of the remote's tip (not a branch: never checked out)

    def git(self, *a, input=None, check=True, env=None, text=True):
        e = dict(os.environ)
        e.update({"GIT_AUTHOR_NAME": self.ident[0], "GIT_AUTHOR_EMAIL": self.ident[1],
                  "GIT_COMMITTER_NAME": self.ident[0], "GIT_COMMITTER_EMAIL": self.ident[1]})
        if env:
            e.update(env)
        r = subprocess.run(["git", "-C", self.root] + list(a), input=input, capture_output=True, text=text, env=e)
        if check and r.returncode != 0:
            err = r.stderr if text else r.stderr.decode(errors="replace")
            raise RuntimeError(f"git {' '.join(a[:3])}: {err.strip()[:300]}")
        return r.stdout.strip() if text else r.stdout

    def fetch(self):
        """The branch's tip on GitHub into our ref; False if it isn't there (yet, or any more)."""
        r = subprocess.run(["git", "-C", self.root, "fetch", "-q", "--no-tags", self.remote,
                            f"+refs/heads/{self.branch}:{self.ref}"], capture_output=True, text=True)
        return r.returncode == 0

    def tip(self):
        r = subprocess.run(["git", "-C", self.root, "rev-parse", "-q", "--verify", self.ref + "^{commit}"],
                           capture_output=True, text=True)
        return r.stdout.strip() or None

    def files(self, prefix=""):
        t = self.tip()
        if not t:
            return []
        out = self.git("ls-tree", "-r", "--name-only", t, "--", prefix) if prefix else \
            self.git("ls-tree", "-r", "--name-only", t)
        return [f for f in out.splitlines() if f]

    def read(self, path, binary=False):
        t = self.tip()
        if not t:
            return None
        r = subprocess.run(["git", "-C", self.root, "show", f"{t}:{path}"], capture_output=True)
        if r.returncode != 0:
            return None
        return r.stdout if binary else r.stdout.decode()

    def _blob(self, data):
        if isinstance(data, str):
            data = data.encode()
        return self.git("hash-object", "-w", "--stdin", input=data, text=False).decode().strip()

    def commit(self, files, message, create=False, tries=8):
        """Put `files` ({path: str|bytes}) on the branch in one commit and push it; again on the new tip
        if someone pushed first. `create`: a new branch holding only these (fails if it's there)."""
        for attempt in range(tries):
            if not create:
                self.fetch()
            parent = None if create else self.tip()
            if not create and not parent:
                raise RuntimeError(f"{self.branch} isn't on GitHub")
            with tempfile.TemporaryDirectory() as d:
                env = {"GIT_INDEX_FILE": os.path.join(d, "index")}
                if parent:
                    self.git("read-tree", parent, env=env)
                for path, data in files.items():
                    self.git("update-index", "--add", "--cacheinfo", f"100644,{self._blob(data)},{path}", env=env)
                tree = self.git("write-tree", env=env)
            c = self.git("commit-tree", tree, *(["-p", parent] if parent else []), "-m", message)
            spec = f"{c}:refs/heads/{self.branch}"
            r = subprocess.run(["git", "-C", self.root, "push", "-q", self.remote, spec], capture_output=True, text=True)
            if r.returncode == 0:
                self.git("update-ref", self.ref, c)
                return c
            if create:
                raise RuntimeError(f"couldn't make {self.branch}: {r.stderr.strip()[:300]}")
            time.sleep(min(2 + attempt * 2, 10))
        raise RuntimeError(f"couldn't push to {self.branch} after {tries} tries: {r.stderr.strip()[:300]}")

    def delete(self):
        subprocess.run(["git", "-C", self.root, "push", "-q", self.remote, "--delete", self.branch],
                       capture_output=True, text=True)


def turn_path(n):
    return f"in/{n:04d}.txt"


def answer_path(n):
    return f"out/{n:04d}.jsonl"


def turns_in(files):
    """The turn numbers on the branch, in order."""
    out = []
    for f in files:
        m = re.fullmatch(r"in/(\d{4})\.txt", f)
        if m:
            out.append(int(m.group(1)))
    return sorted(out)


def status_of(ch):
    s = ch.read("out/status.json")
    try:
        return json.loads(s) if s else {}
    except ValueError:
        return {}
