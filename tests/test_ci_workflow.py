import json
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def command_line(text: str, key: str) -> str:
    prefix = f"{key}:"
    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith(prefix):
            return stripped.split(":", 1)[1].strip()
    raise AssertionError(f"missing {key} line")


def section_line(text: str, heading: str, key: str) -> str:
    in_section = False
    prefix = f"{key}:"
    for line in text.splitlines():
        if line.startswith("## "):
            in_section = heading in line
            continue
        if in_section and line.strip().startswith(prefix):
            return line.strip().split(":", 1)[1].strip()
    raise AssertionError(f"missing {key} under {heading}")


class CommandLinesTest(unittest.TestCase):
    def test_build_script_and_recorded_lines(self) -> None:
        package = json.loads((ROOT / "apps/frontend/package.json").read_text())
        self.assertEqual(package["scripts"]["build"], "next build")
        commands = (ROOT / "wiki/operations/commands.md").read_text()
        check = command_line(commands, "check")
        suite = command_line(commands, "full suite")
        self.assertIn("docker compose exec -T", check)
        self.assertIn("docker compose exec -T", suite)
        build = section_line(commands, "production build", "command")
        output = section_line(commands, "production build", "output path")
        self.assertEqual(build, "docker compose exec -T frontend npm run build")
        self.assertEqual(output, ".next/")


def service_block(text: str, name: str) -> str:
    lines = text.splitlines()
    start = None
    for index, line in enumerate(lines):
        if line == f"  {name}:":
            start = index
            break
    if start is None:
        raise AssertionError(f"missing service {name}")
    block = [lines[start]]
    for line in lines[start + 1 :]:
        if line.startswith("  ") and not line.startswith("   ") and line.endswith(":"):
            break
        if line and not line.startswith(" "):
            break
        block.append(line)
    return "\n".join(block)


class ComposeHealthTest(unittest.TestCase):
    def test_backend_and_frontend_wait_for_a_listener(self) -> None:
        text = (ROOT / "docker-compose.yml").read_text()
        for name in ("backend", "frontend"):
            self.assertIn("healthcheck:", service_block(text, name))


class WebSocketLimitTest(unittest.TestCase):
    def test_both_start_commands_limit_a_message_to_64_kb(self) -> None:
        for path in ("docker-compose.yml", "apps/backend/Dockerfile"):
            with self.subTest(path=path):
                words = (ROOT / path).read_text().split("uvicorn app.main:app", 1)[1].split()
                self.assertEqual(words[words.index("--ws-max-size") + 1], "65536")


class WorkflowTest(unittest.TestCase):
    def test_workflow_runs_the_recorded_commands(self) -> None:
        commands = (ROOT / "wiki/operations/commands.md").read_text()
        workflow = (ROOT / ".github/workflows/ci.yml").read_text()
        for value in (
            command_line(commands, "check"),
            command_line(commands, "full suite"),
            section_line(commands, "production build", "command"),
        ):
            self.assertIn(value, workflow)
        self.assertIn("pull_request:", workflow)
        self.assertIn("branches: [main, dev]", workflow)
        self.assertIn("docker compose up -d --wait", workflow)
        self.assertIn("cp .env.example .env", workflow)
        self.assertIn("GRAPHQL_SCHEMA_URL=http://backend:8000/graphql", workflow)
        self.assertIn("npm run codegen", workflow)
        self.assertIn("git add --intent-to-add -- apps/frontend/src/gql", workflow)
        self.assertIn("git diff --exit-code -- apps/frontend/src/gql\n", workflow)


class DocsTest(unittest.TestCase):
    def test_pages_name_the_workflow(self) -> None:
        conventions = (ROOT / "wiki/CONVENTIONS.md").read_text()
        testing = (ROOT / "wiki/TESTING.md").read_text()
        self.assertIn(".github/workflows/ci.yml", conventions)
        self.assertIn("check:", conventions)
        self.assertNotIn("nothing runs one", conventions)
        self.assertIn(".github/workflows/ci.yml", testing)
        self.assertIn("full suite:", testing)


def section(text: str, heading: str) -> str:
    _, found, rest = text.partition(f"\n## {heading}\n")
    if not found:
        raise AssertionError(f"missing section {heading}")
    return rest.split("\n## ", 1)[0]


