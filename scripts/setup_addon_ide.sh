#!/usr/bin/env bash
# Blender Addon Dev Kit – IDE setup for any Blender.app / blender.exe
# Creates venv with fake-bpy-module, .editorconfig, .vscode/.cursor, pyrightconfig.json,
# optional .code-workspace and demo addon. Works when run from the kit or when this script
# is copied standalone (uses embedded .editorconfig and demo addon).
# Usage: run from your addon project dir, or pass --project-dir.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# When script is inside a kit: KIT_ROOT = parent of directory containing script
# When script is copied alone: SCRIPT_DIR has no sibling .editorconfig
KIT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

BLENDER_APP=""
PROJECT_DIR=""
VENV_PATH=""
NO_VENV=false
SKIP_EDITORCONFIG=false
SKIP_VSCODE=false
SKIP_PYRIGHT=false
WITH_DEMO=false
WITH_WORKSPACE=false
WITH_CURSOR=false

# -----------------------------------------------------------------------------
# Usage
# -----------------------------------------------------------------------------
usage() {
  cat <<EOF
Usage: $(basename "$0") --blender-app PATH [OPTIONS]

Set up IDE and bpy stubs for Blender addon development. Run from your addon project
directory, or set --project-dir. Works with any Blender.app (macOS) or blender.exe (Windows).

Options:
  --blender-app PATH   Path to Blender.app (macOS) or directory containing blender.exe (Windows).
  --project-dir DIR    Project root. Default: current directory.
  --venv PATH          Use existing venv instead of creating one in project.
  --no-venv            Do not create or use venv; only write config (use global venv).
  --no-editorconfig    Do not write .editorconfig.
  --no-vscode          Do not write .vscode/settings.json.
  --no-pyright         Do not write pyrightconfig.json.
  --with-demo          Add a demo addon (scripts/sample_addon.py) you can run in Blender.
  --with-workspace     Create Addon-Dev.code-workspace for VS Code/Cursor.
  --with-cursor        Also write .cursor/settings.json (Cursor IDE).
  -h, --help           Show this help.

Example (full setup like the kit):
  $(basename "$0") --blender-app /Applications/Blender.app --with-demo --with-workspace --with-cursor

Example (minimal):
  cd /path/to/my-addon
  $(basename "$0") --blender-app /Applications/Blender.app
EOF
}

# -----------------------------------------------------------------------------
# Parse arguments
# -----------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --blender-app)     BLENDER_APP="$2"; shift 2 ;;
    --project-dir)     PROJECT_DIR="$2"; shift 2 ;;
    --venv)            VENV_PATH="$2";   shift 2 ;;
    --no-venv)         NO_VENV=true;    shift ;;
    --no-editorconfig) SKIP_EDITORCONFIG=true; shift ;;
    --no-vscode)       SKIP_VSCODE=true; shift ;;
    --no-pyright)      SKIP_PYRIGHT=true; shift ;;
    --with-demo)       WITH_DEMO=true;  shift ;;
    --with-workspace)  WITH_WORKSPACE=true; shift ;;
    --with-cursor)     WITH_CURSOR=true; shift ;;
    -h|--help)         usage; exit 0 ;;
    *)                 echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
  esac
done

if [[ -z "$BLENDER_APP" ]]; then
  echo "Error: --blender-app is required." >&2
  usage >&2
  exit 1
fi

# Resolve project dir
if [[ -z "$PROJECT_DIR" ]]; then
  PROJECT_DIR="$(pwd)"
fi
PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)"

