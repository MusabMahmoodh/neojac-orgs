impl answer(data: any, status: int = 200) -> Response {
    return Response(status=status, ctype="application/json", body=json.dumps(data).encode("utf-8"));
}

impl refusal(r: Refused) -> Response {
    return answer({"error": r.code, "detail": r.detail}, r.status);
}

impl said(asked: Request, name: str) -> str {
    try {
        got: any = json.loads(asked.body.decode("utf-8") or "{}");
    } except ValueError {
        return "";
    }
    return str(got.get(name, "")) if isinstance(got, dict) else "";
}

impl new_team(asked: Request) -> Response {
    try {
        return answer({"team": id_of(org_create(said(asked, "name"), said(asked, "slug")))}, 201);
    } except Refused as r {
        return refusal(r);
    }
}

impl invite_to(asked: Request, team: str) -> Response {
    try {
        role = said(asked, "role") or "member";
        return answer({"token": invite(require(team, "admin"), role, 86400)}, 201);
    } except Refused as r {
        return refusal(r);
    }
}

impl join(asked: Request) -> Response {
    try {
        return answer({"team": id_of(accept(said(asked, "token")))});
    } except Refused as r {
        return refusal(r);
    }
}

impl add_task(asked: Request, team: str) -> Response {
    try {
        return answer(
            {"task": org_add(require(team, "member"), Task(title=said(asked, "title")))}, 201
        );
    } except Refused as r {
        return refusal(r);
    }
}

impl tasks(asked: Request, team: str) -> Response {
    try {
        out: list[dict[str, any]] = [];
        for t in org_list(require(team, "viewer")) {
            if isinstance(t, Task) {
                out.append({"id": jid(t), "title": t.title, "done": t.done});
            }
        }
        return answer({"tasks": out});
    } except Refused as r {
        return refusal(r);
    }
}

impl finish(asked: Request, team: str, task: str) -> Response {
    try {
        t = org_get(require(team, "member"), task, "member");
        if not isinstance(t, Task) {
            return answer({"error": "no_record", "detail": "no such task in this team"}, 404);
        }
        t.done = True;
        return answer({"task": task, "done": True});
    } except Refused as r {
        return refusal(r);
    }
}
