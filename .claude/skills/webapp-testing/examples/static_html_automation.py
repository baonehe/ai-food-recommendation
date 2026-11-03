import os
import sys
import tempfile

from playwright.sync_api import sync_playwright

# Example: Automating interaction with static HTML files using file:// URLs
# Usage: python3 static_html_automation.py path/to/file.html

html_file_path = os.path.abspath(sys.argv[1])
file_url = f'file://{html_file_path}'
out_dir = tempfile.gettempdir()

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True)
    page = browser.new_page(viewport={'width': 1920, 'height': 1080})

    # Navigate to local HTML file
    page.goto(file_url)

    # Take screenshot
    page.screenshot(path=os.path.join(out_dir, 'static_page.png'), full_page=True)

    # Interact with elements
    page.click('text=Click Me')
    page.fill('#name', 'John Doe')
    page.fill('#email', 'john@example.com')

    # Submit form
    page.click('button[type="submit"]')
    page.wait_for_timeout(500)

    # Take final screenshot
    page.screenshot(path=os.path.join(out_dir, 'after_submit.png'), full_page=True)

    browser.close()

print(f"Static HTML automation completed, screenshots in {out_dir}")
