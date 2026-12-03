graph layers {
    layer scope { scope; }
    layer top { main; }
}

graph import {
    edge Up: scope --> top;

    scope ++> main { modules, scan, trusted_of }
}

graph spaces {
    space cli: native { entry main; }

    app check_scope { run cli; }
}