# Resolve Blender path (may be .app or dir with blender.exe)
BLENDER_PYTHON_MODULES=""
BLENDER_PYTHON_VERSION=""
if [[ -d "$BLENDER_APP" ]]; then
  if [[ "$(basename "$BLENDER_APP")" == *.app ]]; then
    # macOS: .../Blender.app/Contents/Resources/<ver>/scripts/modules
    for rel in "Contents/Resources/5.2" "Contents/Resources/4.2" "Contents/Resources/4.1" "Contents/Resources/4.0"; do
      if [[ -d "$BLENDER_APP/$rel/scripts/modules" ]]; then
        BLENDER_PYTHON_MODULES="$BLENDER_APP/$rel/scripts/modules"
        BLENDER_PYTHON_VERSION="$(basename "$(dirname "$(dirname "$BLENDER_PYTHON_MODULES")")")"
        break
      fi
    done
  else
    # Directory containing blender.exe (Windows/Linux portable)
    for rel in "5.2/scripts/modules" "4.2/scripts/modules" "4.1/scripts/modules"; do
      if [[ -d "$BLENDER_APP/$rel" ]]; then
        BLENDER_PYTHON_MODULES="$(cd "$BLENDER_APP/$rel" && pwd)"
        BLENDER_PYTHON_VERSION="$(echo "$rel" | cut -d/ -f1)"
        break
      fi
    done
  fi
fi

if [[ -z "$BLENDER_PYTHON_MODULES" ]]; then
  echo "Warning: Could not find Blender Python scripts/modules under $BLENDER_APP (optional for stubs)." >&2
fi

# -----------------------------------------------------------------------------
# Venv
# -----------------------------------------------------------------------------
STUB_SITE_PACKAGES=""
if ! "$NO_VENV"; then
  if [[ -n "$VENV_PATH" ]]; then
    if [[ ! -d "$VENV_PATH" ]]; then
      echo "Error: Venv not found: $VENV_PATH" >&2
      exit 1
    fi
    VENV_PATH="$(cd "$VENV_PATH" && pwd)"
  else
    VENV_PATH="$PROJECT_DIR/venv"
    if [[ ! -d "$VENV_PATH" ]]; then
      echo "Creating venv at $VENV_PATH ..."
      python3 -m venv "$VENV_PATH"
    fi
  fi
  # Install/upgrade fake-bpy-module
  echo "Installing fake-bpy-module in venv ..."
  "$VENV_PATH/bin/pip" install --upgrade pip -q
  "$VENV_PATH/bin/pip" install fake-bpy-module-latest -q
  PYVER="$("$VENV_PATH/bin/python" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
  STUB_SITE_PACKAGES="$VENV_PATH/lib/python$PYVER/site-packages"
  if [[ ! -d "$STUB_SITE_PACKAGES" ]]; then
    STUB_SITE_PACKAGES="$VENV_PATH/lib/python"*"/site-packages"
    STUB_SITE_PACKAGES="$(echo $STUB_SITE_PACKAGES)"
  fi
  echo "bpy stubs: $STUB_SITE_PACKAGES"
else
  echo "Skipping venv (use global venv or set --venv)."
  if [[ -d "$PROJECT_DIR/venv" ]]; then
    PYVER="$("$PROJECT_DIR/venv/bin/python" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")' 2>/dev/null)" || true
    STUB_SITE_PACKAGES="$PROJECT_DIR/venv/lib/python$PYVER/site-packages"
  fi
fi

# -----------------------------------------------------------------------------
# .editorconfig (from kit or embedded so script works when copied alone)
# -----------------------------------------------------------------------------
write_editorconfig() {
  cat > "$PROJECT_DIR/.editorconfig" <<'EDITORCONFIG_EOF'
# Blender Addon Dev Kit – shared code style
# https://editorconfig.org
root = true

[*]
charset = utf-8
end_of_line = lf
insert_final_newline = true
trim_trailing_whitespace = true

[*.{py,pyi}]
indent_style = space
indent_size = 4

[*.{c,cc,cpp,h,hh,hpp,inl}]
indent_style = space
indent_size = 2

[*.{cmake,txt,md,json,yaml,yml,sh}]
indent_style = space
indent_size = 2

[Makefile]
indent_style = tab
EDITORCONFIG_EOF
}

if ! "$SKIP_EDITORCONFIG"; then
  if [[ -f "$KIT_ROOT/.editorconfig" ]]; then
    cp "$KIT_ROOT/.editorconfig" "$PROJECT_DIR/.editorconfig"
  else
    write_editorconfig
  fi
  echo "Wrote .editorconfig"
fi

