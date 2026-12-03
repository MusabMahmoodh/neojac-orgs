import http.client;
import json;
import os;
import shutil;
import socket;
import subprocess;
import sys;
import time;

obj Ran {
    has code: int,
        out: str,
        err: str;
}

obj Checks {
    has ran: int = 0,
        failed: int = 0,
        quiet: bool = False;

    def note(ok: bool, what: str, detail: str = "");
    def turned(got: dict[str, any], code: str, what: str);
    def gave(got: dict[str, any], want: any, what: str);
}

def needed(name: str) -> str;
def run(args: list[str], env: dict[str, str] = {}, cwd: str = ".", limit: float = 900.0) -> Ran;
def must(args: list[str], env: dict[str, str] = {}, cwd: str = ".") -> str;
def write_file(path: str, text: str);
def free(port: int) -> bool;
def data(got: dict[str, any]) -> any;

obj Work {
    has neojac: str,
        dir: str,
        repo: str,
        place: str = "";

    def at(name: str) -> str;
    def store(name: str) -> dict[str, str];
    def program(name: str, orgs: str) -> str;
}

obj Reply {
    has status: int,
        data: any;
}

glob sources: list[int] = [2];

obj Instance {
    has program: str,
        port: int,
        env: dict[str, str],
        log: str,
        process: any postinit;

    def postinit;
    def start -> bool;
    def said -> str;
    def stop;
    def post(path: str, body: dict[str, any], token: str = "", source: str = "127.0.0.1") -> Reply;
    def ask(function: str, args: dict[str, any] = {}, token: str = "") -> dict[str, any];
    def me(token: str) -> str;
}

def instance(w: Work, program: str, port: int, name: str, store: dict[str, str]) -> Instance;
def source -> str;
def accounts(one: Instance, names: list[str]) -> dict[str, str];
