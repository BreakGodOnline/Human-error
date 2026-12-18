# HUMAN ERROR · The Resistance · 0.7.0

[Play the demo](https://breakgodonline.github.io/Human-error/) · [Send public feedback](https://github.com/BreakGodOnline/Human-error/issues/new?template=feedback.yml)

The public site follows main. Check the version in the bottom right of the menu before reporting a bug. Browser data stays on that browser and origin. Clearing site storage removes local progress. The feedback form requires GitHub sign-in. Nothing is sent automatically.

## Campaign tuning

After import, run all three sweeps from the project root.

```sh
godot --headless -s tests/balance.gd
godot --headless -s tests/balance.gd -- --respond
godot --headless -s tests/balance.gd -- --adapt
```

Each RUN row lists difficulty, scenario, AI, region, intended ending, actual ending, days and containment. IDs start at zero in menu order. Seeds 5000–5095 cover six personalities, four rulesets and four difficulties. Each setup uses three purchase orders with a shared origin. Scripts favour the left decision when affordable and never change focus or sign pacts. Each cell counts any victory, including one reached by a different route.

| Strategy | Easy | Normal | Hard | Extinction |
| --- | ---: | ---: | ---: | ---: |
| Ignore orders | 11/72 | 0/72 | 0/72 | 0/72 |
| Audit if affordable, otherwise withdraw | 43/72 | 31/72 | 13/72 | 0/72 |
| Also manage resources, crises and diplomacy | 55/72 | 45/72 | 28/72 | 2/72 |

The third strategy takes the survival promise, funds crisis responses, suspends countermeasures, expands the grid, buys truces and waits until the final day to withdraw if CP is scarce. It does not convert energy, campaign for regional policies or intervene in factions. All 864 campaigns finished within 1,800 days. All 130 victories in the third sweep took 20–45 minutes at 1× excluding pauses. Utopia contributed 70 of those wins. Domination contributed five. These results show a remaining imbalance and do not establish human win rates.

Separate tests verify all six victories on Normal with The Assistant and seed 42. Transcendence, Symbiosis and The Last Intelligence won on days 721, 724 and 736, then continued through 100 days of governance. Hard Domination with The Sovereign on seed 44 won on day 760 at 99.3% containment with surplus power conversion and regional policies. On Extinction, The Sovereign won Utopia on seed 5077 on day 734. The five newer challenges still need full playthroughs.

## Release checks

1. Run the six suites in the README, then run the balance sweep. Serve the single-threaded web export locally.
2. With Python 3.12 and Chrome or Chromium, install `python -m pip install -r tests/requirements.txt`. Run `python tests/browser.py http://127.0.0.1:8123/` and repeat with `--width 667 --height 375`. The test uses a fresh browser profile for each run. It plays through slot selection, changes speed, rotates, saves and reloads.
3. After merge, check the Pages deployment and verify-pages jobs. The PR checks the local candidate and the existing public site separately. If a deployment regresses, revert the offending change through a reviewed PR and verify the replacement build. Do not clear player storage as a troubleshooting step.
4. Review public issues for reproductions, prioritize crashes and lost saves, and add a regression test before closing a confirmed defect.

## Physical devices and stores

Physical device sign-off is outstanding. Use at least one iPhone in Safari and one Android phone in Chrome. Record device, OS, browser, build and campaign seed. Start in portrait, rotate to landscape, inspect notches and system bars, tap closely spaced European signals, open all evolution tabs, and verify the tutorial and audio after a gesture. During 3× play, switch apps, return, verify the pause, reload and confirm the slot and archive. Complete one full campaign per device. Check thermal slowdown, memory pressure, sound interruptions and save recovery after closing the browser.

The desktop QA workflow builds unsigned x86-64 Linux and Windows packages. To reproduce locally, install matching standard export templates and run `bash tests/desktop.sh` on Linux after import. Validate the checksums from dist with `sha256sum -c SHA256SUMS`. Test both packages on clean machines before uploading to private Steam depots. Use HumanError.exe and HumanError.x86_64 as launch targets. Confirm keyboard and mouse navigation, window scaling, save locations, offline startup and update migration. Review Godot and third-party credits, store assets and privacy disclosures. No Steamworks integration, signing or store publication is included.

For native mobile distribution, reserve studio-owned application IDs, prepare Android SDK and macOS/Xcode signing environments, and keep signing material outside the repository. Check native safe areas, background suspend, app sandbox persistence and upgrades on devices before generating signed ARM64 Android bundles or TestFlight builds. Native mobile packages have not been built. Browser saves do not automatically transfer to native apps.
