# -*- coding: utf-8 -*-
"""Writes the character dictionary of a PaddleOCR recognizer (inference.yml) as one
character per line. Standard library only: python extract_dict.py <inference.yml> <out>"""
import json
import sys


def load(path):
    text = open(path, encoding="utf8").read()
    start = text.index("character_dict:")
    out = []
    for line in text[start:].splitlines()[1:]:
        if not line.startswith("  - "):
            if line.startswith("  ") or line.strip() == "":
                continue
            break
        v = line[4:]
        if len(v) >= 2 and v[0] == "'" and v[-1] == "'":
            v = v[1:-1].replace("''", "'")
        elif len(v) >= 2 and v[0] == '"' and v[-1] == '"':
            v = json.loads(v)
        out.append(v)
    return out


if __name__ == "__main__":
    chars = load(sys.argv[1])
    bad = [c for c in chars if len(c) != 1]
    print(len(chars), "entries; not one character:", bad[:5], "; has a space:", " " in chars)
    open(sys.argv[2], "w", encoding="utf8", newline="\n").write("\n".join(chars) + "\n")
