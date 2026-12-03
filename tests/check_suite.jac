import http.client;
import json;
import os;
import shutil;

def plant(dir: str) -> list[str];
def sent(
    port: int, method: str, path: str, body: dict[str, any], token: str
) -> tuple[int, dict[str, any]];
def example_tests(w: Work, c: Checks, port: int);
def check_tests(w: Work, c: Checks);
