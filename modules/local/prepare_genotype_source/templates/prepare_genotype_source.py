#!/usr/bin/env python3
"""Write a per-member digest table and one content identity for a supplied genotype bundle."""

import hashlib
import json
import os
import sys

MEMBERS = json.loads(${members_literal})
PREFIX = ${prefix_literal}
PROCESS_NAME = ${task_process_literal}

# A member's role is its extension without any compression suffix, for example `pgen` or `bim`.
COMPRESSION_SUFFIXES = (".gz", ".bgz", ".zst")
CHUNK_BYTES = 1 << 20


def role_of(name):
    stem = name
    for suffix in COMPRESSION_SUFFIXES:
        if stem.endswith(suffix):
            stem = stem[: -len(suffix)]
            break
    return stem.rsplit(".", 1)[-1]


def digest_of(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(CHUNK_BYTES), b""):
            digest.update(chunk)
    return digest.hexdigest()


rows = []
for member in MEMBERS:
    name = os.path.basename(member)
    rows.append((role_of(name), name, str(os.path.getsize(member)), digest_of(member)))

with open("{}.genotype_source.tsv".format(PREFIX), "w", encoding="utf-8") as handle:
    for row in rows:
        handle.write("\\t".join(row) + "\\n")

# The identity covers roles and digests only, so renaming a byte-identical bundle does not change it.
identity = hashlib.sha256()
for role, _name, _size, sha256 in rows:
    identity.update("{}\\t{}\\n".format(role, sha256).encode("utf-8"))

with open("{}.genotype_source.sha256".format(PREFIX), "w", encoding="utf-8") as handle:
    handle.write(identity.hexdigest() + "\\n")

with open("versions.yml", "w", newline="") as handle:
    handle.write('"{}":\\n'.format(PROCESS_NAME))
    handle.write("    python: {}\\n".format(sys.version.split()[0]))
