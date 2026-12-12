# JUCE-MCP

A generator shell for building JUCE audio plugins from natural-language
prompts with Claude Code (or any compatible coding agent) — from a plain
description, by pointing at an arXiv paper and its companion GitHub repo, or
targeting Unity's native audio plugin format in addition to VST3/AU/Standalone.

Clone it, initialize the required submodules, open Claude Code inside it, and
ask for a plugin. Generated plugin projects are local build artifacts,
scaffolded as sibling directories one level up from this repo (see
[Generating a plugin](https://github.com/cerkut/SMC-JUCE-MCP#generating-a-plugin) below).
Works on macOS, Windows, and Linux.

## Quick start

```bash
git clone https://github.com/cerkut/SMC-JUCE-MCP.git
cd SMC-JUCE-MCP
git submodule update --init JUCE-Plugin-Starter juce-agent-toolkit
uv venv .libtorch-venv && uv pip install --python .libtorch-venv/bin/python torch  # one-time, for neural-FX plugins (Windows: .libtorch-venv\Scripts\python.exe)
```
Then open Claude Code in this directory and describe the plugin you want —
see "Generating a plugin" below.

## What's in this repo

| Path | What it is |
|---|---|
| `JUCE-Plugin-Starter/` (submodule, required) | The CMake/JUCE cross-platform plugin scaffold template (macOS/Windows/Linux, AU/AUv3/VST3/CLAP/Standalone/Unity). New plugins are scaffolded from this. |
| `juce-agent-toolkit/` (submodule, required) | Portable build/release workflow scripts — `shared/scripts/create_project.py` (scaffolding), `build_release.py`, and related tooling used to build, test, sign, and package a plugin. |
| `CLAUDE.md` | Instructions for Claude Code: the generation paths, the canonical cross-platform CMake snippets, and how this project's graphify knowledge graph works. |
| `.graphifyignore` | Excludes generated plugins and large vendored/optional submodules from graphify indexing. |
| `scripts/run_pluginval.sh` | Validates a built plugin (VST3/AU/CLAP) with [Tracktion/pluginval](https://github.com/Tracktion/pluginval); auto-downloads a pinned pluginval release if none is on `PATH`. See "Plugin validation with pluginval" in CLAUDE.md. |
| `matlab/examples/` | MATLAB audio plugin examples: `StereoWidth.m` (pure MATLAB) and `SoftClipPlugin/` (calls C code via `coder.ceval`). Workflow in CLAUDE.md, "MATLAB audio plugins". |
| `matlab/REFERENCES.md` | Compressor and envelope-follower DSP references (Giannoulis, Floru, Abel/Berners, Gerat, Najnudel, Chowdhury). |
| `.github/workflows/pluginval.yml` | Manually-triggered CI job running `scripts/run_pluginval.sh` against a given plugin path. |

Anything you generate (e.g. a new `pesto-pitch-tracker/` directory) is
scaffolded as a sibling of this repo, one level up — it's output, not part
of the generator, and living outside this working tree means it never needs
a `.gitignore` entry here.

## Prerequisites

Install [uv](https://docs.astral.sh/uv/) first — used for all Python tooling
in this repo (the libtorch venv, graphify) instead of plain `pip`:

```bash
# macOS / Linux
curl -LsSf https://astral.sh/uv/install.sh | sh
# Windows (PowerShell)
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

Then, per platform:

- **macOS**: Xcode Command Line Tools at minimum (`xcode-select --install`).
  A full Xcode install lets you use the `-G Xcode` generator; without it, use
  `-G Ninja` directly (see Building, below). CMake/Ninja: `brew install cmake ninja`.
- **Windows**: Visual Studio 2022 (Community or Build Tools) with the C++
  workload, plus CMake/Ninja via `winget install cmake ninja` — or run
  `JUCE-Plugin-Starter/scripts/dependencies.sh` from Git Bash/WSL once that
  submodule is initialized, which handles this automatically.
- **Linux**: `sudo apt install cmake ninja-build clang libxi-dev libegl-dev`
  plus JUCE's other library dependencies — or run
  `JUCE-Plugin-Starter/scripts/dependencies.sh`, which installs everything
  needed in one pass. `libxi-dev`/`libegl-dev` are required as of JUCE 9
  (XInput enabled by default; Linux OpenGL context creation moved from GLX
  to EGL) — see "JUCE version: 9.0.3" in CLAUDE.md.
- **[graphify](https://github.com/safishamsi/graphify)** — used for the
  arXiv-paper/companion-repo generation path (see below); auto-installed by
  its own Claude Code skill on first use if you have one configured, or
  `uv tool install graphifyy` (plain `pip install graphifyy` also works if
  you'd rather not use uv here).

## One-time setup: libtorch

Neural-FX plugins link against libtorch. There's no official libtorch C++
binary for Apple Silicon, so a generated plugin's `CMakeLists.txt` looks for
the libtorch bundled inside a `pip install torch` wheel instead (it ships
proper CMake config files) — this also happens to be the most portable
approach on Windows/Linux, so it's used everywhere, not just macOS:

```bash
uv venv .libtorch-venv
uv pip install --python .libtorch-venv/bin/python torch      # macOS / Linux
uv pip install --python .libtorch-venv\Scripts\python.exe torch  # Windows
```

Run this once at the repo root. Override the location with the
`TORCH_CMAKE_PREFIX_PATH` environment variable if you'd rather keep the venv
elsewhere. See `CLAUDE.md` for the canonical CMake snippet that locates this
venv's libtorch — it checks both Unix (`lib/pythonX.Y/site-packages/...`) and
Windows (`Lib/site-packages/...`) venv layouts.

## Generating a plugin

**From a prompt.** Describe the DSP/behavior you want. Claude scaffolds a new
project from `JUCE-Plugin-Starter` via `juce-agent-toolkit`'s creation
script, implements it, and builds/tests it. For example, asking for "a
real-time pitch tracker" is how Pesto Pitch Tracker (see below) got its
name and UI; the scaffolding step behind any such prompt looks like:

```bash
python3 juce-agent-toolkit/shared/scripts/create_project.py "Pesto Pitch Tracker" \
  --starter ./JUCE-Plugin-Starter \
  --destination-parent .. \
  --developer-name "Your Name"
```
`--destination-parent ..` scaffolds the new project as a sibling of this
repo rather than inside it — the convention this repo uses so generated
projects never need their own `.gitignore` entry here (see "What's in this
repo" above). (Windows note: this needs `python3` specifically on `PATH`,
not just `python` — see "Windows/Linux notes" below if it's not found.)

**From an arXiv paper + its code.** Point at a paper and its companion GitHub
repo — e.g. `arxiv:2309.02265` (PESTO: Pitch Estimation with
Self-supervised Transposition-equivariant Objective, extended in
`arxiv:2508.01488`) and its companion repo
[SonyCSLParis/pesto](https://github.com/SonyCSLParis/pesto) , and Claude
will: 
* ingest the paper and clone+ingest the repo into this project's
graphify knowledge graph,
* read the actual source to learn the model's real
calling convention (sample rate, statefulness, named methods), then
* scaffold and implement a plugin around it.

See `CLAUDE.md` for the exact graphify commands
and that pattern in more detail.

**Targeting Unity.** In addition to VST3/AU/Standalone, a generated plugin
can build as a Unity native audio plugin — no separate Unity SDK or Editor
install needed to build it (JUCE reimplements the necessary parts of Unity's
Native Audio Plugin API itself). Add `Unity` to the project's
`PLUGIN_FORMATS`/`FORMATS` list; see `CLAUDE.md` for the exact steps and a
sharp gotcha confirmed by an actual build: **the generated Unity C# glue
script uses `PRODUCT_NAME` verbatim as a C# class name, so a hyphenated
product name (e.g. the default `your-plugin-name` from the scaffolding
script) produces invalid C# and won't compile inside Unity** — use a
hyphen-free `PRODUCT_NAME` (e.g. `YourPluginName`) whenever Unity is in the
format list.

## Building a generated plugin

```bash
cd ../pesto-pitch-tracker      # scaffolded as a sibling of this repo — see above
export JUCE_TAG=9.0.3          # pin JUCE version; Windows (PowerShell): $env:JUCE_TAG = "9.0.3"
cmake -B build -G Ninja
cmake --build build --target PestoPitchTracker_Standalone
```

This is the cross-platform path (works identically on macOS/Windows/Linux
shells). Platform-specific alternatives, if you prefer them:
- **macOS**: `./scripts/generate_and_open_xcode.sh` (requires a full Xcode install, not just Command Line Tools)
- **Windows**: `.\scripts\build.ps1 standalone`
- **Linux**: `./scripts/build.sh standalone` (auto-detects Linux, uses Ninja)

## MATLAB audio plugins

MATLAB can generate VST3 plugins from `audioPlugin` classes, including
classes that call external C code through `coder.ceval`. Examples are in
`matlab/examples/`: `StereoWidth.m` (pure MATLAB) and `SoftClipPlugin/`
(`SoftClipPlugin.m` plus `softclip.{h,c}`). Background DSP references are in
`matlab/REFERENCES.md`.

```matlab
audioTestBench(StereoWidth)            % prototype and listen
validateAudioPlugin StereoWidth        % testbench + MEX check
generateAudioPlugin -vst3 StereoWidth  % writes StereoWidth.vst3 to the working directory
```

Then validate the generated binary with pluginval:

```bash
scripts/run_pluginval.sh ./StereoWidth.vst3
```

Requirements: MATLAB R2026b or later with the audio plugin toolbox and a supported C/C++
compiler (Xcode command-line tools on macOS, Visual Studio on Windows). For
the C-backed example, run `validateAudioPlugin SoftClipPlugin` from the
`matlab/examples/SoftClipPlugin/` folder so the source files are found.
Details and rules for C-backed plugins are in CLAUDE.md under "MATLAB audio
plugins".

## Windows/Linux notes

- `create_project.py` (in `juce-agent-toolkit`) shells out to `python3`
  specifically. On Windows, if only `python`/`py` are on `PATH`, either
  enable the Python installer's "Add python.exe to PATH" + a `python3.bat`
  shim, or run it from Git Bash/WSL, where `python3` is typically already
  aliased.
- Some of `JUCE-Plugin-Starter`'s helper scripts (e.g. `setup_visage.sh`) are
  POSIX shell scripts with no native Windows equivalent — run those from Git
  Bash or WSL if you need them; they're opt-in, not part of the core
  generation flow.
- The libtorch venv-detection CMake snippet (see `CLAUDE.md`) already handles
  both Unix and Windows venv layouts, so `find_package(Torch)` works the same
  way on all three platforms once the venv exists.

## Optional submodules

Not required for generation — initialize individually only if you want them locally:

```bash
git submodule update --init ai-enhanced-audio-book    # book source (already queryable via graphify without this)
git submodule update --init juce-docs-mcp-server       # JUCE class-docs MCP server (TypeScript/Node)
git submodule update --init JuceMCP-for-agents         # JUCE class-docs MCP server (Python)
```

- **[ai-enhanced-audio-book](https://github.com/yeeking/ai-enhanced-audio-book)** — source/example code from *Build AI-Enhanced Audio Plugins with C++* (Matthew Yee-King). Queryable via `graphify query` under the `ai-enhanced-audio-book` repo namespace even without initializing this submodule locally.
- **[juce-docs-mcp-server](https://github.com/danielraffel/juce-docs-mcp-server)** (TypeScript/Node) and **[JuceMCP-for-agents](https://github.com/stefbil/JuceMCP-for-agents)** (Python) — give an agent lookup access to JUCE class documentation.

Not included at all: **agent-skills** ([shortwavlabs/agent-skills](https://github.com/shortwavlabs/agent-skills)) — a Pure Data/plugdata patch-generation skill, a different (non-JUCE) audio environment.

## Extending

### Using [`book-to-skill`](https://github.com/virgiliojr94/book-to-skill)

`book-to-skill` converts a document (PDF, EPUB, or plain text) into a
structured Claude Code skill — extracting frameworks, techniques, and
reference material into chapter files an agent can load on demand, rather
than a plain summary. Point it at JUCE's own tutorials/reference material, a
DSP textbook, or any other audio-programming reference to produce a skill
that complements what the MCP servers above already provide (live class-doc
lookup vs. curated conceptual knowledge). Install it as a Claude Code skill
and run:

```
/book-to-skill <path-to-document> [skill-name-slug]
```

### Using [`graphify`](https://github.com/safishamsi/graphify)

`graphify` turns a folder of code and docs into a queryable knowledge
graph — community structure, cross-file relationships, and an honest
EXTRACTED/INFERRED/AMBIGUOUS audit trail. Run it against this repo, or
against a full JUCE checkout, to get a graph an agent can query directly
instead of re-reading source on every question:

```
uv tool install graphifyy
/graphify .
/graphify query "How does docs-source switching work?"
```

Wiring `graphify` into a project's `CLAUDE.md` (so an agent checks the graph
before raw grepping) is a one-time setup step described in the tool's own
skill instructions.

## License

Not yet chosen for this repo's own content. Each submodule is governed by its
own upstream license.
