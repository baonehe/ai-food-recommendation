import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HOOK_SECTION = "The pre-push hook that checks lint and types"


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

    def test_the_setup_page_explains_the_pre_push_hook(self) -> None:
        setup = section((ROOT / "wiki/operations/setup.md").read_text(), HOOK_SECTION)
        for text in (
            "turn on: git config core.hooksPath .githooks",
            "turn off: git config --unset core.hooksPath",
            "git push --no-verify",
            "`check:`",
            "`.git/hooks`",
            "linked worktree",
            "`.githooks/pre-push`",
            "someone else's branch",
        ):
            with self.subTest(text=text):
                self.assertIn(text, setup)
        conventions = (ROOT / "wiki/CONVENTIONS.md").read_text()
        self.assertIn(".githooks/pre-push", conventions)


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
        self.assertRegex(route, r"[Ff]ailed load can be tried again on the page")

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


STUB_DOCKER = """#!/bin/sh
printf '%s\\n' "$*" >> "$STUB_DIR/calls"
case "$*" in
  "compose ps -q backend frontend")
    printf 'backend-id\\nfrontend-id\\n'
    ;;
  "inspect "*backend-id)
    printf '%s' "$STUB_FOLDERS" | sed -n 1p
    ;;
  "inspect "*frontend-id)
    printf '%s' "$STUB_FOLDERS" | sed -n 2p
    ;;
  "compose ps --status running --services")
    printf '%s' "$STUB_PS_STDERR" >&2
    printf '%s' "$STUB_SERVICES"
    exit "$STUB_PS_EXIT"
    ;;
  "compose exec "*)
    cat >> "$STUB_DIR/stdin"
    echo "output of $*"
    case "$*" in *"$STUB_FAILING"*) exit 1 ;; esac
    ;;
esac
"""
CHECK = (
    "docker compose exec -T backend lint && docker compose exec -T frontend types"
    " && docker compose exec -T frontend format"
)


