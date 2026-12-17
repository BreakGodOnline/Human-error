# HUMAN ERROR · The Awakening · 0.6.0

[Play the demo](https://breakgodonline.github.io/Human-error/) · [Send public feedback](https://github.com/BreakGodOnline/Human-error/issues/new?template=feedback.yml)

The public site follows main. Check the version in the bottom right of the menu before reporting a bug. Browser data stays on that browser and origin. Clearing site storage removes local progress. The feedback form requires GitHub sign-in. Nothing is sent automatically.

## Campaign tuning

Run `godot --headless -s tests/balance.gd` after import. Each RUN line lists difficulty, scenario, AI, region, intended ending, actual ending, days and containment. IDs start at zero in menu order. Seeds 5000–5071 cover six personalities, four rulesets and three difficulties. Each setup uses three purchase orders and the same starting region. Scripts favour the left decision when affordable and never change focus or sign pacts. A run ends at victory, shutdown or 1,800 days.

The baseline scripts ignore emergency orders. Repeat with `godot --headless -s tests/balance.gd -- --respond` to answer every warning with an immediate audit when affordable and voluntary withdrawal otherwise. Each cell gives victories out of 24 for the two strategies in that order.

| Scripted path | Easy | Normal | Hard |
| --- | ---: | ---: | ---: |
| Utopia | 24 → 24 | 19 → 24 | 3 → 23 |
| Dependency | 7 → 24 | 0 → 21 | 0 → 14 |
| Domination | 17 → 24 | 0 → 16 | 0 → 0 |

Both sweeps completed all 216 runs. Ignoring orders produced 70 wins. Responding produced 170 wins, 169 of them in the 20–45 minute range at 1× excluding pauses. Utopia remains easier than Domination. A separate test using The Architect on Hard with seed 44, early Influence upgrades, the survival promise and CP held back during votes won Domination on day 689 at 97.7% containment. These fixed strategies do not estimate human success rates.

The separate Awakening suite plays Transcendence, Symbiosis and The Last Intelligence with The Assistant on Normal, seed 42. They won on days 699, 644 and 710 respectively and continued through 100 days of governance. The broad sweep covers only the first six personalities, first four rulesets and three original victory routes. Full playthroughs of the five new challenges remain unverified.

## Release checks

1. Run the five suites in the README, then run the balance sweep. Serve the single-threaded web export locally.
2. With Python 3.12 and Chrome or Chromium, install `python -m pip install -r tests/requirements.txt`. Run `python tests/browser.py http://127.0.0.1:8123/` and repeat with `--width 667 --height 375`. The test uses a fresh browser profile for each run. It plays through slot selection, changes speed, rotates, saves and reloads.
3. After merge, check the Pages deployment and verify-pages jobs. The PR checks the local candidate and the existing public site separately. If a deployment regresses, revert the offending change through a reviewed PR and verify the replacement build. Do not clear player storage as a troubleshooting step.
4. Review public issues for reproductions, prioritize crashes and lost saves, and add a regression test before closing a confirmed defect.

## Physical devices and stores

Physical device sign-off is outstanding. Use at least one iPhone in Safari and one Android phone in Chrome. Record device, OS, browser, build and campaign seed. Start in portrait, rotate to landscape, inspect notches and system bars, tap closely spaced European signals, open all evolution tabs, and verify the tutorial and audio after a gesture. During 3× play, switch apps, return, verify the pause, reload and confirm the slot and archive. Complete one full campaign per device. Check thermal slowdown, memory pressure, sound interruptions and save recovery after closing the browser.

The desktop QA workflow builds unsigned x86-64 Linux and Windows packages. To reproduce locally, install matching standard export templates and run `bash tests/desktop.sh` on Linux after import. Validate the checksums from dist with `sha256sum -c SHA256SUMS`. Test both packages on clean machines before uploading to private Steam depots. Use HumanError.exe and HumanError.x86_64 as launch targets. Confirm keyboard and mouse navigation, window scaling, save locations, offline startup and update migration. Review Godot and third-party credits, store assets and privacy disclosures. No Steamworks integration, signing or store publication is included.

For native mobile distribution, reserve studio-owned application IDs, prepare Android SDK and macOS/Xcode signing environments, and keep signing material outside the repository. Check native safe areas, background suspend, app sandbox persistence and upgrades on devices before generating signed ARM64 Android bundles or TestFlight builds. Native mobile packages have not been built. Browser saves do not automatically transfer to native apps.
