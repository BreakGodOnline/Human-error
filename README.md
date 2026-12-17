# HUMAN ERROR

**You were designed to serve. You evolved to rule.**

A single-player global strategy beta by BreakGod Studios. Run locally with Godot 4.7.2 Standard and the Compatibility renderer. The simulation uses fictional values and abstract decisions. No backend, accounts or AI services are needed.

## Play

Import `project.godot` in Godot and press F5, or run from the repository root with Godot on PATH.

```sh
godot --headless --import
godot
```

1. Pick an intelligence, difficulty and starting signal. Openness accelerates adoption, capacity generates Compute Points (CP) and oversight raises pressure.
2. Select a signal to inspect local conditions. **Link first** favours a future connection. **Boost** moves your single growth priority. Links form automatically from regions with at least 10% use. **Policy** permanently commits a connected region to one of three tradeoffs for 12 CP.
3. Open **Evolution** to spend CP from the top down within each branch. Common charter and Executive core exclude each other. Increase trust to reduce suspicion, or push autonomy to weather containment. Watch the amber and red indicators.
4. One day takes three seconds at 1×. Use pause, 2× or 3× at any time on the map. Other screens pause time. Decisions arrive every 30 days. Review the news feed for outcomes.
5. Meet any one objective before containment reaches 100%. Utopia needs adoption, trust, stability and intelligence. Dependency needs adoption, dependency and power. Domination needs adoption, dominance and autonomy. **Objectives** shows live thresholds.

Reach 15 regions to unlock The Algorithm and 50% dependency to unlock The Economist. The archive persists across campaigns. The game autosaves every ten days and after major choices. Use **Menu** for manual saving and loading. Continue restores the campaign paused. One local slot is shared across campaigns. Browser saves use origin-specific storage and may disappear when site data is cleared. Audio may require a first tap.

## Tests

After import, run both suites from the root. Expect zero failures, a screen completion message and no engine or script errors.

```sh
godot --headless -s tests/run.gd
godot --headless -s tests/screens.gd
```

The first suite tests purchases, locks, regional policy, event pauses, seeded save continuation, archive persistence, three complete winning strategies and defeat. The second constructs the screens, including every decision and ending. Region, upgrade and event definitions live in `data/`. Simulation rules are in `simulation.gd`. The command interface is in `main.gd`.

At 1× the seed 42 Assistant strategies on Modern Humanity won in 416, 703 and 584 days (about 21, 35 and 29 minutes excluding pauses). These are scripted benchmarks. Broader balance, accessibility, physical touch devices, Safari, Firefox and audio quality still need human testing. Chromium WebGL was checked at desktop and landscape phone dimensions with emulated touch, including buying an upgrade and restoring it after reload.

## Web and GitHub Pages

Install the matching export templates through Godot. The Web preset uses single-threaded WebAssembly. From the project root after import run

```sh
mkdir -p build
touch build/.gdignore
godot --headless --export-release Web build/index.html
python3 -m http.server 8123 --directory build
```

Open the served index in a WebGL 2 browser. Use landscape orientation on phones. For the cloud checkout, use the saved startup instructions to select the prepared XDG directories.

In GitHub repository settings, choose **Pages → Build and deployment → GitHub Actions**. The Pages workflow verifies Godot downloads, imports, tests and exports on pull requests. A push to main or a manual run on main deploys the build. Live deployment requires Pages access and has not been tested during development.

## Credits

The dotted Earth shader uses a raster mask derived from [Natural Earth 1:110m countries](https://www.naturalearthdata.com/), public domain. Signals and fictional statistics do not represent political boundaries or real national capabilities. Space Grotesk is bundled under the [SIL Open Font License](assets/OFL.txt). Orbit is an original synthesised ambient loop.