# -----------------------------------------------------------------------------
# Demo addon (scripts/sample_addon.py) – from kit or embedded
# -----------------------------------------------------------------------------
if "$WITH_DEMO"; then
  DEMO_DIR="$PROJECT_DIR/scripts"
  mkdir -p "$DEMO_DIR"
  if [[ -f "$KIT_ROOT/scripts/sample_addon.py" ]]; then
    cp "$KIT_ROOT/scripts/sample_addon.py" "$DEMO_DIR/sample_addon.py"
  else
    cat > "$DEMO_DIR/sample_addon.py" <<'SAMPLE_ADDON_EOF'
# Sample Blender addon – run in Blender: Scripting workspace > Run Script, or install as addon.

bl_info = {
    "name": "Sample Dev Addon",
    "author": "Dev",
    "version": (1, 0),
    "blender": (5, 2, 0),
    "location": "View3D > Sidebar",
    "description": "Sample addon for testing bpy autocomplete",
    "category": "Development",
}

import bpy
from bpy.types import Operator, Panel
from bpy.props import FloatProperty


class SAMPLE_OT_hello(Operator):
    bl_idname = "sample.hello"
    bl_label = "Say Hello"
    bl_options = {"REGISTER", "UNDO"}

    def execute(self, context):
        self.report({"INFO"}, "Hello from sample addon")
        return {"FINISHED"}


class SAMPLE_PT_panel(Panel):
    bl_label = "Dev Sample"
    bl_idname = "SAMPLE_PT_panel"
    bl_space_type = "VIEW_3D"
    bl_region_type = "UI"
    bl_category = "Dev"

    def draw(self, context):
        layout = self.layout
        layout.operator("sample.hello", text="Hello")


classes = (SAMPLE_OT_hello, SAMPLE_PT_panel)


def register():
    for c in classes:
        bpy.utils.register_class(c)


def unregister():
    for c in reversed(classes):
        bpy.utils.unregister_class(c)


if __name__ == "__main__":
    register()
SAMPLE_ADDON_EOF
  fi
  echo "Wrote scripts/sample_addon.py (demo addon – run in Blender)"
fi

# -----------------------------------------------------------------------------
# .vscode/settings.json (VS Code / Cursor)
# -----------------------------------------------------------------------------
if ! "$SKIP_VSCODE"; then
  BUILD_EXTRA_PATHS=""
  if [[ -n "$STUB_SITE_PACKAGES" ]]; then
    BUILD_EXTRA_PATHS="\"$STUB_SITE_PACKAGES\""
  fi
  if [[ -n "$BLENDER_PYTHON_MODULES" ]]; then
    [[ -n "$BUILD_EXTRA_PATHS" ]] && BUILD_EXTRA_PATHS="$BUILD_EXTRA_PATHS, "
    BUILD_EXTRA_PATHS="$BUILD_EXTRA_PATHS\"$BLENDER_PYTHON_MODULES\""
  fi
  if [[ -z "$BUILD_EXTRA_PATHS" ]]; then
    BUILD_EXTRA_PATHS=""
  fi
  EXTRA_PATHS="[$BUILD_EXTRA_PATHS]"
  mkdir -p "$PROJECT_DIR/.vscode"
  VSCODE_SETTINGS="$PROJECT_DIR/.vscode/settings.json"
  if [[ -n "$VENV_PATH" ]]; then
    cat > "$VSCODE_SETTINGS" <<EOF
{
  "python.defaultInterpreterPath": "$VENV_PATH/bin/python",
  "python.analysis.extraPaths": $EXTRA_PATHS,
  "python.analysis.typeCheckingMode": "off",
  "python.analysis.diagnosticSeverityOverrides": {
    "reportMissingModuleSource": "none",
    "reportInvalidTypeForm": "none"
  },
  "cursorpyright.analysis.extraPaths": $EXTRA_PATHS,
  "cursorpyright.analysis.typeCheckingMode": "off",
  "cursorpyright.analysis.diagnosticSeverityOverrides": {
    "reportMissingModuleSource": "none"
  }
}
EOF
  else
    cat > "$VSCODE_SETTINGS" <<EOF
{
  "python.analysis.extraPaths": $EXTRA_PATHS,
  "python.analysis.typeCheckingMode": "off",
  "python.analysis.diagnosticSeverityOverrides": {
    "reportMissingModuleSource": "none",
    "reportInvalidTypeForm": "none"
  },
  "cursorpyright.analysis.extraPaths": $EXTRA_PATHS,
  "cursorpyright.analysis.typeCheckingMode": "off",
  "cursorpyright.analysis.diagnosticSeverityOverrides": {
    "reportMissingModuleSource": "none"
  }
}
EOF
  fi
  echo "Wrote .vscode/settings.json"
