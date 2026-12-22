#!/usr/bin/env bash
# Workstation setup: development libraries, 2D/3D, audio/video, GIS and astronomy
# Target: Debian 12 (Bookworm) and compatible apt-based systems.
# Run: chmod +x install_media_gis.sh && ./install_media_gis.sh
# Optional: ./install_media_gis.sh --no-recommends
set -uo pipefail

NO_RECOMMENDS=0
[[ "${1:-}" == "--no-recommends" ]] && NO_RECOMMENDS=1

if [[ "${EUID}" -eq 0 ]]; then
  SUDO=()
else
  command -v sudo >/dev/null 2>&1 || { echo "Please install sudo or run as root." >&2; exit 1; }
  SUDO=(sudo)
fi

command -v apt-get >/dev/null 2>&1 || { echo "This script requires apt-get." >&2; exit 1; }

echo "==> Refreshing package lists..."
"${SUDO[@]}" apt-get update || { echo "APT update failed; stopping." >&2; exit 1; }

# Each group is installed separately. Missing packages are skipped so one
# unavailable application cannot prevent the other groups from installing.
FAILED_GROUPS=()
SKIPPED_PACKAGES=()

install_group() {
  local label="$1"
  shift
  local -a available=()
  local pkg candidate

  echo
  echo "==> Checking group: ${label}"
  for pkg in "$@"; do
    candidate="$(apt-cache policy "$pkg" 2>/dev/null | awk '/Candidate:/ {print $2; exit}')"
    if [[ -n "$candidate" && "$candidate" != "(none)" ]]; then
      available+=("$pkg")
    else
      echo "  [SKIP] No APT candidate: $pkg"
      SKIPPED_PACKAGES+=("$pkg")
    fi
  done

  if ((${#available[@]} == 0)); then
    echo "  No installable packages in this group."
    return 0
  fi

  local -a apt_args=(install -y)
  (( NO_RECOMMENDS )) && apt_args+=(--no-install-recommends)
  if "${SUDO[@]}" apt-get "${apt_args[@]}" "${available[@]}"; then
    echo "  [OK] ${label}"
  else
    echo "  [ERROR] Group failed: ${label}; continuing with remaining groups."
    FAILED_GROUPS+=("$label")
  fi
}

install_group "Build tools" \
  build-essential cmake ninja-build meson pkg-config git curl wget ca-certificates \
  python3 python3-pip python3-venv python3-dev gcc g++ clang llvm lld \
  make autoconf automake libtool gdb

install_group "Graphics core and 2D/3D development libraries" \
  mesa-utils mesa-va-drivers mesa-vulkan-drivers vulkan-tools \
  libgl1 libglx-mesa0 libegl1 libgles2 libglu1-mesa-dev \
  libvulkan-dev libgl-dev libegl-dev libgles-dev libdrm-dev libgbm-dev \
  libx11-dev libxext-dev libxrandr-dev libxinerama-dev libxcursor-dev \
  libxi-dev libxfixes-dev libwayland-dev wayland-protocols \
  libxkbcommon-dev libxkbcommon-x11-dev

install_group "GUI toolkits and image/data libraries" \
  libgtk-3-dev libgtk-4-dev qtbase5-dev qt6-base-dev \
  libopencv-dev libopenimageio-dev libopenexr-dev libtiff-dev \
  libjpeg-dev libpng-dev libwebp-dev libavif-dev libheif-dev \
  libfreetype6-dev libfontconfig1-dev libharfbuzz-dev \
  libxml2-dev libjson-c-dev libcurl4-openssl-dev libboost-all-dev

install_group "3D engines and model libraries" \
  libsdl2-dev libsdl2-image-dev libsdl2-mixer-dev libsdl2-ttf-dev \
  libsfml-dev libopenal-dev libalut-dev libassimp-dev libbullet-dev \
  libode-dev libembree-dev

install_group "Audio/video libraries and tools" \
  ffmpeg ffmpegthumbnailer sox libsox-fmt-all \
  gstreamer1.0-tools gstreamer1.0-plugins-base gstreamer1.0-plugins-good \
  gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly gstreamer1.0-libav \
  pipewire pipewire-audio pipewire-alsa pipewire-pulse wireplumber \
  qpwgraph pavucontrol libasound2-dev libpulse-dev libpipewire-0.3-dev \
  libjack-jackd2-dev libportaudio2 portaudio19-dev libsndfile1 libsndfile1-dev \
  libsamplerate0-dev libfftw3-dev librubberband-dev libflac-dev libvorbis-dev \
  libopus-dev libmp3lame-dev libmpg123-dev libavcodec-dev libavformat-dev \
  libavfilter-dev libavutil-dev libswresample-dev

install_group "Audio applications" audacity ardour lmms
install_group "2D applications" inkscape gimp krita darktable
install_group "3D and CAD applications" blender freecad openscad meshlab
install_group "Electronics design" kicad kicad-libraries kicad-packages3d
install_group "Astronomy applications" kstars stellarium
install_group "GIS and mapping applications" qgis gpsbabel marble
install_group "Recording and video applications" obs-studio vlc
install_group "Flatpak support" flatpak

echo
echo "==> Optional applications outside the APT package list"
if command -v flatpak >/dev/null 2>&1; then
  if ! flatpak remotes --columns=name 2>/dev/null | grep -qx flathub; then
    "${SUDO[@]}" flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo \
      && echo "  Flathub remote added." \
      || echo "  Could not add Flathub; you can add it later."
  fi
  echo "  GPXSee can be installed separately with: flatpak install flathub org.gpxsee.GPXSee"
else
  echo "  Install Flatpak first if you want GPXSee: sudo apt install flatpak"
fi

echo "  Celestia and OpenBoardView are not included in the APT groups. Use their official release/download pages."
echo "  Celestia: https://celestiaproject.space/download.html"
echo "  OpenBoardView: https://github.com/OpenBoardView/OpenBoardView"

echo
echo "==> Summary"
if ((${#SKIPPED_PACKAGES[@]})); then
  echo "Packages skipped because no APT candidate was found:"
  printf '  - %s\n' "${SKIPPED_PACKAGES[@]}"
else
  echo "No packages were skipped during candidate checks."
fi
if ((${#FAILED_GROUPS[@]})); then
  echo "Groups with installation errors:"
  printf '  - %s\n' "${FAILED_GROUPS[@]}"
else
  echo "No APT group reported an installation error."
fi

echo "Finished. Review any [SKIP] or [ERROR] messages above."
