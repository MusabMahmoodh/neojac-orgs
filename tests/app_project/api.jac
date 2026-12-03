import json;
import from orgs {
    Member,
    Org,
    Refused,
    accept,
    active,
    id_of,
    invite,
    invite_id,
    invites,
    leave,
    members,
    my_orgs,
    org_add,
    org_by_slug,
    org_create,
    org_delete,
    org_file,
    org_get,
    org_list,
    org_remove,
    org_rename,
    orgs_ready,
    remove_member,
    require,
    revoke_invite,
    role_in,
    set_active,
    set_role,
    trusted_create,
    trusted_invite,
    trusted_orgs,
}

node Note {
    has text: str;
}

node Doc {
    has title: str,
        body: File;
}

node Private {
    has text: str;
}

def said(data: any) -> str;
def org_of(org_id: str) -> Org;
def turned(r: Refused) -> str;

def:prot me -> str;
def:pub nobody_creates(name: str, slug: str) -> str;
def:prot create(name: str, slug: str) -> str;
def:prot need(org_id: str, role: str) -> str;
def:prot role(org_id: str) -> str;
def:prot mine -> str;
def:prot choose(org_id: str) -> str;
def:prot current(role: str) -> str;
def:prot by_slug(slug: str) -> str;
def:prot rename(org_id: str, name: str) -> str;
def:prot delete(org_id: str) -> str;
def:prot add_note(org_id: str, text: str) -> str;
def:prot add_note_as(org_id: str, text: str, role: str) -> str;
def:prot add_child(org_id: str, parent: str, text: str) -> str;
def:prot cross_link(org_a: str, note_a: str, org_b: str, note_b: str) -> str;
def:prot get_note(org_id: str, id: str) -> str;
def:prot set_note(org_id: str, id: str, text: str) -> str;
def:prot list_notes(org_id: str) -> str;
def:prot drop_note(org_id: str, id: str) -> str;
def:prot delete_then_list(org_id: str) -> str;
def:prot chain(org_id: str, depth: int) -> str;
def:prot link_private(org_id: str, private_id: str) -> str;
def:prot adopt(org_id: str, private_id: str) -> str;
def:prot add_root(org_id: str) -> str;
def:prot add_with_child(org_id: str) -> str;
def:prot forge_member(org_id: str) -> str;
def:prot edge_id(org_id: str) -> str;
def:prot add_doc(org_id: str, title: str, text: str) -> str;
def:prot read_doc(org_id: str, id: str) -> str;
def:prot keep_private(text: str) -> str;
def:prot ask_invite(org_id: str, role: str, ttl: int) -> str;
def:prot list_invites(org_id: str) -> str;
def:prot revoke(org_id: str, invite_id: str) -> str;
def:prot which_invite(org_id: str, token: str) -> str;
def:prot join(token: str) -> str;
def:prot seats(org_id: str) -> str;
def:prot give_role(org_id: str, account: str, role: str) -> str;
def:prot kick(org_id: str, account: str) -> str;
def:prot quit(org_id: str) -> str;
def:pub org_count -> int;
def:pub ready -> int;
def:pub seed(name: str, slug: str, role: str, ttl: int) -> str;
