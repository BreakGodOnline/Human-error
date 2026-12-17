"""Exercise the exported game in a fresh, isolated mobile browser profile."""
import argparse
import io
import shutil
import time

from PIL import Image
from playwright.sync_api import sync_playwright


def exercise(browser, url, width, height, live):
    page = browser.new_page(viewport={"width": width, "height": height},
                            is_mobile=True, has_touch=True)
    errors = []
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.on("console", lambda msg: errors.append(msg.text)
            if "ERROR:" in msg.text else None)
    scale = min(width / 1280, height / 720)

    def point(x, y):
        return (round(width / 2 + (x - 640) * scale),
                round(height / 2 + (y - 360) * scale))

    def tap(x, y):
        page.touchscreen.tap(*point(x, y))
        page.wait_for_timeout(550)

    def expect_cyan(x, y, label):
        deadline = time.monotonic() + 20
        while time.monotonic() < deadline:
            frame = Image.open(io.BytesIO(page.screenshot(timeout=20000)))
            red, green, blue = frame.getpixel(point(x, y))[:3]
            if red < 150 and green > 190 and blue > 200:
                return
            page.wait_for_timeout(300)
        frame.save("browser-failure.png")
        raise AssertionError(f"{label} did not appear. {errors}")

    def boot():
        page.locator("#canvas").wait_for(timeout=60000)
        page.locator("#status").wait_for(state="detached", timeout=90000)
        page.wait_for_timeout(1300)

    response = page.goto(url, timeout=60000)
    assert response.ok, response.status
    boot()
    tap(1140, 670)  # Skip opening if it is still running.
    expect_cyan(95, 475, "New campaign")
    tap(240, 475)
    expect_cyan(111, 497, "Assistant")
    tap(221, 496)
    expect_cyan(997, 221, "Standard rules")
    tap(1080, 220)
    tap(620, 499)
    expect_cyan(966, 634, "Region")
    tap(1100, 635)
    tap(1080, 375)  # Slot 02
    expect_cyan(684, 85, "Tutorial pause")
    tap(870, 85)
    expect_cyan(865, 68, "3x")
    if not live:
        page.set_viewport_size({"width": height, "height": width})
        page.wait_for_timeout(1500)
        assert "landscape" in page.evaluate("getComputedStyle(document.body,'::after').content")
        page.set_viewport_size({"width": width, "height": height})
        page.wait_for_timeout(1200)
        expect_cyan(684, 85, "Pause after rotation")
    tap(1170, 45)
    tap(220, 384)  # Save and exit
    expect_cyan(95, 475, "Saved game menu")
    page.wait_for_timeout(2200)
    page.reload()
    boot()
    expect_cyan(95, 475, "Restored profile")
    tap(224, 538)
    tap(1080, 375)
    expect_cyan(684, 85, "Restored campaign")
    assert not errors, errors
    print(f"Passed touch, speed and save checks at {width}x{height} on {url}")
    page.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("url")
    parser.add_argument("--live", action="store_true", help="Check deployed game without assuming new CSS")
    parser.add_argument("--width", type=int, default=844)
    parser.add_argument("--height", type=int, default=390)
    args = parser.parse_args()
    with sync_playwright() as engine:
        browser = engine.chromium.launch(
            executable_path=shutil.which("google-chrome") or shutil.which("chromium"),
            args=["--enable-unsafe-swiftshader"])
        exercise(browser, args.url, args.width, args.height, args.live)
        browser.close()
