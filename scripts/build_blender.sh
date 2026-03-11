#!/usr/bin/env bash
# Blender Addon Dev Kit – Build Blender from source
# Clones Blender repo (if needed), checks deps, runs make with chosen target (Ninja + ccache recommended).
# Optionally installs Blender to Applications (macOS) or equivalent.
# See: https://developer.blender.org/docs/handbook/building_blender/options/

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
BLENDER_REPO="${BLENDER_REPO:-https://github.com/blender/blender.git}"

SOURCE_DIR=""
BUILD_DIR=""
TARGET="default"
USE_NINJA=false
USE_CCACHE=false
USE_SCCACHE=false
DO_INSTALL=false
NO_CLONE=false

# -----------------------------------------------------------------------------
# Platform
# -----------------------------------------------------------------------------
detect_platform() {
  case "$(uname -s)" in
    Darwin)  echo "darwin" ;;
    Linux)   echo "linux" ;;
    MINGW*|MSYS*|CYGWIN*) echo "windows" ;;
    *)       echo "unknown" ;;
  esac
}

PLATFORM=$(detect_platform)
default_build_dir() {
  local src="$1"
  local parent
  parent="$(cd "$src/.." && pwd)"
  echo "$parent/build_$PLATFORM"
}

# -----------------------------------------------------------------------------
# Usage
# -----------------------------------------------------------------------------
usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Build Blender from source: clone (if needed), check deps, run make, optionally install.

Options:
  --source-dir DIR    Blender source directory (clone here if missing). Default: ../blender relative to kit.
  --build-dir DIR     Build output directory. Default: <parent of source>/build_<platform>
  --target TARGET     Build target: default, lite, release, headless, bpy, debug, developer.
                      Combine with spaces, e.g. "debug developer".
  --ninja             Use Ninja (faster builds). Recommended.
  --ccache            Use ccache (macOS/Linux). Recommended for rebuilds.
  --sccache           Use sccache (Windows, requires Ninja).
  --install           After build, prompt to install Blender to Applications (macOS) or equivalent.
  --no-clone          Do not clone; use existing --source-dir as-is.
  --blender-repo URL  Git URL to clone. Default: $BLENDER_REPO
  -h, --help          Show this help.

Examples:
  $(basename "$0") --target "debug developer" --ninja --ccache --install
  $(basename "$0") --target release --ninja --build-dir ~/dev/build_darwin
  $(basename "$0") --target lite --source-dir ~/dev/blender --no-clone
EOF
}

# -----------------------------------------------------------------------------
# Parse arguments
# -----------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --source-dir)   SOURCE_DIR="$2"; shift 2 ;;
    --build-dir)    BUILD_DIR="$2";  shift 2 ;;
    --target)       TARGET="$2";     shift 2 ;;
    --ninja)        USE_NINJA=true;  shift ;;
    --ccache)       USE_CCACHE=true; shift ;;
    --sccache)      USE_SCCACHE=true; shift ;;
    --install)      DO_INSTALL=true; shift ;;
    --no-clone)     NO_CLONE=true;   shift ;;
    --blender-repo) BLENDER_REPO="$2"; shift 2 ;;
    -h|--help)      usage; exit 0 ;;
    *)              echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
  esac
done

if [[ -z "$SOURCE_DIR" ]]; then
  SOURCE_DIR="$(cd "$KIT_ROOT/../blender" 2>/dev/null && pwd)" || true
  if [[ -z "$SOURCE_DIR" || ! -d "$SOURCE_DIR" ]]; then
    SOURCE_DIR="$KIT_ROOT/../blender"
  fi
fi
SOURCE_DIR="$(cd "$(dirname "$SOURCE_DIR")" && pwd)/$(basename "$SOURCE_DIR")"

if [[ -z "$BUILD_DIR" ]]; then
  BUILD_DIR="$(default_build_dir "$SOURCE_DIR")"
fi
BUILD_DIR="$(cd "$(dirname "$BUILD_DIR")" 2>/dev/null && pwd)/$(basename "$BUILD_DIR")" || true
if [[ ! -d "$(dirname "$BUILD_DIR")" ]]; then
  mkdir -p "$(dirname "$BUILD_DIR")"
fi
BUILD_DIR="$(cd "$(dirname "$BUILD_DIR")" && pwd)/$(basename "$BUILD_DIR")"

# -----------------------------------------------------------------------------
# Dependency checks
# -----------------------------------------------------------------------------
check_cmd() {
  if ! command -v "$1" &>/dev/null; then
    echo "Error: $1 is required but not found." >&2
    return 1
  fi
  return 0
}

echo "Checking dependencies..."
check_cmd git
check_cmd cmake

if "$USE_NINJA"; then
  if ! check_cmd ninja; then
    echo "Install Ninja (e.g. brew install ninja) and retry, or omit --ninja." >&2
    exit 1
  fi
fi

if "$USE_CCACHE"; then
  if ! check_cmd ccache; then
    echo "Install ccache (e.g. brew install ccache) and retry, or omit --ccache." >&2
    exit 1
  fi