class DatabaseCheckDocsTest(unittest.TestCase):
    def test_the_design_lists_the_public_field(self) -> None:
        contract = section((ROOT / "docs/technical-design.md").read_text(), "GraphQL contract")
        prose, _, rest = contract.partition("```graphql\n")
        schema = rest.split("```", 1)[0]
        [token_rule] = [
            line for line in contract.splitlines() if line.startswith("| `UNAUTHENTICATED` |")
        ]
        self.assertIn("`databaseCheckFailures` is public", prose)
        self.assertIn("  databaseCheckFailures: DatabaseCheckFailures!\n", schema)
        self.assertIn(
            "type DatabaseCheckFailures {\n  count: Int!\n  since: String!\n}\n", schema
        )
        self.assertIn("`databaseCheckFailures`", token_rule)

    def test_the_deploy_page_shows_the_query_the_reset_and_the_search(self) -> None:
        page = (ROOT / "docs/deploy.md").read_text()
        checks = section(page, "Failed database checks")
        self.assertIn("{ databaseCheckFailures { count since } }", checks)
        self.assertIn("https://baozi-food-api.onrender.com/graphql", checks)
        self.assertRegex(checks, r"restart[^.]* resets the count")
        self.assertRegex(checks, r"Render stops the idle service")
        self.assertRegex(checks, r"[Ss]earch the log[^.]* for `database\.unreachable`")


def line_starting(text: str, prefix: str) -> str:
    [line] = [line for line in text.splitlines() if line.strip().startswith(prefix)]
    return line


class DishPageDocsTest(unittest.TestCase):
    def test_the_documents_hold_the_dish_page(self) -> None:
        design = section((ROOT / "docs/technical-design.md").read_text(), "Frontend")
        route = line_starting(design, "| `/dishes/[id]` |")
        self.assertRegex(route, r"name.*spice level")
        self.assertRegex(route, r"browser tab is titled with the dish's name")

        page = (ROOT / "docs/architecture/frontend.md").read_text()
        layers = section(page, "1. Style")
        self.assertIn("`dish`", line_starting(layers, "| `_pages` |"))
        tree = section(page, "2. Folder structure")
        self.assertIn("now as src/app/dishes/[id]/page.tsx", line_starting(tree, "dishes/[id]/"))
        [shared_api] = [line for line in tree.splitlines() if "error messages" in line]
        self.assertIn("src/lib/error-messages.ts", shared_api)
        [error_policy, error_texts] = [
            part
            for part in section(page, "7. Design patterns").split("\n#### ")
            if part.startswith(("5. Typed error in hooks", "6. Error code to text"))
        ]
        self.assertRegex(error_policy, r"dish page[^.]* result-object style")
        self.assertIn("Source today: `apps/frontend/src/lib/error-messages.ts`", error_texts)
        testing = section(page, "9. Testing by layer")
        self.assertIn("`apps/frontend/src/app/dishes/[id]/page.test.tsx`", testing)
        self.assertIn("`apps/frontend/src/lib/error-messages.test.ts`", testing)
        moves = section(page, "10. Restructuring from the current layout")
        for source in (
            "src/app/dishes/[id]/page.tsx",
            "src/app/dishes/[id]/page.test.tsx",
            "src/graphql/dish.graphql",
            "src/lib/error-messages.ts",
        ):
            with self.subTest(source=source):
                line_starting(moves, f"| `{source}`")

        milestones = section((ROOT / "docs/roadmap.md").read_text(), "Milestones")
        self.assertIn("`/dishes/[id]`", line_starting(milestones, "| M3 |"))
        self.assertRegex(line_starting(milestones, "| M6 |"), r"Vietnamese copy.*`/dishes/\[id\]`")

        debts = section((ROOT / "docs/architecture/README.md").read_text(), "11. Risks and technical debt")
        [copy_debt] = [line for line in debts.splitlines() if "English placeholder text" in line]
        self.assertIn("`apps/frontend/src/app/dishes/[id]/page.tsx`", copy_debt)


class GeneratedFilesTest(unittest.TestCase):
    def test_git_ignores_next_env_and_tracks_no_copy(self) -> None:
        tracked = subprocess.run(
            ["git", "ls-files", "--", ":(glob)**/next-env.d.ts"],
            cwd=ROOT,
            check=True,
            capture_output=True,
            text=True,
        )
        self.assertEqual(tracked.stdout.splitlines(), [])
        ignored = subprocess.run(
            ["git", "check-ignore", "--quiet", "apps/frontend/next-env.d.ts"],
            cwd=ROOT,
        )
        self.assertEqual(ignored.returncode, 0)


if __name__ == "__main__":
    unittest.main()
