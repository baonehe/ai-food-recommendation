import asyncio
import json
import logging
import os
import random
import sys
import time

import graphql.validation.rules.overlapping_fields_can_be_merged as overlap
import strawberry
from graphql import GraphQLError, SelectionSetNode, ValidationRule, get_introspection_query
from strawberry.extensions import SchemaExtension

from app.graphql import schema as app_schema

BYTES = 65_536
BUDGET_SECONDS = 35
LOG = logging.getLogger("strawberry.execution")
LOG.addHandler(logging.StreamHandler(open(os.devnull, "w")))
LOG.propagate = False
overlap.MAX_FIELD_COMPARISONS = 5_000


class Shape(ValidationRule):
    together = False
    depth_limit = 1_000_000

    def __init__(self, context):
        super().__init__(context)
        self.counts = {"field": 0, "spread": 0, "inline": 0}
        self.depth = self.deepest = 0

    def enter_field(self, *_):
        self.counts["field"] += 1

    def enter_fragment_spread(self, *_):
        self.counts["spread"] += 1

    def enter_inline_fragment(self, *_):
        self.counts["inline"] += 1

    def enter_selection_set(self, node: SelectionSetNode, *_):
        self.depth += 1
        self.deepest = max(self.deepest, self.depth)

    def leave_selection_set(self, *_):
        self.depth -= 1

    def leave_document(self, *_):
        counts = self.counts
        total = sum(counts.values()) if self.together else max(counts["field"], counts["spread"])
        if total > 100 or self.deepest > self.depth_limit:
            self.report_error(GraphQLError("LIMIT"))


class ShapeDepth(Shape):
    depth_limit = 15


class Together(Shape):
    together = True


class WithValues(Together):
    def __init__(self, context):
        super().__init__(context)
        self.counts["value"] = 0

    def enter_list_value(self, node, *_):
        self.counts["value"] += 1 + len(node.values)

    def enter_object_value(self, node, *_):
        self.counts["value"] += 1 + len(node.fields)


class WithArguments(WithValues):
    def enter_argument(self, *_):
        self.counts["value"] += 1


class ShortLog(strawberry.Schema):
    def process_errors(self, errors, execution_context=None):
        for error in errors:
            LOG.error(error.message[:300])


def build(rule, tokens=1_000):
    class Limits(SchemaExtension):
        def on_operation(self):
            self.execution_context.parse_options.update(max_tokens=tokens, no_location=True)
            yield

        def on_validate(self):
            app_schema.refuse_early(self.execution_context, rule)
            yield

    return ShortLog(
        query=app_schema.Query,
        extensions=[app_schema.CodedErrors, Limits, app_schema.IntrospectionOffByDefault],
    )


PRESETS = {
    "separate+depth": build(ShapeDepth),
    "together": build(Together),
    "values": build(WithValues),
    "values-500-tokens": build(WithValues, 500),
    "values-and-arguments": build(WithArguments),
    "app-rule": build(app_schema.RequestLimit),
    "app": app_schema.schema,
}
if len(sys.argv) > 2:
    PRESETS = {name: PRESETS[name] for name in sys.argv[2].split("/")}


def nested(levels, inner):
    return "{ " + "...{" * levels + inner + "}" * levels + " }"


def conflict(repeats):
    return f"a:appInfo{{{'x:dbSchemaVersion ' * repeats}}}a:appInfo{{{'x:__typename ' * repeats}}}"


def inline():
    for levels in (0, 5, 13, 14, 30, 50, 70, 90, 98):
        for repeats in (2, 5, 10, 20, 30, 40, 49):
            yield f"conflict L={levels} r={repeats}", nested(levels, conflict(repeats))
            yield f"same field L={levels} r={2 * repeats}", nested(levels, "health " * 2 * repeats)


