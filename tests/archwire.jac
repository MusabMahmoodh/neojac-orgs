graph layers {
    layer base { harness; }
    layer parts { parts; }
    layer suites { race_suite | check_suite; }
    layer meta { breaks; }
    layer top { main; }
}

graph import {
    edge Base: base --> parts | suites | top;
    edge Parts: parts --> suites | top;
    edge Suites: suites --> meta | top;
    edge Meta: meta --> top;
    edge BaseMeta: base --> meta;
    edge PartsMeta: parts --> meta;

    harness ++> parts { Checks, Instance, Work, accounts }
    harness ++> race_suite { Checks, Instance, Work, accounts, instance }
    parts ++> race_suite { brought, made }
    harness ++> main { Checks, Instance, Work, free, instance, needed, run }
    parts ++> main { PARTS, part }
    race_suite ++> main { RACES, races, window }
    harness ++> check_suite { Checks, Instance, Work, run, source, write_file }
    check_suite ++> main { check_tests }
    harness ++> breaks { Checks, Work, instance, write_file }
    parts ++> breaks { part }
    race_suite ++> breaks { races }
    breaks ++> main { break_tests }
}

graph spaces {
    space cli: native { entry main; }

    app orgstests { run cli; }
}
