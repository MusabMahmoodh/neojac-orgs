import hashlib;
import hmac;
import re;
import secrets;
import time;
import from stdjac { jobj, remove }

glob ROLES: list[str] = ["viewer", "member", "admin", "owner"],
     ACTIONS: dict[str, str] = {
         "read": "viewer",
         "write": "member",
         "invite": "admin",
         "manage": "admin",
         "delete": "owner",
     },
     SLUG: str = "[a-z0-9][a-z0-9-]{1,46}[a-z0-9]",
     NAME_MOST: int = 120,
     INVITE_MOST_SECONDS: int = 2592000,
     INVITE_LEAST_SECONDS: int = 1,
     DEPTH_MOST: int = 32,
     REFUSALS: dict[str, tuple[int, str]] = {
         "signed_out": (401, "sign in first"),
         "bad_name": (400, "an org's name is 1 to 120 characters"),
         "bad_slug": (
             400,
             "a slug is 3 to 48 of a-z, 0-9 and '-', starting and ending with a letter or a digit",
         ),
         "bad_role": (400, "a role is viewer, member, admin or owner"),
         "bad_ttl": (400, "an invite lasts from a second to 30 days"),
         "bad_record": (400, "a record is a new node of the app's own"),
         "slug_taken": (409, "that slug is taken"),
         "no_org": (404, "no such org"),
         "no_active": (404, "no org is chosen: choose one"),
         "role_too_low": (403, "your role in this org does not allow that"),
         "role_above_yours": (403, "a role above your own can't be given"),
         "no_record": (404, "no such record in this org"),
         "no_invite": (404, "no such invite"),
         "invite_used": (410, "this invite was used already"),
         "invite_expired": (410, "this invite is too old: ask for another"),
         "invite_revoked": (410, "this invite was taken back"),
         "already_member": (409, "you are a member of this org already"),
         "no_member": (404, "no such member in this org"),
         "last_owner": (409, "an org keeps at least one owner"),
     };

obj Refused(Exception) {
    has code: str,
        status: int,
        detail: str;

    def __str__ -> str;
}

obj Seat {
    has account: str,
        role: str,
        joined: float;
}

obj InviteView {
    has id: str,
        role: str,
        inviter: str,
        expires: float,
        used_by: str,
        revoked: bool;
}

node OrgDirectory {
    has serial: int = 0;
}

node Org {
    has name: str,
        slug: str,
        created: float = 0.0,
        serial: int = 0;
}

node Member {
    has account: str,
        role: str,
        joined: float = 0.0,
        left: bool = False;
}

node Invite {
    has digest: str,
        role: str,
        inviter: str,
        expires: float,
        used_by: str = "",
        revoked: bool = False;
}

node ActiveOrg {
    has account: str,
        org: str;
}

def refused(code: str) -> Refused;
def rank(role: str) -> int;
def caller -> str;
def directories -> list[OrgDirectory];
def directory -> OrgDirectory;
def all_orgs -> list[Org];
def org_node(org_id: str) -> Org | None;
def seat_of(org: Org, account: str) -> Member | None;
def owners(org: Org) -> int;
def internal(n: any) -> bool;
def under(org: Org, n: Node) -> bool;
def records(org: Org) -> list[Node];
def proven(org: Org, id: str) -> Node | None;
def checked(org: Org, least: str) -> Member;
def digest_of(secret: str) -> str;

def orgs_ready -> int;
def org_create(name: str, slug: str) -> Org;
def made_org(name: str, slug: str) -> Org;
def require(org_id: str, role: str = "member") -> Org;
def role_in(org: Org) -> str;
def my_orgs -> list[Org];
def set_active(org_id: str) -> Org;
def active(role: str = "member") -> Org;
def id_of(org: Org) -> str;
def org_by_slug(slug: str, role: str = "viewer") -> Org;
def org_rename(org: Org, name: str);
def org_delete(org: Org);

def org_add(org: Org, rec: Node, role: str = "member") -> str;
def org_get(org: Org, id: str, role: str = "viewer") -> Node;
def org_list(org: Org) -> list[Node];
def org_remove(org: Org, id: str);
def org_file(org: Org, id: str, field: str, key: str = "") -> bytes;

def invite(org: Org, role: str = "member", ttl_s: int = 604800) -> str;
def invites(org: Org) -> list[InviteView];
def invite_id(org: Org, token: str) -> str;
def revoke_invite(org: Org, which: str);
def accept(token: str) -> Org;
def members(org: Org) -> list[Seat];
def set_role(org: Org, account: str, role: str);
def remove_member(org: Org, account: str);
def leave(org: Org);

def trusted_create(name: str, slug: str) -> Org;
def trusted_invite(org: Org, role: str = "owner", ttl_s: int = 604800) -> str;
def trusted_orgs -> list[Org];
def trusted_list(org: Org) -> list[Node];
def trusted_get(org: Org, id: str) -> Node | None;
