impl standard(w: Work, port: int, name: str, count: int) -> list[Instance] {
    program = w.program("app", os.path.join(w.repo, "orgs"));
    return [instance(w, program, port + k, f"{name}{k}", w.store(name)) for k in range(count)];
}

impl api_tests(w: Work, c: Checks, port: int, only: str) {
    one = standard(w, port, "api", 1)[0];
    try {
        for p in PARTS {
            if only == "" or only == p {
                part(p, w, c, one);
            }
        }
    } finally {
        one.stop();
    }
}

impl race_tests(w: Work, c: Checks, port: int, rounds: int, only: str) {
    if only == "" or only == "window" {
        print("measured: " + window(w, w.program("app", os.path.join(w.repo, "orgs")), port, 10));
    }
    both = standard(w, port, "race", 2);
    try {
        for r in RACES {
            if only == "" or only == r {
                races(r, c, both, rounds);
            }
        }
    } finally {
        for one in both {
            one.stop();
        }
    }
}
