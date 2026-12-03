import json;
import threading;
import time;

obj Together {
    has calls: list[tuple[Instance, str, dict[str, any], str]],
        replies: list[dict[str, any]] = [],
        turn: threading.Lock = threading.Lock(),
        gate: any = None;

    def one(k: int);
    def go;
}

def kinds(replies: list[dict[str, any]]) -> str;
def slug_race(c: Checks, both: list[Instance], rounds: int);
def accept_race(c: Checks, both: list[Instance], rounds: int);
def double_join_race(c: Checks, both: list[Instance], rounds: int);
def last_owner_race(c: Checks, both: list[Instance], rounds: int);
def races(name: str, c: Checks, both: list[Instance], rounds: int);
def window(w: Work, program: str, port: int, trials: int) -> str;

glob RACES: list[str] = ["slug", "accept", "double_join", "last_owner"];
