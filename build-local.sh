#!/bin/bash
# ZMK Local Build Script - Optimized for speed
# Uses persistent workspace and parallel builds

set -e

GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}ZMK Local Build Script${NC}"
echo ""

# Configuration
WORKSPACE_DIR="$(pwd)"
BUILD_DIR="${WORKSPACE_DIR}/build"
ZMK_WORKSPACE="${WORKSPACE_DIR}/.zmk-workspace"
ZMK_MODULES="${WORKSPACE_DIR}/.zmk-modules"
ZMK_REPO="https://github.com/zmkfirmware/zmk.git"
ZMK_BRANCH="main"

# Use local ZMK directory for development (skips git clone)
USE_LOCAL_ZMK="${USE_LOCAL_ZMK:-false}"
LOCAL_ZMK_PATH="${LOCAL_ZMK_PATH:-$(pwd)/zmk}"

if [ "$USE_LOCAL_ZMK" = "true" ]; then
    echo -e "${YELLOW}Using local ZMK directory: ${LOCAL_ZMK_PATH}${NC}"
    if [ ! -d "$LOCAL_ZMK_PATH" ]; then
        echo -e "${RED}Error: Local ZMK path does not exist: ${LOCAL_ZMK_PATH}${NC}"
        exit 1
    fi
else
    # HID battery reporting fork (disabled by default)
    if [ "${USE_HID_BATTERY:-false}" = "true" ]; then
        # Choose between Genteure's fork (default) and personal fork
        if [ "${USE_PERSONAL_FORK:-false}" = "true" ]; then
            ZMK_REPO="https://github.com/zampierilucas/zmk.git"
            ZMK_BRANCH="feat/individual-hid-battery-reporting-v2"
            echo -e "${YELLOW}Using personal fork for individual HID battery reporting${NC}"
        else
            ZMK_REPO="https://github.com/Genteure/zmk.git"
            ZMK_BRANCH="feat/battery-reporting"
            echo -e "${YELLOW}Using PR #2938 branch for USB HID battery reporting${NC}"
            echo -e "${YELLOW}Note: this branch predates Zephyr 4.1${NC}"
        fi
    else
        echo -e "${GREEN}Using official ZMK main (Zephyr 4.1)${NC}"
    fi

    # ZMK_SRC lets you build a branch that only exists on disk - point it at a
    # ZMK clone and the branch is fetched into the shared workspace, which reuses
    # the already-downloaded Zephyr and modules instead of west-init'ing (and
    # dirtying) your clone the way USE_LOCAL_ZMK does.
    #   ZMK_SRC=/path/to/zmk ZMK_SRC_BRANCH=daily-driver ./build-local.sh
    if [ -n "${ZMK_SRC:-}" ]; then
        if [ ! -d "$ZMK_SRC/.git" ]; then
            echo -e "${RED}Error: ZMK_SRC is not a git checkout: ${ZMK_SRC}${NC}"
            exit 1
        fi
        ZMK_SRC="$(realpath "$ZMK_SRC")"
        ZMK_BRANCH="${ZMK_SRC_BRANCH:-$(git -C "$ZMK_SRC" rev-parse --abbrev-ref HEAD)}"
        if ! git -C "$ZMK_SRC" rev-parse --verify --quiet "$ZMK_BRANCH" >/dev/null; then
            echo -e "${RED}Error: branch '${ZMK_BRANCH}' not found in ${ZMK_SRC}${NC}"
            exit 1
        fi
        # file:// keeps the fetch shallow; a bare path makes git copy full history
        ZMK_REPO="file:///src"
        ZMK_SRC_MOUNT="-v ${ZMK_SRC}:/src:ro"
        echo -e "${YELLOW}Using local ZMK checkout: ${ZMK_SRC} @ ${ZMK_BRANCH}${NC}"
    fi
fi

ZMK_SRC_MOUNT="${ZMK_SRC_MOUNT:-}"

PRISTINE="${PRISTINE:-false}"  # Set PRISTINE=true for clean builds
PARALLEL="${PARALLEL:-true}"   # Set PARALLEL=false for sequential builds

# Build separate logging-only dongle (disabled by default since main build has logging+studio)
BUILD_DONGLE_LOGGING="${BUILD_DONGLE_LOGGING:-false}"

# Read build configuration from build.yaml
BUILD_YAML="${WORKSPACE_DIR}/build.yaml"
if [ ! -f "$BUILD_YAML" ]; then
    echo -e "${RED}Error: build.yaml not found at ${BUILD_YAML}${NC}"
    exit 1