fi

# -----------------------------------------------------------------------------
# .cursor/settings.json (Cursor IDE – same as .vscode when --with-cursor)
# -----------------------------------------------------------------------------
if "$WITH_CURSOR" && [[ -n "$STUB_SITE_PACKAGES" || -n "$BLENDER_PYTHON_MODULES" ]]; then
  BUILD_CURSOR_PATHS=""
  if [[ -n "$STUB_SITE_PACKAGES" ]]; then
    BUILD_CURSOR_PATHS="\"$STUB_SITE_PACKAGES\""
  fi
  if [[ -n "$BLENDER_PYTHON_MODULES" ]]; then
    [[ -n "$BUILD_CURSOR_PATHS" ]] && BUILD_CURSOR_PATHS="$BUILD_CURSOR_PATHS, "
    BUILD_CURSOR_PATHS="$BUILD_CURSOR_PATHS\"$BLENDER_PYTHON_MODULES\""
  fi
  CURSOR_EXTRA_PATHS="[$BUILD_CURSOR_PATHS]"
  mkdir -p "$PROJECT_DIR/.cursor"
  if [[ -n "$VENV_PATH" ]]; then
    cat > "$PROJECT_DIR/.cursor/settings.json" <<CURSOREOF
{
  "python.defaultInterpreterPath": "$VENV_PATH/bin/python",
  "python.analysis.extraPaths": $CURSOR_EXTRA_PATHS,
  "python.analysis.typeCheckingMode": "off",
  "python.analysis.diagnosticSeverityOverrides": {
    "reportMissingModuleSource": "none",
    "reportInvalidTypeForm": "none"
  }
}
CURSOREOF
  else
    cat > "$PROJECT_DIR/.cursor/settings.json" <<CURSOREOF
{
  "python.analysis.extraPaths": $CURSOR_EXTRA_PATHS,
  "python.analysis.typeCheckingMode": "off",
  "python.analysis.diagnosticSeverityOverrides": {
    "reportMissingModuleSource": "none",
    "reportInvalidTypeForm": "none"
  }
}
CURSOREOF
  fi
  echo "Wrote .cursor/settings.json"
fi

# -----------------------------------------------------------------------------
# Addon-Dev.code-workspace (single-folder addon project, VS Code/Cursor)
# -----------------------------------------------------------------------------
if "$WITH_WORKSPACE"; then
  WS_EXTRA=""
  if [[ -n "$STUB_SITE_PACKAGES" ]]; then
    WS_EXTRA="\"$STUB_SITE_PACKAGES\""
  fi
  if [[ -n "$BLENDER_PYTHON_MODULES" ]]; then
    [[ -n "$WS_EXTRA" ]] && WS_EXTRA="$WS_EXTRA, "
    WS_EXTRA="$WS_EXTRA \"$BLENDER_PYTHON_MODULES\""
  fi
  WS_EXTRA="[$WS_EXTRA]"
  if [[ -n "$VENV_PATH" ]]; then
    cat > "$PROJECT_DIR/Addon-Dev.code-workspace" <<WORKSPACEEOF
{
  "folders": [{ "name": "Addon", "path": "." }],
  "settings": {
    "python.defaultInterpreterPath": "$VENV_PATH/bin/python",
    "python.analysis.extraPaths": $WS_EXTRA,
    "python.analysis.typeCheckingMode": "off",
    "python.analysis.diagnosticSeverityOverrides": {
      "reportMissingModuleSource": "none",
      "reportInvalidTypeForm": "none"
    },
    "cursorpyright.analysis.extraPaths": $WS_EXTRA,
    "cursorpyright.analysis.typeCheckingMode": "off",
    "cursorpyright.analysis.diagnosticSeverityOverrides": {
      "reportMissingModuleSource": "none"
    }
  },
  "extensions": {
    "recommendations": [
      "ms-python.python",
      "ms-python.vscode-pylance"
    ]
  }
}
WORKSPACEEOF
  else
    cat > "$PROJECT_DIR/Addon-Dev.code-workspace" <<WORKSPACEEOF
{
  "folders": [{ "name": "Addon", "path": "." }],
  "settings": {
    "python.analysis.extraPaths": $WS_EXTRA,
    "python.analysis.typeCheckingMode": "off",
    "python.analysis.diagnosticSeverityOverrides": {
      "reportMissingModuleSource": "none",
      "reportInvalidTypeForm": "none"
    },
    "cursorpyright.analysis.extraPaths": $WS_EXTRA,
    "cursorpyright.analysis.typeCheckingMode": "off",
    "cursorpyright.analysis.diagnosticSeverityOverrides": {
      "reportMissingModuleSource": "none"
    }
  },
  "extensions": {
    "recommendations": [
      "ms-python.python",
      "ms-python.vscode-pylance"
    ]
  }
}
WORKSPACEEOF
  fi
  echo "Wrote Addon-Dev.code-workspace (open this in VS Code/Cursor)"
