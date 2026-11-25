import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class CommandLinesTest(unittest.TestCase):
    def test_build_script(self) -> None:
        package = json.loads((ROOT / "apps/frontend/package.json").read_text())
        self.assertEqual(package["scripts"]["build"], "next build")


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


if __name__ == "__main__":
    unittest.main()
