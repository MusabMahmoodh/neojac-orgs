impl broken(w: Work, b: Break, k: int) -> str {
    place = w.at(f"broken{k}");
    shutil.copytree(os.path.join(w.repo, "impl"), os.path.join(place, "orgs", "impl"));
    for part in ["__init__.jac", "archwire.jac", "jac.toml"] {
        shutil.copy(os.path.join(w.repo, part), os.path.join(place, "orgs", part));
    }
    for e in b.edits {
        path = os.path.join(place, "orgs", e.path);
        with open(path) as f {
            text = f.read();
        }
        if text.count(e.old) != 1 {
            raise RuntimeError(f"its edit of {e.path} no longer matches the library once");
        }
        write_file(path, text.replace(e.old, e.new));
    }
    return os.path.join(place, "orgs");
}

impl break_tests(w: Work, c: Checks, port: int, only: str) {
    all_breaks = safeguards();
    caught = 0;
    tried = 0;
    for (k, b) in enumerate(all_breaks) {
        if only != "" and only not in b.name {
            continue;
        }
        tried += 1;
        inner = Checks(quiet=True);
        try {
            program = w.program(f"broken{k}-app", broken(w, b, k));
        } except RuntimeError as e {
            c.note(False, f"break '{b.name}' builds", str(e)[-600:]);
            continue;
        }
        store = w.store(f"broken{k}");
        if b.where.startswith("race:") {
            both = [instance(w, program, port + j, f"broken{k}-{j}", store) for j in range(2)];
            try {
                races(b.where[5:], inner, both, 20);
            } finally {
                for one in both {
                    one.stop();
                }
            }
        } else {
            one = instance(w, program, port, f"broken{k}", store);
            try {
                part(b.where, w, inner, one);
            } except Exception as e {
                inner.note(False, f"{b.where} stopped", str(e)[:300]);
            } finally {
                one.stop();
            }
        }
        if inner.failed > 0 {
            caught += 1;
        }
        c.note(
            inner.failed > 0,
            f"break '{b.name}' is caught by {b.where}",
            f"{inner.failed} of {inner.ran} checks failed",
        );
        shutil.rmtree(w.at(f"broken{k}-app"), ignore_errors=True);
        shutil.rmtree(w.at(f"broken{k}"), ignore_errors=True);
    }
    print(f"safeguards: {caught} of {tried} caught");
}