fi

echo -e "${BLUE}Reading build configuration from build.yaml...${NC}"

# Parse build.yaml and extract build configurations.
# Any script arguments filter the list by artifact-name or shield substring, e.g.
#   ./build-local.sh dactyl_manuform_5x6_dongle_prospector
BUILD_CONFIGS=()
while IFS= read -r line; do
    if [ $# -gt 0 ]; then
        MATCHED=false
        for filter in "$@"; do
            if echo "$line" | jq -e --arg f "$filter" \
                'select((."artifact-name" // "") + " " + .shield | contains($f))' >/dev/null; then
                MATCHED=true
                break
            fi
        done
        [ "$MATCHED" = "true" ] || continue
    fi
    BUILD_CONFIGS+=("$line")
done < <(yq e '.include[] | @json' "$BUILD_YAML")

if [ ${#BUILD_CONFIGS[@]} -eq 0 ]; then
    echo -e "${RED}Error: no build.yaml entries matched: $*${NC}"
    exit 1
fi

if [ $# -gt 0 ]; then
    echo -e "${YELLOW}Filtered to ${#BUILD_CONFIGS[@]} of the build.yaml entries${NC}"
fi

# Create directories
mkdir -p "$BUILD_DIR"
mkdir -p "$ZMK_WORKSPACE"

# Drop the artifacts we are about to rebuild, so a failed build can't leave a
# stale .uf2 behind. Artifacts outside the current selection are left alone.
echo -e "${YELLOW}Cleaning previous build artifacts...${NC}"
for config in "${BUILD_CONFIGS[@]}"; do
    CLEAN_NAME=$(echo "$config" | jq -r '."artifact-name" // empty')
    if [ -z "$CLEAN_NAME" ]; then
        CLEAN_SHIELD=$(echo "$config" | jq -r '.shield')
        CLEAN_BOARD=$(echo "$config" | jq -r '.board')
        CLEAN_NAME="${CLEAN_SHIELD// /_}-${CLEAN_BOARD//\//_}-zmk"
    fi
    rm -f "$BUILD_DIR/${CLEAN_NAME}.uf2"
done
echo -e "${GREEN}✓ Build directory cleaned${NC}"

# If PRISTINE=true, remove entire workspace for true clean build
if [ "$PRISTINE" = "true" ]; then
    echo -e "${YELLOW}PRISTINE mode: Removing entire ZMK workspace...${NC}"
    # Use Docker to remove workspace since files are owned by Docker user
    if [ -d "$ZMK_WORKSPACE" ]; then
        docker run --rm -v "$ZMK_WORKSPACE:/workspace" zmkfirmware/zmk-build-arm:stable \
            bash -c "rm -rf /workspace/* /workspace/.*" 2>/dev/null || true
        # Clean up the directory itself
        sudo rm -rf "$ZMK_WORKSPACE"
    fi
    echo -e "${GREEN}✓ ZMK workspace removed for pristine build${NC}"
fi

# Check if ZMK workspace exists and is valid (skip if using local ZMK)
if [ "$USE_LOCAL_ZMK" = "true" ]; then
    # Check if local ZMK has west initialized
    if [ ! -d "$LOCAL_ZMK_PATH/.west" ]; then
        echo -e "${BLUE}Initializing west in local ZMK directory...${NC}"
        docker run --rm \
            -v "$LOCAL_ZMK_PATH:/zmk" \
            -w /zmk \
            zmkfirmware/zmk-build-arm:stable \
            bash -c "
                set -e
                west init -l app
                west update --narrow -o=--depth=1
            "
        echo -e "${GREEN}✓ West initialized in local ZMK directory${NC}"
    else
        echo -e "${GREEN}✓ Using local ZMK directory (west already initialized)${NC}"
    fi
    echo ""
elif [ ! -d "$ZMK_WORKSPACE/zmk/.git" ]; then
    echo -e "${BLUE}Initializing ZMK workspace (first run)...${NC}"
    docker run --rm \
        -v "$ZMK_WORKSPACE:/workspace" \
        $ZMK_SRC_MOUNT \
        -w /workspace \
        zmkfirmware/zmk-build-arm:stable \
        bash -c "
            set -e
            git config --global --add safe.directory '*'
            git clone --depth 1 --branch $ZMK_BRANCH $ZMK_REPO zmk
            cd zmk
            west init -l app
            west update --narrow -o=--depth=1
        "
    echo -e "${GREEN}✓ ZMK workspace initialized${NC}"
    echo ""
else
    # The workspace is reused across runs, so make sure it actually points at the
    # repo/branch selected above — otherwise switching forks silently builds the
    # previously cloned source.
    docker run --rm \
        -v "$ZMK_WORKSPACE:/workspace" \
        $ZMK_SRC_MOUNT \
        -w /workspace/zmk \
        zmkfirmware/zmk-build-arm:stable \
        bash -c "
            set -e
            # The container runs as root over host-owned files; without this git
            # refuses every operation with 'detected dubious ownership'.
            git config --global --add safe.directory '*'
            current_repo=\$(git remote get-url origin)
            current_branch=\$(git rev-parse --abbrev-ref HEAD)
            current_head=\$(git rev-parse HEAD)
            # A local source branch can move without its name changing, so also
            # compare the commit when building from ZMK_SRC.
            want_head=''
            if [ '$ZMK_REPO' = 'file:///src' ]; then
                want_head=\$(git --git-dir=/src/.git rev-parse '$ZMK_BRANCH')
            fi
            if [ -n \"\$want_head\" ] && [ \"\$want_head\" != \"\$current_head\" ]; then
                echo \"Local branch $ZMK_BRANCH moved -> \$want_head\"
                git remote set-url origin '$ZMK_REPO'
                git fetch --depth 1 origin '$ZMK_BRANCH'
                git checkout -B '$ZMK_BRANCH' FETCH_HEAD
                west update --narrow -o=--depth=1
            elif [ \"\$current_repo\" != '$ZMK_REPO' ] || [ \"\$current_branch\" != '$ZMK_BRANCH' ]; then
                echo \"Switching ZMK source: \$current_repo@\$current_branch -> $ZMK_REPO@$ZMK_BRANCH\"
                git remote set-url origin '$ZMK_REPO'
                git fetch --depth 1 origin '$ZMK_BRANCH'
                git checkout -B '$ZMK_BRANCH' FETCH_HEAD
                west update --narrow -o=--depth=1
            else
                echo \"Workspace already on \$current_repo@\$current_branch\"
            fi
        "
    echo -e "${GREEN}✓ Using existing ZMK workspace${NC}"
    echo ""
fi

# Fetch every non-zmk project from config/west.yml into $ZMK_MODULES so local
# builds pick up the same modules the GitHub Actions build gets from west.
# Container-side paths are collected into EXTRA_MODULES for -DZMK_EXTRA_MODULES.
EXTRA_MODULES=""
sync_extra_modules() {
    local west_yml="${WORKSPACE_DIR}/config/west.yml"
    [ -f "$west_yml" ] || return 0

    local entries
    entries=$(yq e -r '
        (.manifest.remotes // [] | map({"key": .name, "value": ."url-base"}) | from_entries) as $remotes
        | .manifest.projects // []
        | .[]
        | select(.name != "zmk")
        | [.name, ($remotes[.remote] + "/" + .name + ".git"), (.revision // "main")]
        | @tsv
    ' "$west_yml")

    [ -z "$entries" ] && return 0

    mkdir -p "$ZMK_MODULES"
    local paths=()
    while IFS=$'\t' read -r name url rev; do
        [ -z "$name" ] && continue
        local dest="$ZMK_MODULES/$name"
        if [ ! -d "$dest/.git" ]; then
            echo -e "${BLUE}Fetching module ${name} (${rev})...${NC}"
            git clone --depth 1 --branch "$rev" "$url" "$dest"
        else
            echo -e "${GREEN}✓ Module ${name} present ($(git -C "$dest" rev-parse --short HEAD))${NC}"
        fi

        # Re-apply patches/<module>/*.patch from a clean tree every run, so the
        # result is the same whether the module was just cloned or left patched
        # by a previous build.
        local patch_dir="${WORKSPACE_DIR}/patches/${name}"
        if compgen -G "$patch_dir/*.patch" >/dev/null; then
            # Full reset, in this order. checkout alone only restores tracked
            # files, and clean skips anything staged - so files a patch adds,
            # which get staged when the patch is regenerated with `git add -N`,
            # would survive and make the next apply fail on "already exists".
            git -C "$dest" reset -q
            git -C "$dest" checkout -- .
            git -C "$dest" clean -fdq
            local patch
            for patch in "$patch_dir"/*.patch; do
                if git -C "$dest" apply "$patch"; then
                    echo -e "${GREEN}  ✓ patched with $(basename "$patch")${NC}"
                else
                    echo -e "${RED}  ✗ failed to apply $(basename "$patch") - module may have moved on${NC}"
                    exit 1
                fi
            done
        fi

        paths+=("/modules/$name")
    done <<< "$entries"

    EXTRA_MODULES=$(IFS=';'; echo "${paths[*]}")
    echo -e "${GREEN}✓ Extra modules: ${EXTRA_MODULES}${NC}"
    echo ""
}

# The shield sources live in this repo but must sit inside the ZMK tree for
# shield discovery. Every build used to copy them itself, which is fine
# sequentially but races under PARALLEL=true: each container writes into the
# same path in the same shared workspace while the others are already compiling
# from it. Stage once, before any build starts.
stage_shield_sources() {
    echo -e "${BLUE}Staging shield sources...${NC}"

    if [ "$USE_LOCAL_ZMK" = "true" ]; then
        ZMK_MOUNT="-v $LOCAL_ZMK_PATH:/zmk"
        WORK_DIR="/zmk"
    else
        ZMK_MOUNT="-v $ZMK_WORKSPACE:/workspace"
        WORK_DIR="/workspace/zmk"
    fi

    docker run --rm \
        -v "$WORKSPACE_DIR:/project" \
        $ZMK_MOUNT \
        -w $WORK_DIR \
        zmkfirmware/zmk-build-arm:stable \
        bash -c "
            set -e
            mkdir -p app/boards/shields/dactyl_manuform_5x6
            cp -r /project/boards/shields/dactyl_manuform_5x6/* app/boards/shields/dactyl_manuform_5x6/
        "

    echo -e "${GREEN}✓ Shield sources staged${NC}"
    echo ""
}

sync_extra_modules
stage_shield_sources

# Function to build from a build.yaml config
build_from_config() {
    local CONFIG_JSON=$1
    local BOARD=$(echo "$CONFIG_JSON" | jq -r '.board')
    local SHIELD=$(echo "$CONFIG_JSON" | jq -r '.shield')
    local SNIPPET=$(echo "$CONFIG_JSON" | jq -r '.snippet // empty')
    local CMAKE_ARGS=$(echo "$CONFIG_JSON" | jq -r '."cmake-args" // empty')
    local ARTIFACT_NAME=$(echo "$CONFIG_JSON" | jq -r '."artifact-name" // empty')

    # SHIELD may be a space-separated list (e.g. "foo_dongle prospector_adapter")
    # and BOARD may carry qualifiers ("xiao_ble//zmk"), so build a filesystem-safe
    # name for the build directory and default artifact name.
    local SHIELD_SAFE="${SHIELD// /_}"
    local BOARD_SAFE="${BOARD//\//_}"
    local BUILD_SUFFIX=""
    local OUTPUT_NAME="${SHIELD_SAFE}-${BOARD_SAFE}-zmk"

    if [ -n "$ARTIFACT_NAME" ]; then
        OUTPUT_NAME="$ARTIFACT_NAME"
        BUILD_SUFFIX="-${ARTIFACT_NAME}"
    fi

    local OUTPUT_FILE="$BUILD_DIR/${OUTPUT_NAME}.uf2"
    local PRISTINE_FLAG=""

    if [ "$PRISTINE" = "true" ]; then
        PRISTINE_FLAG="-p"
    fi

    echo -e "${BLUE}Building: ${SHIELD} on ${BOARD}${NC}"
    if [ -n "$SNIPPET" ]; then
        echo -e "${YELLOW}  Snippet: ${SNIPPET}${NC}"
    fi
    if [ -n "$CMAKE_ARGS" ]; then
        echo -e "${YELLOW}  CMake args: ${CMAKE_ARGS}${NC}"
    fi

    # Determine ZMK source mount based on USE_LOCAL_ZMK
    if [ "$USE_LOCAL_ZMK" = "true" ]; then
        ZMK_MOUNT="-v $LOCAL_ZMK_PATH:/zmk"
        WORK_DIR="/zmk"
    else
        ZMK_MOUNT="-v $ZMK_WORKSPACE:/workspace"
        WORK_DIR="/workspace/zmk"
    fi

    # Construct build command
    local SNIPPET_ARG=""
    if [ -n "$SNIPPET" ]; then
        SNIPPET_ARG="-S $SNIPPET"
    fi

    local MODULES_MOUNT=""
    local MODULES_ARG=""
    if [ -n "$EXTRA_MODULES" ]; then
        MODULES_MOUNT="-v $ZMK_MODULES:/modules"
        # Single quotes so the ';' separator survives the container shell
        MODULES_ARG="-DZMK_EXTRA_MODULES='$EXTRA_MODULES'"
    fi

    # Run build in Docker
    docker run --rm \
        -v "$WORKSPACE_DIR:/project" \
        $ZMK_MOUNT \
        $MODULES_MOUNT \
        -w $WORK_DIR \
        zmkfirmware/zmk-build-arm:stable \
        bash -c "
            set -e

            # Check if build directory has stale absolute paths and clean if needed
            if [ -d app/build-${SHIELD_SAFE}${BUILD_SUFFIX}/CMakeCache.txt ] && [ -z \"$PRISTINE_FLAG\" ]; then
                if grep -q '/.zmk-workspace/' app/build-${SHIELD_SAFE}${BUILD_SUFFIX}/CMakeCache.txt 2>/dev/null; then
                    echo \"Cleaning stale build cache with old paths...\"
                    rm -rf app/build-${SHIELD_SAFE}${BUILD_SUFFIX}
                fi
            fi

            # Build the firmware
            cd app
            west build $PRISTINE_FLAG -b $BOARD -d build-${SHIELD_SAFE}${BUILD_SUFFIX} $SNIPPET_ARG -o=--quiet -- \
                -DSHIELD=\"$SHIELD\" $MODULES_ARG $CMAKE_ARGS 2>&1

            # Copy output to host
            cp build-${SHIELD_SAFE}${BUILD_SUFFIX}/zephyr/zmk.uf2 /project/build/${OUTPUT_NAME}.uf2
        "

    if [ -f "$OUTPUT_FILE" ]; then
        SIZE=$(stat -c%s "$OUTPUT_FILE" 2>/dev/null || stat -f%z "$OUTPUT_FILE" 2>/dev/null)
        echo -e "${GREEN}✓ Built: ${OUTPUT_NAME}.uf2${NC} (${SIZE} bytes)"
    else
        echo -e "${RED}✗ Failed to build: ${OUTPUT_NAME}${NC}"
        return 1
    fi
}

# Legacy function for logging builds
build_shield_logging() {
    local SHIELD=$1
    local BOARD=$2
    local BOARD_SAFE="${BOARD//\//-}"
    local OUTPUT_FILE="$BUILD_DIR/${SHIELD}-logging.uf2"
    local PRISTINE_FLAG=""

    if [ "$PRISTINE" = "true" ]; then
        PRISTINE_FLAG="-p"
    fi

    echo -e "${BLUE}Building: ${SHIELD} (with logging)${NC}"

    # Determine ZMK source mount based on USE_LOCAL_ZMK
    if [ "$USE_LOCAL_ZMK" = "true" ]; then
        ZMK_MOUNT="-v $LOCAL_ZMK_PATH:/zmk"
        WORK_DIR="/zmk"
    else
        ZMK_MOUNT="-v $ZMK_WORKSPACE:/workspace"
        WORK_DIR="/workspace/zmk"
    fi

    # Run build in Docker
    docker run --rm \
        -v "$WORKSPACE_DIR:/project" \
        $ZMK_MOUNT \
        -w $WORK_DIR \
        zmkfirmware/zmk-build-arm:stable \
        bash -c "
            set -e

            # Build the firmware
            cd app
            west build $PRISTINE_FLAG -b $BOARD -d build-${SHIELD}-logging -S zmk-usb-logging -o=--quiet -- \
                -DSHIELD=$SHIELD 2>&1

            # Copy output to host
            cp build-${SHIELD}-logging/zephyr/zmk.uf2 /project/build/${SHIELD}-logging.uf2
        "

    if [ -f "$OUTPUT_FILE" ]; then
        SIZE=$(stat -c%s "$OUTPUT_FILE" 2>/dev/null || stat -f%z "$OUTPUT_FILE" 2>/dev/null)
        echo -e "${GREEN}✓ Built: ${SHIELD}-logging${NC} (${SIZE} bytes)"
    else
        echo -e "${RED}✗ Failed to build: ${SHIELD}-logging${NC}"
        return 1
    fi
}

# Build from build.yaml configurations
if [ "$PARALLEL" = "true" ]; then
    echo -e "${YELLOW}Building all configurations in parallel...${NC}"
    echo ""

    # Start all builds in background
    PIDS=()
    BUILD_NAMES=()

    for config in "${BUILD_CONFIGS[@]}"; do
        build_from_config "$config" &
        PIDS+=($!)
        SHIELD=$(echo "$config" | jq -r '.shield')
        BUILD_NAMES+=("$SHIELD")
    done

    # Build logging-enabled dongle if enabled
    if [ "$BUILD_DONGLE_LOGGING" = "true" ]; then
        build_shield_logging "dactyl_manuform_5x6_dongle" "nice_nano//zmk" &
        PIDS+=($!)
        BUILD_NAMES+=("dactyl_manuform_5x6_dongle-logging")
    fi

    # Wait for all builds to complete
    FAILED=0
    for i in "${!PIDS[@]}"; do
        if ! wait "${PIDS[$i]}"; then
            FAILED=1
            echo -e "${RED}✗ Build failed for ${BUILD_NAMES[$i]}${NC}"
        fi
    done

    if [ $FAILED -ne 0 ]; then
        exit 1
    fi
else
    echo -e "${YELLOW}Building configurations sequentially...${NC}"
    echo ""

    for config in "${BUILD_CONFIGS[@]}"; do
        build_from_config "$config"
        echo ""
    done

    # Build logging-enabled dongle if enabled
    if [ "$BUILD_DONGLE_LOGGING" = "true" ]; then
        build_shield_logging "dactyl_manuform_5x6_dongle" "nice_nano//zmk"
        echo ""
    fi
fi

echo ""
echo -e "${GREEN}=== Build Complete ===${NC}"
echo ""
echo "Firmware files:"
ls -lh "$BUILD_DIR"/*.uf2 2>/dev/null
echo ""
echo -e "${BLUE}Build mode:${NC} $([ "$PRISTINE" = "true" ] && echo "Clean build" || echo "Incremental build")"
echo -e "${BLUE}Parallel:${NC} $([ "$PARALLEL" = "true" ] && echo "Enabled" || echo "Disabled")"
echo ""
echo -e "${YELLOW}To flash:${NC}"
echo "1. Put your board into bootloader mode (double-tap reset)"
echo "2. Copy the .uf2 file to the mounted USB drive"
echo ""
echo "Built firmware files:"
for config in "${BUILD_CONFIGS[@]}"; do
    SHIELD=$(echo "$config" | jq -r '.shield')
    BOARD=$(echo "$config" | jq -r '.board')
    ARTIFACT_NAME=$(echo "$config" | jq -r '."artifact-name" // empty')
    if [ -n "$ARTIFACT_NAME" ]; then
        OUTPUT_NAME="$ARTIFACT_NAME"
    else
        OUTPUT_NAME="${SHIELD}-${BOARD}-zmk"
    fi
    echo "  - ${SHIELD}: $BUILD_DIR/${OUTPUT_NAME}.uf2"
done
echo ""
if [ "$BUILD_DONGLE_LOGGING" = "true" ]; then
    echo -e "${BLUE}Debug version (with USB logging):${NC}"
    echo "  - Dongle:      $BUILD_DIR/dactyl_manuform_5x6_dongle-logging.uf2"
    echo ""
fi
echo -e "${YELLOW}Tips:${NC}"
echo "  - For clean build: PRISTINE=true ./build-local.sh"
echo "  - For sequential build: PARALLEL=false ./build-local.sh"
echo "  - Enable dongle logging build: BUILD_DONGLE_LOGGING=true ./build-local.sh"
echo "  - Use local ZMK: USE_LOCAL_ZMK=true ./build-local.sh"
echo "  - Set local ZMK path: LOCAL_ZMK_PATH=/path/to/zmk USE_LOCAL_ZMK=true ./build-local.sh"
echo ""
echo -e "${YELLOW}Fork options:${NC}"
echo "  - Personal fork (Zephyr 4.1, per-half HID batteries):"
echo "      USE_HID_BATTERY=true USE_PERSONAL_FORK=true ./build-local.sh"
echo "  - Upstream PR #2938 branch (predates Zephyr 4.1):"
echo "      USE_HID_BATTERY=true ./build-local.sh"
echo "  - Local in-progress work tree:"
echo "      USE_LOCAL_ZMK=true LOCAL_ZMK_PATH=$LOCAL_ZMK_PATH ./build-local.sh"
echo "  - Unpushed branch in another ZMK clone (reuses this workspace and"
echo "    leaves that clone untouched):"
echo "      ZMK_SRC=/path/to/zmk ZMK_SRC_BRANCH=my-branch ./build-local.sh"
echo ""
echo -e "${YELLOW}Maintenance:${NC}"
echo "  - To clean workspace: rm -rf .zmk-workspace"
