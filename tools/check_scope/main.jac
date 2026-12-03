import os;
import sys;

with entry:__main__ {
    asked = sys.argv[1:];
    if len(asked) != 1 or not os.path.isdir(asked[0]) {
        sys.stderr.write("usage: neojac run check_scope -- <the app's project directory>\n");
        sys.exit(2);
    }
    project = os.path.abspath(asked[0]);
    found = scan(project, trusted_of(project));
    read = len(modules(project));
    for f in found {
        print(f"{f.path}:{f.line}: {f.rule} {f.what}");
    }
    if len(found) > 0 {
        print(
            f"check_scope: {len(found)} finding{'s' if len(found) != 1 else ''}: see the README's "
            f"checker section",
        );
        sys.exit(1);
    }
    print(f"check_scope: clean, {read} modules read");
}