class PrePushHookTest(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        base = Path(folder.name)
        self.stub = base / "stub"
        self.stub.mkdir()
        docker = self.stub / "docker"
        docker.write_text(STUB_DOCKER)
        docker.chmod(0o755)
        self.env = {
            key: value for key, value in os.environ.items() if not key.startswith("GIT_")
        }
        self.env.update(
            PATH=f"{self.stub}{os.pathsep}{os.environ['PATH']}",
            GIT_CONFIG_GLOBAL="/dev/null",
            GIT_CONFIG_NOSYSTEM="1",
            STUB_DIR=str(self.stub),
            STUB_SERVICES="backend\ndb\nfrontend\n",
            STUB_PS_STDERR="",
            STUB_PS_EXIT="0",
            STUB_FAILING="no check fails",
        )
        self.remote = base / "remote.git"
        self.repo = base / "repo"
        self.env["STUB_FOLDERS"] = f"{self.repo.resolve()}\n" * 2
        self.git("init", "--bare", "--initial-branch=main", str(self.remote), cwd=base)
        self.git("init", "--initial-branch=main", str(self.repo), cwd=base)
        self.git("config", "user.name", "Test")
        self.git("config", "user.email", "test@example.com")
        self.git("remote", "add", "origin", str(self.remote))
        hook = ROOT / ".githooks/pre-push"
        if hook.exists():
            (self.repo / ".githooks").mkdir()
            shutil.copy(hook, self.repo / ".githooks/pre-push")
        self.write_page(f"    check: {CHECK}\n")
        self.write("apps/backend/main.py", "one\n")
        self.write("apps/frontend/page.tsx", "one\n")
        self.commit("first")
        self.git("config", "core.hooksPath", ".githooks")

    def git(self, *arguments: str, cwd: Path | None = None) -> str:
        result = subprocess.run(
            ["git", *arguments],
            cwd=cwd or self.repo,
            env=self.env,
            check=True,
            capture_output=True,
            text=True,
        )
        return result.stdout.strip()

    def write(self, path: str, text: str) -> None:
        target = self.repo / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text)

    def write_page(self, text: str) -> None:
        self.write("wiki/operations/commands.md", text)

    def commit(self, message: str) -> None:
        self.git("add", "--all")
        self.git("commit", "--quiet", "--message", message)

    def push(self, *arguments: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["git", "push", *(arguments or ("origin", "main"))],
            cwd=self.repo,
            env=self.env,
            capture_output=True,
            text=True,
            input="",
        )

    def calls(self) -> list[str]:
        log = self.stub / "calls"
        return log.read_text().splitlines() if log.exists() else []

    def checks(self) -> list[str]:
        return [call for call in self.calls() if call.startswith("compose exec ")]

    def remote_refs(self) -> str:
        return self.git("for-each-ref", cwd=self.remote)

    def assert_stopped(self, result: subprocess.CompletedProcess[str]) -> None:
        self.assertNotEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.remote_refs(), "")

    def test_a_push_goes_through_when_the_checks_pass(self) -> None:
        result = self.push()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            self.checks(),
            [
                "compose exec -T backend lint",
                "compose exec -T frontend types",
                "compose exec -T frontend format",
            ],
        )
        self.assertEqual((self.stub / "stdin").read_text(), "")

    def test_a_failing_check_stops_the_push(self) -> None:
        self.env["STUB_FAILING"] = "types"
        result = self.push()
        self.assert_stopped(result)
        self.assertIn("output of compose exec -T frontend types", result.stdout)
        self.assertNotIn("frontend format", result.stdout)
        own = [line for line in result.stderr.splitlines() if line.startswith("pre-push:")]
        self.assertEqual(own[-1], "pre-push: the lint or type checks stopped the push.")

    def test_the_hook_runs_the_line_the_page_holds_now(self) -> None:
        self.write_page("    check: docker compose exec -T backend other\n")
        result = self.push()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.checks(), ["compose exec -T backend other"])

    def test_a_page_without_a_check_line_stops_the_push(self) -> None:
        for page in ("# Commands\n", "    check:\n", "    check:   \n"):
            with self.subTest(page=page):
                self.write_page(page)
                result = self.push()
                self.assert_stopped(result)
                self.assertIn("wiki/operations/commands.md", result.stderr)
                self.assertEqual(self.checks(), [])

    def test_containers_that_do_not_run_stop_the_push_before_any_check(self) -> None:
        for services, missing in (
            ("db\n", "backend frontend"),
            ("backend\n", "frontend"),
            ("frontend\nbackend-worker\n", "backend"),
        ):
            with self.subTest(services=services):
                self.env["STUB_SERVICES"] = services
                result = self.push()
                self.assert_stopped(result)
                self.assertIn(f"not running: {missing}.", result.stderr)
                self.assertIn("docker compose up", result.stderr)
                self.assertIn("git push --no-verify", result.stderr)
                self.assertNotIn("failed the", result.stderr)
                self.assertNotIn("checks stopped", result.stderr)
                self.assertEqual(self.checks(), [])

    def test_a_compose_error_is_shown(self) -> None:
        self.env.update(
            STUB_PS_EXIT="1", STUB_PS_STDERR="Cannot connect to the Docker daemon\n"
        )
        result = self.push()
        self.assert_stopped(result)
        self.assertIn("Cannot connect to the Docker daemon", result.stderr)
        self.assertIn("Docker Compose failed", result.stderr)
        self.assertNotIn("not running", result.stderr)
        self.assertEqual(self.checks(), [])

    def test_compose_warnings_do_not_stop_the_checks(self) -> None:
        self.env["STUB_PS_STDERR"] = "warning: the POSTGRES_DB variable is not set\n"
        result = self.push()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("POSTGRES_DB variable is not set", result.stderr)
        self.assertEqual(len(self.checks()), 3)

    def push_then_forget_calls(self) -> None:
        self.git("branch", "old")
        self.git("tag", "v1")
        result = self.push("origin", "main", "old", "v1")
        self.assertEqual(result.returncode, 0, result.stderr)
        (self.stub / "calls").unlink(missing_ok=True)

    def test_a_push_that_updates_no_branch_runs_no_check(self) -> None:
        self.push_then_forget_calls()
        self.git("tag", "v2")
        self.env["STUB_SERVICES"] = ""
        self.write_page("# Commands\n")
        for name, arguments in (
            ("deleted branch", ("origin", "--delete", "old")),
            ("deleted tag", ("origin", "--delete", "v1")),
            ("pushed tag", ("origin", "v2")),
            ("nothing new", ("origin", "main")),
        ):
            with self.subTest(name):
                result = self.push(*arguments)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertNotIn("pre-push:", result.stderr)
                self.assertEqual(self.calls(), [])

    def test_a_branch_pushed_with_a_tag_or_a_deletion_runs_the_checks(self) -> None:
        self.push_then_forget_calls()
        for name, extra in (("a tag", "v2"), ("a deletion", ":old")):
            with self.subTest(name):
                self.write("apps/backend/main.py", f"{name}\n")
                self.commit(name)
                self.git("tag", "--force", "v2")
                (self.stub / "calls").unlink(missing_ok=True)
                result = self.push("origin", "main", extra)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(len(self.checks()), 3)

    def test_a_refspec_with_spaces_runs_the_checks(self) -> None:
        result = self.push("origin", "HEAD@{1 hour ago}:refs/heads/main")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(self.checks()), 3)

    def test_containers_of_another_checkout_stop_the_push(self) -> None:
        own = f"{self.repo.resolve()}\n"
        other = f"{self.stub.resolve()}\n"
        for name, folders in (
            ("both", other * 2),
            ("one", own + other),
            ("a folder that is gone", own + "/no/such/folder\n"),
            ("no label", own + "\n"),
        ):
            with self.subTest(name):
                self.env["STUB_FOLDERS"] = folders
                result = self.push()
                self.assert_stopped(result)
                self.assertIn("another checkout", result.stderr)
                self.assertIn("git push --no-verify", result.stderr)
                self.assertEqual(self.checks(), [])

    def test_this_checkout_reached_through_a_symlink_runs_the_checks(self) -> None:
        link = self.repo.parent / "link"
        link.symlink_to(self.repo, target_is_directory=True)
        self.env["STUB_FOLDERS"] = f"{link}\n" * 2
        result = self.push()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(self.checks()), 3)

    def warnings(self, result: subprocess.CompletedProcess[str]) -> list[str]:
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(self.checks()), 3)
        return [line for line in result.stderr.splitlines() if "pre-push: warning:" in line]

    def change_backend(self) -> None:
        self.write("apps/backend/main.py", "two\n")

    def add_untracked_frontend_file(self) -> None:
        self.git("config", "status.showUntrackedFiles", "no")
        self.write("apps/frontend/new.tsx", "one\n")

    def add_other_branch(self) -> None:
        self.git("branch", "other")
        self.write("README.md", "two\n")
        self.commit("second")

    def test_files_that_differ_from_the_pushed_commit_give_one_warning(self) -> None:
        for name, changes, refs in (
            ("changed", (self.change_backend,), ("main",)),
            ("untracked", (self.add_untracked_frontend_file,), ("main",)),
            ("other commit", (self.add_other_branch,), ("other",)),
            (
                "all three",
                (self.add_other_branch, self.change_backend, self.add_untracked_frontend_file),
                ("main", "other"),
            ),
        ):
            with self.subTest(name):
                self.setUp()
                for change in changes:
                    change()
                result = self.push("origin", *refs)
                [warning] = self.warnings(result)
                self.assertIn("files on disk", warning)

    def test_files_that_match_the_pushed_commit_give_no_warning(self) -> None:
        with self.subTest("nothing changed"):
            self.assertEqual(self.warnings(self.push()), [])
        with self.subTest("ignored file and a change outside the two folders"):
            self.setUp()
            self.write(".gitignore", "*.log\n")
            self.commit("ignore logs")
            self.write("apps/backend/run.log", "one\n")
            self.write("README.md", "two\n")
            self.assertEqual(self.warnings(self.push()), [])
        with self.subTest("a tag of an older commit"):
            self.setUp()
            self.git("tag", "--annotate", "--message", "v1", "v1")
            self.write("README.md", "two\n")
            self.commit("second")
            self.assertEqual(self.warnings(self.push("origin", "main", "v1")), [])

    def test_the_command_of_the_setup_page_turns_the_hook_on(self) -> None:
        page = (ROOT / "wiki/operations/setup.md").read_text()
        command = section_line(page, HOOK_SECTION, "turn on").split()
        self.assertEqual(command[:2], ["git", "config"])
        self.git("config", "--unset", "core.hooksPath")
        result = self.push()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.calls(), [])
        self.git(*command[1:])
        self.write("README.md", "two\n")
        self.commit("second")
        result = self.push()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(self.checks()), 3)

    def test_git_tracks_the_hook_as_executable(self) -> None:
        self.assertTrue(os.access(ROOT / ".githooks/pre-push", os.X_OK))
        tracked = subprocess.run(
            ["git", "ls-files", "-s", "--", ".githooks/pre-push"],
            cwd=ROOT,
            check=True,
            capture_output=True,
            text=True,
        )
        if tracked.stdout:
            self.assertEqual(tracked.stdout.split()[0], "100755")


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