fi

if "$USE_SCCACHE"; then
  if ! check_cmd sccache; then
    echo "Install sccache and retry, or omit --sccache." >&2
    exit 1
  fi
  if ! "$USE_NINJA"; then
    echo "sccache is only supported with Ninja on Windows. Adding --ninja." >&2
    USE_NINJA=true
  fi
fi

# -----------------------------------------------------------------------------
# Clone Blender
# -----------------------------------------------------------------------------
if ! "$NO_CLONE"; then
  if [[ ! -d "$SOURCE_DIR/.git" ]]; then
    echo "Cloning Blender from $BLENDER_REPO into $SOURCE_DIR ..."
    mkdir -p "$(dirname "$SOURCE_DIR")"
    git clone "$BLENDER_REPO" "$SOURCE_DIR"
    cd "$SOURCE_DIR"
    if command -v git-lfs &>/dev/null; then
      git lfs install
      git lfs pull
    fi
    echo "Running 'make update' to fetch submodules/add-ons/libs..."
    make update
  else
    echo "Using existing source at $SOURCE_DIR"
  fi
else
  if [[ ! -d "$SOURCE_DIR" ]]; then
    echo "Error: --no-clone set but source dir does not exist: $SOURCE_DIR" >&2
    exit 1
  fi
  echo "Using existing source at $SOURCE_DIR (no clone)."
fi

# -----------------------------------------------------------------------------
# Build target string for make
# -----------------------------------------------------------------------------
MAKE_TARGETS="$TARGET"
"$USE_NINJA"  && MAKE_TARGETS="$MAKE_TARGETS ninja"
"$USE_CCACHE" && MAKE_TARGETS="$MAKE_TARGETS ccache"
"$USE_SCCACHE" && MAKE_TARGETS="$MAKE_TARGETS sccache"

echo "Build directory: $BUILD_DIR"
echo "Make targets: $MAKE_TARGETS"

# -----------------------------------------------------------------------------
# Run make from source dir (configures and builds)
# Blender creates ../build_<platform> by default.
# -----------------------------------------------------------------------------
cd "$SOURCE_DIR"
echo "Running: make $MAKE_TARGETS"
make $MAKE_TARGETS
# Build output is in ../build_<platform> relative to source
BUILD_DIR="$(default_build_dir "$SOURCE_DIR")"
if [[ ! -d "$BUILD_DIR" ]]; then
  echo "Error: expected build dir not found: $BUILD_DIR" >&2
  exit 1
fi

# -----------------------------------------------------------------------------
# Locate Blender.app / blender executable
# -----------------------------------------------------------------------------
BLENDER_APP=""
BLENDER_BIN=""
if [[ "$PLATFORM" == "darwin" ]]; then
  for d in "$BUILD_DIR/bin" "$BUILD_DIR"; do
    if [[ -d "$d/Blender.app" ]]; then
      BLENDER_APP="$d/Blender.app"
      break
    fi
  done
  if [[ -z "$BLENDER_APP" && -d "$BUILD_DIR/bin" ]]; then
    BLENDER_APP="$BUILD_DIR/bin/Blender.app"
  fi
elif [[ "$PLATFORM" == "linux" ]]; then
  BLENDER_BIN="$BUILD_DIR/bin/blender"
elif [[ "$PLATFORM" == "windows" ]]; then
  BLENDER_BIN="$BUILD_DIR/bin/blender.exe"
fi

# -----------------------------------------------------------------------------
# Install prompt
# -----------------------------------------------------------------------------
install_blender() {
  if [[ "$PLATFORM" == "darwin" && -d "$BLENDER_APP" ]]; then
    local dest="/Applications/Blender.app"
    if [[ -d "$dest" ]]; then
      echo "Backing up existing $dest to ${dest}.backup"
      mv "$dest" "${dest}.backup"
    fi
    echo "Installing Blender to $dest"
    cp -R "$BLENDER_APP" "$dest"
    echo "Done. You can run Blender from Launchpad or /Applications/Blender.app"
  elif [[ "$PLATFORM" == "linux" && -f "$BLENDER_BIN" ]]; then
    local dest="/usr/local/bin/blender"
    echo "To install system-wide (optional), run:"
    echo "  sudo cp $BLENDER_BIN $dest"
    echo "Or add to PATH: export PATH=\"$BUILD_DIR/bin:\$PATH\""
  else
    echo "Install path for this platform is not automated. Build output:"
    echo "  $BLENDER_APP$BLENDER_BIN"
  fi
}

if "$DO_INSTALL"; then
  echo ""
  read -r -p "Do you want to install Blender to your Applications (or system)? [y/N] " reply
  if [[ "${reply,,}" == "y" || "${reply,,}" == "yes" ]]; then
    install_blender
  else
    echo "Skipping install. Run Blender from: $BLENDER_APP$BLENDER_BIN"
  fi
else
  echo "Build complete. Blender: $BLENDER_APP$BLENDER_BIN"
  echo "To install later, run this script with --install or copy the app manually."
fi
