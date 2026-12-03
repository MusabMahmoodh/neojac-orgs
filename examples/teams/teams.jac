import json;
import from stdjac { Request, Response }
import from orgs { Refused, accept, id_of, invite, org_add, org_create, org_get, org_list, require }

node Task {
    has title: str,
        done: bool = False;
}

def answer(data: any, status: int = 200) -> Response;
def refusal(r: Refused) -> Response;
def said(asked: Request, name: str) -> str;

@restspec(method=HTTPMethod.POST, path="/teams")
def:prot new_team(asked: Request) -> Response;

@restspec(method=HTTPMethod.POST, path="/teams/{team}/invites")
def:prot invite_to(asked: Request, team: str) -> Response;

@restspec(method=HTTPMethod.POST, path="/join")
def:prot join(asked: Request) -> Response;

@restspec(method=HTTPMethod.POST, path="/teams/{team}/tasks")
def:prot add_task(asked: Request, team: str) -> Response;

@restspec(method=HTTPMethod.GET, path="/teams/{team}/tasks")
def:prot tasks(asked: Request, team: str) -> Response;

@restspec(method=HTTPMethod.POST, path="/teams/{team}/tasks/{task}/done")
def:prot finish(asked: Request, team: str, task: str) -> Response;
