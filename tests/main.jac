import os;
import sys;

def standard(w: Work, port: int, name: str, count: int) -> list[Instance];
def api_tests(w: Work, c: Checks, port: int, only: str);
def race_tests(w: Work, c: Checks, port: int, rounds: int, only: str);

with entry:__main__ {
    asked = sys.argv[1:];
    known = ["api", "race", "breaks", "check"];
    if len(asked) == 0 or not all([a in known for a in asked]) {
        sys.stderr.write("usage: neojac run orgstests -- " + " | ".join(known) + " ...\n");
        sys.exit(2);
    }
    os.umask(63);
    w = Work(
        neojac=needed("NEOJAC"),
        dir=os.path.abspath(needed("WORK")),
        repo=os.path.dirname(os.getcwd()),
    );
    if not os.path.exists(os.path.join(w.repo, "orgs", "__init__.jac")) {
        sys.stderr.write("run this in the tests directory\n");
        sys.exit(2);
    }
    os.mkdir(w.dir);
    if os.environ.get("NEOJAC_CACHE_DIR", "") == "" {
        os.environ["NEOJAC_CACHE_DIR"] = w.at("cache");
    }
    port = int(os.environ.get("PORT", "56100"));
    for p in range(port, port + 20) {
        if not free(p) {
            sys.stderr.write(f"port {p} is taken: set PORT to the first of 20 free ones\n");
            sys.exit(2);
        }
    }
    only = os.environ.get("ONLY", "");
    c = Checks();
    if "api" in asked {
        api_tests(w, c, port, only);
    }
    if "check" in asked {
        check_tests(w, c);
    }
    if "breaks" in asked {
        break_tests(w, c, port + 6, only);
    }
    if "race" in asked {
        race_tests(w, c, port + 2, int(os.environ.get("ROUNDS", "20")), only);
    }
    version = run([w.neojac, "--version"]).out.strip();
    print(f"{c.ran} checks, {c.failed} failed; {version}");
    sys.exit(0 if c.failed == 0 else 1);
}
