#!/usr/bin/env bash
#
# Final reproducible script to run the 'vn' container.
# It handles both Hardware (hw) and CRD (crd) login sessions.
#
# Usage:
#   ./start_vnpy.sh hw       (For the physical monitor)
#   ./start_vnpy.sh crd      (For Chrome Remote Desktop)
#

set -e

# --- 1. Argument Handling ---
MODE="$1"
if [[ "$MODE" != "hw" && "$MODE" != "crd" ]]; then
    echo "Error: Must specify mode." >&2
    echo "Usage: $0 hw" >&2
    echo "   or: $0 crd" >&2
    exit 1
fi

# --- 2. Stop Old Container ---
echo "Stopping old 'vn' container (if any)..."
docker rm -f vn || true

# --- 3. Build Docker Arguments Array ---
# This is a safer way to build a command with optional parts
DOCKER_RUN_ARGS=()

# --- 3a. Add Common Arguments (from your history) ---
DOCKER_RUN_ARGS+=(
  -itd
  --name vn
  --gpus all
  --shm-size="950gb"
  --network host
  -v "$HOME/eonC256CodeLab:/root/myCodeLab/host"
  -v "/mnt/data:/root/myCodeLab/data_host"
)

# --- 3b. Add Session-Specific Arguments ---
if [ "$MODE" == "hw" ]; then
    # --- HARDWARE (HW) MODE ---
    echo "[HW Mode] Using physical display :0"
    echo "WARNING: This mode requires 'xhost +local:docker' to be run"
    echo "         on the host's physical monitor desktop session."

    xhost +local:docker
    DOCKER_RUN_ARGS+=(
      -e DISPLAY=":0"
      -v /tmp/.X11-unix:/tmp/.X11-unix:rw
    )

else
    # --- CHROME REMOTE DESKTOP (CRD) MODE ---
    echo "[CRD Mode] Using virtual display $DISPLAY"
    
    if [ -z "$DISPLAY" ]; then
        echo "ERROR: \$DISPLAY is not set in CRD mode." >&2
        exit 1
    fi
    
    # --- 2. Find and copy the real X11 Auth Cookie ---
    echo "Finding GDM X11 cookie..."
    AUTH_FILE_PATH=$(ps aux | grep Xorg | grep -o '\-auth [^ ]*' | cut -d' ' -f2)

    if [ -z "$AUTH_FILE_PATH" ]; then
        echo "ERROR: Could not find Xorg auth file. Is the desktop running?"
        exit 1
    fi

    echo "Found cookie at $AUTH_FILE_PATH"
    export DOCKER_COOKIE_PATH="/home/eon/.docker_cookie"

    echo "Copying cookie to $DOCKER_COOKIE_PATH"
    sudo cp "$AUTH_FILE_PATH" "$DOCKER_COOKIE_PATH"
    sudo chown eon:eon "$DOCKER_COOKIE_PATH"
    echo "Cookie copied and permissions set."

    DOCKER_RUN_ARGS+=(
      -e DISPLAY="$DISPLAY"
      -v /tmp/.X11-unix:/tmp/.X11-unix:rw
      -v "$DOCKER_COOKIE_PATH":/root/.Xauthority:ro
    )
fi

# --- 3c. Add the Image Name ---
DOCKER_RUN_ARGS+=( spacegoing/mydev:pt291eon_vnpy )

# --- 4. Run the Container ---
echo "Starting new 'vn' container..."
# This executes the command safely
docker run "${DOCKER_RUN_ARGS[@]}"

echo "--- Container 'vn' is running. ---"
echo "You can now attach to it with: dbash vn"
