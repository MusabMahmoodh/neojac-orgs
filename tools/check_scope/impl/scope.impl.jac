impl blanked(text: str) -> str {
    out: list[str] = [];
    k = 0;
    n = len(text);
    while k < n {
        ch = text[k];
        if text[k:k + 2] == "#*" {
            stop = text.find("*#", k + 2);
            stop = n if stop < 0 else stop + 2;
            out.append("".join(["\n" if c == "\n" else " " for c in text[k:stop]]));
            k = stop;
        } elif ch == "#" {
            stop = text.find("\n", k);
            stop = n if stop < 0 else stop;
            out.append(" " * (stop - k));
            k = stop;
        } elif ch == "\"" or ch == "'" {
            raw = k > 0 and text[k - 1] in "rR";
            triple = text[k:k + 3] == ch * 3;
            close = ch * 3 if triple else ch;
            out.append(close);
            k += len(close);
            while k < n and text[k:k + len(close)] != close and (triple or text[k] != "\n") {
                if text[k] == "\\" and not raw and k + 1 < n {
                    out.append("  ");
                    k += 2;
                } else {
                    out.append("\n" if text[k] == "\n" else " ");
                    k += 1;
                }
            }
            if k < n and text[k:k + len(close)] == close {
                out.append(close);
                k += len(close);
            }
        } else {
            out.append(ch);
            k += 1;
        }
    }
    return "".join(out);
}

impl line_of(text: str, at: int) -> int {
    return text.count("\n", 0, at) + 1;
}

impl glob_rx(pattern: str) -> str {
    out = "";
    k = 0;
    while k < len(pattern) {
        ch = pattern[k];
        if pattern[k:k + 2] == "**" {
            out += ".*";
            k += 2;
        } elif ch == "*" {
            out += "[^/]*";
            k += 1;
        } elif ch == "?" {
            out += "[^/]";
            k += 1;
        } else {
            out += re.escape(ch);
            k += 1;
        }
    }
    return out;
}

impl compiled(patterns: list[str]) -> list[tuple[any, bool]] {
    return [(re.compile(glob_rx(p.strip("/")) + "(/.*)?"), "/" not in p) for p in patterns];
}

impl excluded(rel: str, patterns: list[tuple[any, bool]]) -> bool {
    base = os.path.basename(rel);
    for (rx, loose) in patterns {
        if rx.fullmatch(rel) is not None or (loose and rx.fullmatch(base) is not None) {
            return True;
        }
    }
    return False;
}

impl excludes_of(project: str) -> list[str] {
    path = os.path.join(project, "jac.toml");
    if not os.path.exists(path) {
        return [];
    }
    with open(path) as f {
        text = f.read();
    }
    found = re.search(r"(?ms)^\s*exclude\s*=\s*\[(.*?)\]", text);
    if found is None {
        return [];
    }
    return re.findall(r'"([^"]+)"', found.group(1));
}

impl trusted_of(project: str) -> list[str] {
    path = os.path.join(project, "orgs-scope.txt");
    if not os.path.exists(path) {
        return [];
    }
    out: list[str] = [];
    with open(path) as f {
        for raw in f.read().splitlines() {
            words = raw.split();
            if len(words) == 2 and words[0] == "trust" {
                out.append(words[1]);
            }
        }
    }
    return out;
}

impl modules(project: str) -> list[str] {
    patterns = compiled(excludes_of(project));
    out: list[str] = [];
    for (base, dirs, files) in os.walk(project) {
        rel_base = os.path.relpath(base, project);
        keep: list[str] = [];
        for d in sorted(dirs) {
            rel = d if rel_base == "." else rel_base + "/" + d;
            if d in SKIPPED
                or excluded(rel, patterns)
                or os.path.exists(os.path.join(base, d, "jac.toml"))
            {
                continue;
            }
            keep.append(d);
        }
        dirs[:] = keep;
        for f in sorted(files) {
            rel = f if rel_base == "." else rel_base + "/" + f;
            if f.endswith(".jac") and not excluded(rel, patterns) {
                out.append(rel);
            }
        }
    }
    return out;
}

