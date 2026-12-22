import json
import os
import subprocess
import sys
import threading
import time
import urllib.request

PORT = 8099
LIMIT_SECONDS = 1.0


def nested(levels):
    query = "{__schema{queryType{...F0}}}"
    for i in range(levels):
        query += f"fragment F{i} on __Type{{...F{i + 1} ...F{i + 1}}}"
    return query + f"fragment F{levels} on __Type{{name}}"


def aliased(aliases):
    steps = [
        ("__Schema", "types"),
        ("__Type", "fields"),
        ("__Field", "type"),
        ("__Type", "ofType"),
        ("__Type", "ofType"),
        ("__Type", "fields"),
        ("__Field", "type"),
    ]
    query = "{__schema{...L0}}"
    for i, (parent, field) in enumerate(steps):
        inner = "name" if i == len(steps) - 1 else f"...L{i + 1}"
        fields = " ".join(f"a{j}:{field}{{{inner}}}" for j in range(aliases))
        query += f"fragment L{i} on {parent}{{{fields}}}"
    return query


def conflicting(repeats):
    return "{a:__schema{" + "x:b " * repeats + "}a:__schema{" + "x:c " * repeats + "}}"


def post(query):
    request = urllib.request.Request(
        f"http://127.0.0.1:{PORT}/graphql",
        json.dumps({"query": query}).encode(),
        {"content-type": "application/json"},
    )
    start = time.perf_counter()
    body = json.loads(urllib.request.urlopen(request, timeout=40).read())
    return time.perf_counter() - start, body


def drive(label, query):
    result = []
    thread = threading.Thread(target=lambda: result.append(post(query)))
    thread.start()
    time.sleep(0.2)
    health_seconds, health = post("{health}")
    thread.join()
    seconds, body = result[0]
    codes = sorted({e["extensions"]["code"] for e in body.get("errors") or []})
    print(f"{label}: {len(query)} bytes, {seconds:.3f} s, codes {codes}, health {health_seconds:.3f} s")
    return (
        seconds < LIMIT_SECONDS
        and health_seconds < LIMIT_SECONDS
        and health == {"data": {"health": "ok"}}
        and codes == ["BAD_REQUEST"]
        and body["data"] is None
    )


def main():
    environment = {k: v for k, v in os.environ.items() if k != "GRAPHQL_INTROSPECTION"}
    server = subprocess.Popen(
        ["/opt/venv/bin/uvicorn", "app.main:app", "--host", "127.0.0.1", "--port", str(PORT), "--log-level", "critical"],
        env=environment,
        stderr=subprocess.DEVNULL,
    )
    try:
        for _ in range(100):
            try:
                post("{health}")
                break
            except OSError:
                time.sleep(0.2)
        if sys.argv[1] == "nested":
            passed = drive("nested 22", nested(22)) and drive("nested 30", nested(30))
        elif sys.argv[1] == "conflicting":
            passed = drive("conflicting 150", conflicting(150))
        else:
            passed = drive("aliased 3", aliased(3))
    finally:
        server.kill()
    print("PASS" if passed else "FAIL")
    return 0 if passed else 1


sys.exit(main())