fi

# -----------------------------------------------------------------------------
# pyrightconfig.json (top-level keys per Pyright docs)
# -----------------------------------------------------------------------------
if ! "$SKIP_PYRIGHT"; then
  PYRIGHT_EXTRA=""
  if [[ -n "$STUB_SITE_PACKAGES" ]]; then
    PYRIGHT_EXTRA="\"$STUB_SITE_PACKAGES\""
  fi
  if [[ -n "$BLENDER_PYTHON_MODULES" ]]; then
    [[ -n "$PYRIGHT_EXTRA" ]] && PYRIGHT_EXTRA="$PYRIGHT_EXTRA, "
    PYRIGHT_EXTRA="$PYRIGHT_EXTRA\"$BLENDER_PYTHON_MODULES\""
  fi
  PYRIGHT_EXTRA="[$PYRIGHT_EXTRA]"
  cat > "$PROJECT_DIR/pyrightconfig.json" <<EOF
{
  "extraPaths": $PYRIGHT_EXTRA,
  "typeCheckingMode": "off",
  "reportMissingModuleSource": "none"
}
EOF
  echo "Wrote pyrightconfig.json"
fi

# -----------------------------------------------------------------------------
# PyCharm: instructions
# -----------------------------------------------------------------------------
PYCHARM_README="$PROJECT_DIR/.blender-addon-dev-kit.md"
INTERP_NOTE="Use the project venv or a shared venv with fake-bpy-module as Project Interpreter."
[[ -n "$VENV_PATH" ]] && INTERP_NOTE="Use the venv: \`$VENV_PATH/bin/python\` (add as Project Interpreter in PyCharm)."
cat > "$PYCHARM_README" <<EOF
# Blender Addon Dev Kit – IDE notes

- **Interpreter:** $INTERP_NOTE
- **bpy stubs:** Ensure \`fake-bpy-module\` is in your interpreter's site-packages; mark as Sources if needed.
- **Blender path:** This project was configured for Blender at: \`$BLENDER_APP\`
- **Run addon:** Execute scripts inside Blender (Scripting workspace → Run Script) or install as addon.
EOF
echo "Wrote .blender-addon-dev-kit.md (PyCharm / reference)"

echo ""
echo "Setup complete for: $PROJECT_DIR"
echo "Blender: $BLENDER_APP"
[[ -n "$VENV_PATH" ]] && echo "Interpreter: $VENV_PATH/bin/python"
"$WITH_WORKSPACE" && echo "Open Addon-Dev.code-workspace in VS Code or Cursor."
"$WITH_DEMO" && echo "Demo addon: scripts/sample_addon.py – run in Blender (Scripting > Run Script) or install as addon."
echo "bpy autocomplete should work in VS Code, Cursor, or PyCharm."