impl findings_in(path: str, rel: str) -> list[Finding] {
    with open(path, encoding="utf-8", errors="replace") as f {
        raw = f.read();
    }
    code = blanked(raw);
    out: list[Finding] = [];
    for block in re.finditer(r"import\s+from\s+stdjac\s*\{([^}]*)\}", code) {
        for name in re.finditer(r"\b(\w+)\b(\s+as\s+\w+)?", block.group(1)) {
            if name.group(1) in STDJAC_NAMES {
                (rule, why) = STDJAC_NAMES[name.group(1)];
                out.append(
                    Finding(
                        path=rel,
                        line=line_of(code, block.start(1) + name.start(1)),
                        rule=rule,
                        what=why,
                    ),
                );
            }
        }
    }
    names = ["stdjac"] + [m.group(1) for m in re.finditer(r"\bimport\s+stdjac\s+as\s+(\w+)", code)];
    for use in re.finditer(r"\b(" + "|".join(names) + r")\s*\.\s*(\w+)", code) {
        if use.group(2) in STDJAC_NAMES {
            (rule, why) = STDJAC_NAMES[use.group(2)];
            out.append(Finding(path=rel, line=line_of(code, use.start()), rule=rule, what=why));
        }
    }
    for back in re.finditer(r"<--|<-:|<\+\+|<\+:", code) {
        out.append(
            Finding(
                path=rel,
                line=line_of(code, back.start()),
                rule="S5",
                what="a backward edge can lead from an org to its members' roots",
            ),
        );
    }
    for head in re.finditer(HEADER, raw, re.IGNORECASE) {
        out.append(
            Finding(
                path=rel,
                line=line_of(raw, head.start()),
                rule="S6",
                what="who the caller is comes from root, never from a request's headers",
            ),
        );
    }
    for block in re.finditer(r"import\s+from\s+orgs\s*\{([^}]*)\}", code) {
        for name in re.finditer(r"\b(\w+)\b", block.group(1)) {
            if name.group(1) in INTERNALS {
                out.append(
                    Finding(
                        path=rel,
                        line=line_of(code, block.start(1) + name.start(1)),
                        rule="S7",
                        what=f"{name.group(1)} is the library's own: reach it through the "
                            f"library's defs",
                    ),
                );
            }
        }
    }
    held = [m.group(1) for m in re.finditer(r"\bimport\s+orgs\s+as\s+(\w+)", code)];
    if re.search(r"\bimport\s+orgs\s*;", code) is not None {
        held.append("orgs");
    }
    for alias in held {
        for use in re.finditer(r"\b" + alias + r"\s*\.\s*(" + "|".join(INTERNALS) + r")\b", code) {
            out.append(
                Finding(
                    path=rel,
                    line=line_of(code, use.start()),
                    rule="S7",
                    what=f"{use.group(1)} is the library's own: reach it through the library's defs",
                ),
            );
        }
    }
    for use in re.finditer(r"\b(" + "|".join(TRUSTED_DEFS) + r")\b", code) {
        out.append(
            Finding(
                path=rel,
                line=line_of(code, use.start()),
                rule="S8",
                what=f"{use.group(1)} checks no caller: only a trusted module may use it",
            ),
        );
    }
    for link in re.finditer(r"\+\+>\s*(root\b(?!\s*\.\s*shared)|Root\s*\()", code) {
        out.append(
            Finding(
                path=rel,
                line=line_of(code, link.start()),
                rule="S9",
                what="a link into a root makes it reachable from what leads to it",
            ),
        );
    }
    return sorted(out, key=lambda (x: Finding) -> int { x.line });
}

impl scan(project: str, trusted: list[str]) -> list[Finding] {
    out: list[Finding] = [];
    trust = compiled(trusted);
    for rel in modules(project) {
        if excluded(rel, trust) {
            continue;
        }
        out += findings_in(os.path.join(project, rel), rel);
    }
    return out;
}
