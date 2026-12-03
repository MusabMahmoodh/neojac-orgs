import os;
import re;

obj Finding {
    has path: str,
        line: int,
        rule: str,
        what: str;
}

glob STDJAC_NAMES: dict[str, tuple[str, str]] = {
         "jobj": ("S1", "jobj reaches any node by its id, past every org"),
         "allroots": ("S2", "allroots reaches every account's root"),
         "remove": ("S3", "remove takes out any node, past every org"),
         "grant": ("S4", "grant records a level that nothing checks"),
     },
     INTERNALS: list[str] = ["Member", "Invite", "ActiveOrg", "OrgDirectory"],
     TRUSTED_DEFS: list[str] = [
         "trusted_create",
         "trusted_invite",
         "trusted_orgs",
         "trusted_list",
         "trusted_get",
     ],
     SKIPPED: list[str] = [".jac", "dist", "eco", "node_modules", ".git"],
     HEADER: str = r"""headers\s*(\.get\(\s*|\[\s*)["'](authorization|cookie|x-user[^"']*|x-email[^"']*|x-org[^"']*|x-auth[^"']*|x-forwarded-user)["']""";

def blanked(text: str) -> str;
def line_of(text: str, at: int) -> int;
def glob_rx(pattern: str) -> str;
def compiled(patterns: list[str]) -> list[tuple[any, bool]];
def excluded(rel: str, patterns: list[tuple[any, bool]]) -> bool;
def excludes_of(project: str) -> list[str];
def trusted_of(project: str) -> list[str];
def modules(project: str) -> list[str];
def findings_in(path: str, rel: str) -> list[Finding];
def scan(project: str, trusted: list[str]) -> list[Finding];
