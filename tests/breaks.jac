import os;
import shutil;

obj Edit {
    has path: str,
        old: str,
        new: str;
}

obj Break {
    has name: str,
        where: str,
        edits: list[Edit];
}

def safeguards -> list[Break];
def broken(w: Work, b: Break, k: int) -> str;
def break_tests(w: Work, c: Checks, port: int, only: str);
