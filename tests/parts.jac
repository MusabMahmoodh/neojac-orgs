import json;
import time;
import urllib.request;

def made(one: Instance, token: str, name: str, slug: str) -> str;
def brought(one: Instance, owner: str, org: str, token: str, role: str) -> str;
def creating(w: Work, c: Checks, one: Instance);
def gate(w: Work, c: Checks, one: Instance);
def records(w: Work, c: Checks, one: Instance);
def isolation(w: Work, c: Checks, one: Instance);
def inviting(w: Work, c: Checks, one: Instance);
def seats(w: Work, c: Checks, one: Instance);
def choosing(w: Work, c: Checks, one: Instance);
def restarting(w: Work, c: Checks, one: Instance);
def part(name: str, w: Work, c: Checks, one: Instance);

glob PARTS: list[str] = [
    "creating",
    "gate",
    "records",
    "isolation",
    "inviting",
    "seats",
    "choosing",
    "restarting",
];