def spreads():
    for levels in (0, 5, 13, 14, 30, 50, 70):
        for count in (10, 30, 50, 70, 86, 100):
            names = " ".join(f"...f{i}" for i in range(count))
            yield f"unknown spreads L={levels} n={count}", nested(levels, names)
            body = "".join(f"fragment f{i} on Query{{x:health}}" for i in range(count))
            yield f"known fragments L={levels} n={count}", nested(levels, names) + body
    for count in (10, 20, 24, 33, 49):
        chain = "".join(
            f"fragment f{i} on Query{{...f{i + 1} ...g{i + 1}}}"
            f"fragment g{i} on Query{{...f{i + 1} x:health}}"
            for i in range(count)
        )
        ends = f"fragment f{count} on Query{{health}}fragment g{count} on Query{{health}}"
        yield f"crossed chain k={count}", "{...f0 ...g0}" + chain + ends


def arguments():
    for levels in (0, 14):
        for fields in (20, 50, 86, 100):
            room = 960 // fields
            values = {
                "list": f"a:[{'1 ' * (room - 7)}]",
                "deep list": f"a:{'[' * ((room - 7) // 2)}{']' * ((room - 7) // 2)}",
                "object": f"a:{{{'b:1 ' * ((room - 7) // 3)}}}",
                "arguments": "a:1 " * ((room - 3) // 3),
                "string": f'a:"{"s" * (60_000 // fields)}"',
            }
            for name, value in values.items():
                query = nested(levels, f"health({value})" * fields)
                yield f"{name} L={levels} f={fields}", query
            directives = "@a" * ((room - 1) // 2)
            yield f"directives L={levels} f={fields}", nested(levels, f"health {directives} " * fields)


def pairs():
    for fields in range(4, 34, 2):
        for repeats in (1, 2, 3, 4, 6, 8):
            for ends in ("", "...f ...g "):
                used = fields * (repeats + 1) + (2 * repeats + 5 if ends else 0)
                if used > 99:
                    continue
                levels = min(100 - used, 5_000 // (fields * (fields - 1) // 2))
                for value in ("$v", "1"):
                    field = f"zz({f'a:{value} ' * repeats}) "
                    query = nested(levels, ends + field * fields)
                    if ends:
                        query += f"fragment f on Query{{{field}...g}}fragment g on Query{{{field}}}"
                    yield f"L={levels} f={fields} r={repeats} {value} {ends}", query


def texts():
    pieces = {"plain": "s", "delete": "\x7f", "escaped": "\\n", "accent": "\u00e9"}
    for fields in (8, 12, 16, 24, 32):
        levels = min(100 - 2 * fields, 5_000 // (fields * (fields - 1) // 2))
        for name, piece in pieces.items():
            text = piece * (60_000 // fields // len(piece))
            yield f"{name} L={levels} f={fields}", nested(levels, f'zz(a:"{text}") ' * fields)
        for name, piece in {"block": "s", "block quotes": 's"', "block lines": "s\n"}.items():
            text = piece * (60_000 // fields // len(piece))
            yield f"{name} L={levels} f={fields}", nested(levels, f'zz(a:"""{text}s""") ' * fields)


def subselections():
    for fields in (2, 3, 4, 6, 9):
        for depth in (1, 2, 4, 8, 14, 24):
            levels = 100 - fields * depth
            if levels < 0:
                continue
            fixed = 3 * levels + fields * (3 * depth - 2) + 2
            directives = max(0, (1_000 - fixed) // fields // 2)
            for name, piece in {"directives": "@a ", "long names": f"@{'a' * 200} "}.items():
                count = min(directives, 60_000 // fields // len(piece))
                field = "a{" * (depth - 1) + f"a {piece * count}" + "}" * (depth - 1)
                yield f"{name} L={levels} f={fields} d={depth}", nested(levels, f"{field} " * fields)


def documents():
    yield "operations", " ".join(f"query q{i}{{health}}" for i in range(100))
    yield "variables", "query(" + "".join(f"$a{i}:Int " for i in range(240)) + "){health}"
    chain = "".join(f"fragment f{i} on Query{{...f{i + 1}}}" for i in range(49))
    chain += "fragment f49 on Query{health}"
    yield "operations on a chain", "".join(f"query q{i}{{...f0}}" for i in range(50)) + chain
    yield "variables on a chain", "query(" + "$a:Int " * 150 + "){...f0}" + chain
    yield "long unknown field", "{" + "a" * 65_000 + "}"
    yield "near names", "{" + " ".join(f"serverDat{'e' * 600}{i}" for i in range(100)) + "}"
    yield "deep fields", "{health" * 490 + "}" * 490
    yield "deep list", "{health(a:" + "[" * 490 + "]" * 490 + ")}"
    yield "one long list", "{health(a:[" + "1 " * 980 + "])}"
    yield "line breaks", "\n" * 63_000 + "{" + conflict(49) + "}"
    yield "comments", "#\n" * 32_000 + "{health}"
    yield "one long comment", "#" + "a" * 65_000 + "\n{health}"
    yield "commas", "," * 65_000 + "{health}"
    yield "block string", '{appMeta(key:"""' + "\n a" * 21_000 + '""")}'
    yield "escapes", '{appMeta(key:"' + "\\n" * 32_000 + '")}'
    yield "aliased dish", "{" + " ".join(f'a{i}:dish(id:"x"){{id}}' for i in range(50)) + "}"
    yield "aliased serverTime", "{" + " ".join(f"a{i}:serverTime" for i in range(100)) + "}"
    yield "standard introspection", get_introspection_query()


def guess():
    source = random.Random(sys.argv[3])
    while True:
        levels = source.choice((0, 5, 10, 14, 20, 33, 50, 60, 80))
        fields = source.randint(2, 100)
        size = source.randint(0, 40)
        repeats = source.randint(1, 12)
        text = source.choice("s\u00e9") * source.randint(0, 60_000 // fields // repeats)
        flat, deep = "1 " * size, "[" * size + "]" * size
        value = source.choice(("1", f"[{flat}]", deep, f"{{{'b:1 ' * size}}}", f'"{text}"', "$v"))
        kind = source.choice(("health", "appInfo", "dish", "zz"))
        inner = source.choice(("", "{id}", "{x:id x:name}", "{...f}"))
        spread = source.choice(("", "...f ", "...f ...g "))
        field = f"{kind}({f'a:{value} ' * repeats}){inner} "
        query = nested(levels, spread + field * fields)
        if "...f" in query:
            query += f"fragment f on Query{{{field}...g}}fragment g on Query{{{field}}}"
        yield f"{levels=} {fields=} {repeats=} {value[:9]} {size=} {kind}{inner} {spread}", query


def run(schema, query):
    start = time.perf_counter()
    try:
        result = asyncio.run(schema.execute(query))
        json.dumps({"errors": [error.formatted for error in result.errors or []]})
        first = result.errors[0].message[:60] if result.errors else "answered"
    except Exception as error:
        first = f"raised {type(error).__name__}"
    return time.perf_counter() - start, first


started = time.perf_counter()
rows = {name: [] for name in PRESETS}
for label, query in {f.__name__: f for f in (inline, spreads, arguments, pairs, texts, subselections, documents, guess)}[sys.argv[1]]():
    if time.perf_counter() - started > BUDGET_SECONDS:
        print("STOPPED at the time budget, shapes left unmeasured")
        break
    if len(query) > BYTES:
        print(f"SKIPPED {label}: {len(query)} characters")
        continue
    padded = "\n" * (BYTES - len(query)) + query
    for name, schema in PRESETS.items():
        rows[name].append((*run(schema, padded), label))
for name, measured in rows.items():
    print(f"{sys.argv[1]} / {name}: {len(measured)} shapes, slowest:")
    for seconds, first, label in sorted(measured, reverse=True)[:5]:
        print(f"  {seconds:.3f} s  {label}  [{first}]")
