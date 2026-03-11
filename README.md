# Blender Addon Dev Kit

A **one-time setup** and **reusable kit** for developing Blender add-ons and scripting against the Blender Python API (`bpy`). It gives you:

- **Build script** – Clone Blender source, check dependencies, build with Ninja + ccache (or your choice), optional install to Applications.
- **IDE-agnostic setup** – Same code style (EditorConfig) and bpy autocomplete in **VS Code**, **Cursor**, **PyCharm**, or any editor.
- **Works with any Blender** – Point at your built `Blender.app` / `blender.exe` or an official install; the kit configures stubs and paths so you don’t set things up again for each project.

Reference: [Blender Build Options](https://developer.blender.org/docs/handbook/building_blender/options/).

---

## What is shared vs local (.gitignore)

So the repo works on any PC without path conflicts:

- **Committed (shared):** `scripts/` (setup_addon_ide.sh, build_blender.sh, sample_addon.py), `.editorconfig`, `README.md`, `CONTRIBUTING.md`, `.gitignore`. This is the code needed to make the setup work.
- **Ignored (local/generated):** `venv/`, `.vscode/settings.json`, `.cursor/`, `Blender-Dev.code-workspace`, `Addon-Dev.code-workspace`, `pyrightconfig.json`, `.blender-addon-dev-kit.md`. These contain machine-specific paths or are created by the setup script on each machine.

**After cloning** on another Mac/PC, run the setup script once so it creates your local venv and IDE config:

```bash
cd /path/to/DevBlender   # or your addon project
./scripts/setup_addon_ide.sh --blender-app /Applications/Blender.app --with-demo --with-workspace
```

---

## Quick start (existing Blender)

If you already have Blender installed (e.g. `/Applications/Blender.app` or `blender.exe`):

```bash
cd /path/to/your/addon-project
/path/to/blender-addon-dev-kit/scripts/setup_addon_ide.sh --blender-app /Applications/Blender.app
```

Then open the project in your IDE; bpy autocomplete and code style will apply.

---

## One-command full setup (completion, EditorConfig, .vscode, workspace, demo addon)

You can **copy only** `scripts/setup_addon_ide.sh` to any folder (or run it from the kit). With the right arguments it sets up everything this project has: completion (fake-bpy-module), EditorConfig, `.vscode` (and optionally `.cursor`), a `.code-workspace` file, and a **demo addon** you can run in Blender to verify the setup.

**From an empty project directory:**

```bash
cd /path/to/my-new-addon
/path/to/blender-addon-dev-kit/scripts/setup_addon_ide.sh \
  --blender-app /Applications/Blender.app \
  --with-demo \
  --with-workspace \
  --with-cursor
```

This creates:

- **venv** with fake-bpy-module → bpy autocomplete
- **.editorconfig** → same code style in any IDE
- **.vscode/settings.json** → Python interpreter + extraPaths (and Cursor uses this too)
- **.cursor/settings.json** → Cursor-specific copy of the same (if `--with-cursor`)
- **Addon-Dev.code-workspace** → open this in VS Code/Cursor for the right interpreter and paths
- **scripts/sample_addon.py** → demo addon: run in Blender (Scripting workspace → Run Script) or install as addon

Then open the folder (or `Addon-Dev.code-workspace`) in VS Code, Cursor, or PyCharm; run the demo addon in Blender to confirm; then start your next addon from here.

**If you copy only the script** (no kit folder): the script embeds a default `.editorconfig` and the demo addon content, so it still writes everything. No need to copy the whole kit.

---

## Full flow: build Blender then configure IDE

1. **Build Blender** (clone, configure, build, optionally install):

   ```bash
   /path/to/blender-addon-dev-kit/scripts/build_blender.sh \
     --source-dir ~/dev/blender \
     --build-dir ~/dev/build_darwin \
     --target developer \
     --ninja --ccache \
     --install
   ```

2. **Configure your addon project for that Blender**:

   ```bash
   cd /path/to/your/addon-project
   /path/to/blender-addon-dev-kit/scripts/setup_addon_ide.sh \
     --blender-app ~/dev/build_darwin/bin/Blender.app
   ```

   Or after install:

   ```bash
   /path/to/blender-addon-dev-kit/scripts/setup_addon_ide.sh --blender-app /Applications/Blender.app
   ```

---

## What the scripts do

| Script | Purpose |
|--------|--------|
| `scripts/build_blender.sh` | Clone Blender from GitHub (if needed), check deps (cmake, ninja, ccache/sccache), run `make` with chosen target (e.g. `debug developer ccache ninja`), then optionally install to `/Applications` (macOS) or equivalent. |
| `scripts/setup_addon_ide.sh` | In your project dir: create venv, install fake-bpy-module, write `.editorconfig`, and IDE config (VS Code/Cursor + PyCharm) so bpy resolves and code style is consistent. Works with **any** Blender.app path. |

---

## Config when starting a new project (from a different directory)

Use the kit from **any** directory and with **any** IDE (VS Code, Cursor, PyCharm, etc.).

### 1. One-time: global bpy stubs (recommended)

So you don’t configure every project, use a **shared venv** and global editor settings:

- **Create shared venv once** (e.g. in the kit or in `~/.venvs/blender-addons`):

  ```bash
  python3 -m venv ~/.venvs/blender-addons
  ~/.venvs/blender-addons/bin/pip install fake-bpy-module-latest
  ```

- **Add to your editor’s user settings** (VS Code / Cursor: open User Settings JSON; PyCharm: see below):

  - **extraPaths** (or PyCharm “Add content root”) pointing to:
    - `~/.venvs/blender-addons/lib/python3.14/site-packages` (or your Python version)
  - **reportMissingModuleSource**: `none` (so stub-only `bpy` doesn’t show “could not be resolved from source”)

  Then in **any** new addon project you only open the folder; bpy autocomplete works. Optionally set the interpreter to `~/.venvs/blender-addons/bin/python` for that project.

### 2. Per-project: run the IDE setup script

From your **new project directory** (any path):

```bash
cd /path/to/my-new-addon
/path/to/blender-addon-dev-kit/scripts/setup_addon_ide.sh --blender-app /Applications/Blender.app
```

This creates in the current directory:

- `venv/` with fake-bpy-module
- `.editorconfig` (code style)
- `.vscode/settings.json` (and optional `.code-workspace`) for VS Code/Cursor
- PyCharm-friendly layout (venv + instructions in README or a small `pyrightconfig.json`)

So the “config you need” for a new project is: **run that one command** with your Blender app path.

### 3. IDE-specific notes

- **VS Code / Cursor**  
  - Use the `.vscode/settings.json` generated by `setup_addon_ide.sh`, or add the same `python.analysis.extraPaths` and `python.analysis.diagnosticSeverityOverrides.reportMissingModuleSource: "none"` in User Settings so every project gets bpy.  
  - Select interpreter: project `venv/bin/python` or the shared `~/.venvs/blender-addons/bin/python`.

- **PyCharm**  
  - Add the venv as Project Interpreter (existing venv: point to `venv/bin/python` or `~/.venvs/blender-addons/bin/python`).  
  - Mark the venv’s `site-packages` (or the folder containing `bpy`) as **Sources** so PyCharm resolves `bpy`.  
  - In **Settings → Editor → Inspections → Python** you can suppress “Module has no member” / unresolved for `bpy` if needed; the stubs provide completion.

- **Any editor**  
  - `.editorconfig` in the kit (and copied by the script) keeps indentation, line endings, and basic style consistent across editors.

---

## Build script usage (`build_blender.sh`)

Run from the kit (or with paths pointing at the kit). The script detects OS (macOS, Linux, Windows via Git Bash/WSL) and uses the right make targets and cache tool.

```bash
./scripts/build_blender.sh [OPTIONS]
```

**Options:**

| Option | Description |
|--------|-------------|
| `--source-dir DIR` | Directory for Blender source (clone if missing). Default: `../blender` relative to script. |
| `--build-dir DIR` | Out-of-source build directory. Default: `../build_<platform>`. |
| `--target TARGET` | Build target: `default`, `lite`, `release`, `headless`, `bpy`, `debug`, `developer`. Can combine: e.g. `debug developer`. |
| `--ninja` | Use Ninja generator (faster builds). |
| `--ccache` | Use ccache (macOS/Linux). |
| `--sccache` | Use sccache (Windows, with Ninja). |
| `--install` | After build, prompt to install Blender to Applications (macOS) or system-equivalent. |
| `--no-clone` | Skip clone; use existing `--source-dir`. |
| `--blender-repo URL` | Blender repo to clone. Default: `https://github.com/blender/blender.git`. |

**Examples:**

```bash
# Developer build with Ninja + ccache, then install
./scripts/build_blender.sh --target "debug developer" --ninja --ccache --install

# Release build with Ninja
./scripts/build_blender.sh --target release --ninja --build-dir ~/dev/build_darwin

# Lite build (minimal deps)
./scripts/build_blender.sh --target lite --source-dir ~/dev/blender
```

The script checks for: `git`, `cmake`, `ninja` (if `--ninja`), `ccache` (if `--ccache`), and on Windows `sccache` (if `--sccache`). It then runs `make <target> [ninja] [ccache|sccache]` from the Blender source dir (creating the build dir as per Blender docs).

---

## IDE setup script usage (`setup_addon_ide.sh`)

Run from your **addon project directory** (the directory that will contain your addon code):

```bash
/path/to/blender-addon-dev-kit/scripts/setup_addon_ide.sh --blender-app /path/to/Blender.app
```

**Options:**

| Option | Description |
|--------|-------------|
| `--blender-app PATH` | Path to Blender.app (macOS) or directory containing `blender.exe` (Windows). Used for Python version and optional extraPaths. |
| `--project-dir DIR` | Project root. Default: current directory. |
| `--venv PATH` | Use existing venv instead of creating one. |
| `--no-venv` | Skip venv; only write config (e.g. use global venv). |
| `--no-editorconfig` | Do not write `.editorconfig`. |
| `--no-vscode` | Do not write `.vscode/settings.json`. |
| `--no-pyright` | Do not write `pyrightconfig.json`. |
| `--with-demo` | Add `scripts/sample_addon.py` (demo addon to run in Blender). |
| `--with-workspace` | Create `Addon-Dev.code-workspace` for VS Code/Cursor. |
| `--with-cursor` | Also write `.cursor/settings.json` for Cursor IDE. |

Generated config uses the **actual** Blender path you pass, so it works with any Blender.app or build.

---

## EditorConfig

The kit includes an `.editorconfig` so all IDEs (VS Code, PyCharm, Cursor, etc.) share the same style:

- Indent: spaces, 4 for Python and C/C++
- Charset: UTF-8
- Trim trailing whitespace, final newline

Copy it into new projects via `setup_addon_ide.sh` or manually. See [editorconfig.org](https://editorconfig.org/).

---

## New project in another folder

From **any** folder (not inside the kit):

```bash
cd /path/to/your/new-addon-project
/path/to/blender-addon-dev-kit/scripts/setup_addon_ide.sh --blender-app /Applications/Blender.app
```

This creates `venv/`, `.editorconfig`, `.vscode/settings.json`, `pyrightconfig.json`, and `.blender-addon-dev-kit.md`. Open the folder in your IDE; no per-project config needed beyond that one command.

---

## Directory layout (kit)

```
blender-addon-dev-kit/
├── README.md                 # This file
├── .editorconfig             # Shared code style
├── Blender-Dev.code-workspace # Optional multi-root workspace (Blender source + build + config)
├── .vscode/
│   └── settings.json         # Example VS Code/Cursor settings (can be overwritten by setup script)
├── scripts/
│   ├── build_blender.sh      # Clone, deps, make, optional install
│   ├── setup_addon_ide.sh    # IDE + venv setup for any Blender.app
│   └── sample_addon.py       # Sample addon for testing bpy
├── pyrightconfig.json        # Example Pyright (stub-friendly)
└── venv/                     # Optional project venv (or use shared ~/.venvs/blender-addons)
```

---

## Requirements

- **Build script:** `git`, `cmake`, C/C++ toolchain. Optional: `ninja`, `ccache` (macOS/Linux), `sccache` (Windows).
- **IDE setup:** `python3`, `pip`. Blender can be any install or your own build.

---

## Contributing to Blender

When you use this kit to **create add-ons**, **fix Blender bugs**, or contribute to core/libraries, follow the **Blender project’s contributing rules**.

See **[CONTRIBUTING.md](CONTRIBUTING.md)** in this repo for a short checklist and links. The authoritative source is the Blender Developer Handbook:

- [Contributing Code](https://developer.blender.org/docs/handbook/contributing/) – process, guidelines, ingredients of a PR, finding reviewers.
- [Pull Requests](https://developer.blender.org/docs/handbook/contributing/pull_requests/) – how to submit.
- [Python Style Guide](https://developer.blender.org/docs/handbook/guidelines/python_style_guide/) – for add-ons.
- [Add-on Guidelines](https://developer.blender.org/docs/handbook/extensions/addons/guidelines/) – add-on quality and hosting.

---

## References

- [Blender Build Options](https://developer.blender.org/docs/handbook/building_blender/options/) – build targets, Ninja, ccache/sccache, developer/debug.
- [Blender Python API](https://docs.blender.org/api/current/) – bpy documentation.
- [fake-bpy-module](https://github.com/nutti/fake-bpy-module) – type stubs for bpy used by this kit.
