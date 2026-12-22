#!/usr/bin/env bash
# Multimedia, 2D/3D, audio, astronomy and mapping workstation
# Target: Debian 12 (Bookworm) and compatible Debian/Ubuntu systems.
# Run: chmod +x install_media_gis.sh && ./install_media_gis.sh
# Optional: ./install_media_gis.sh --no-recommends
set -Eeuo pipefail

NO_RECOMMENDS=0
[[ "${1:-}" == "--no-recommends" ]] && NO_RECOMMENDS=1

if [[ "${EUID}" -eq 0 ]]; then
  SUDO=()
else
  command -v sudo >/dev/null 2>&1 || {
    echo "Please install sudo or run this script as root." >&2
    exit 1
  }
  SUDO=(sudo)
fi

if ! command -v apt-get >/dev/null 2>&1; then
  echo "This script requires apt-get (Debian/Ubuntu)." >&2
  exit 1
fi

echo "==> Refreshing package lists..."
"${SUDO[@]}" apt-get update

echo "==> Installing common build tools and graphics/compute libraries..."
BASE_PACKAGES=(
  build-essential cmake ninja-build meson pkg-config git curl wget ca-certificates
  software-properties-common
  python3 python3-pip python3-venv python3-dev
  gcc g++ clang llvm lld
  make autoconf automake libtool
  gdb
  mesa-utils mesa-va-drivers mesa-vulkan-drivers vulkan-tools
  libgl1 libglx-mesa0 libegl1 libgles2 libglu1-mesa-dev
  libvulkan-dev libgl-dev libegl-dev libgles-dev
  libdrm-dev libgbm-dev libx11-dev libxext-dev libxrandr-dev
  libxinerama-dev libxcursor-dev libxi-dev libxfixes-dev
  libwayland-dev wayland-protocols
  libxkbcommon-dev libxkbcommon-x11-dev
  libgtk-3-dev libgtk-4-dev qtbase5-dev qt6-base-dev
  libsdl2-dev libsdl2-image-dev libsdl2-mixer-dev libsdl2-ttf-dev
  libsfml-dev libopenal-dev libalut-dev
  libassimp-dev libbullet-dev libode-dev libembree-dev
  libopencv-dev libopenimageio-dev libopenexr-dev libtiff-dev
  libjpeg-dev libpng-dev libwebp-dev libavif-dev libheif-dev
  libfreetype6-dev libfontconfig1-dev libharfbuzz-dev
  libxml2-dev libjson-c-dev libcurl4-openssl-dev
  libboost-all-dev
)

AUDIO_PACKAGES=(
  ffmpeg ffmpegthumbnailer sox libsox-fmt-all
  audacity ardour lmms
  gstreamer1.0-tools gstreamer1.0-plugins-base
  gstreamer1.0-plugins-good gstreamer1.0-plugins-bad
  gstreamer1.0-plugins-ugly gstreamer1.0-libav
  pipewire pipewire-audio pipewire-alsa pipewire-pulse wireplumber
  qpwgraph pavucontrol
  libasound2-dev libpulse-dev libpipewire-0.3-dev
  libjack-jackd2-dev libportaudio2 portaudio19-dev
  libsndfile1 libsndfile1-dev libsamplerate0-dev
  libfftw3-dev librubberband-dev libflac-dev libvorbis-dev
  libopus-dev libmp3lame-dev libmpg123-dev libavcodec-dev
  libavformat-dev libavfilter-dev libavutil-dev libswresample-dev
)

GRAPHICS_APPS=(
  inkscape gimp blender freecad openscad meshlab
  krita darktable
)

ENGINEERING_APPS=(
  kicad kicad-libraries kicad-packages3d
)

ASTRO_MAP_APPS=(
  kstars stellarium celestia
  gpxsee qgis gpsbabel marble
)

EXTRA_APPS=(
  obs-studio vlc
)

# OpenBoardView is not consistently packaged in Debian repositories.
# Install it separately if a supported Flatpak remote/package is available.
OPTIONAL_PACKAGES=(
  flatpak
)

if (( NO_RECOMMENDS )); then
  echo "==> Installing without apt recommended packages..."
  "${SUDO[@]}" apt-get install -y --no-install-recommends \
    "${BASE_PACKAGES[@]}" "${AUDIO_PACKAGES[@]}" \
    "${GRAPHICS_APPS[@]}" "${ENGINEERING_APPS[@]}" \
    "${ASTRO_MAP_APPS[@]}" "${EXTRA_APPS[@]}" "${OPTIONAL_PACKAGES[@]}"
else
  "${SUDO[@]}" apt-get install -y \
    "${BASE_PACKAGES[@]}" "${AUDIO_PACKAGES[@]}" \
    "${GRAPHICS_APPS[@]}" "${ENGINEERING_APPS[@]}" \
    "${ASTRO_MAP_APPS[@]}" "${EXTRA_APPS[@]}" "${OPTIONAL_PACKAGES[@]}"
fi

echo
echo "==> Checking OpenBoardView availability..."
if apt-cache show openboardview >/dev/null 2>&1; then
  "${SUDO[@]}" apt-get install -y openboardview
else
  echo "OpenBoardView is not available as an apt package in the enabled repositories."
  echo "Check its upstream releases: https://github.com/OpenBoardView/OpenBoardView"
  echo "Download the Linux release/package matching your system and install it manually."
fi

echo
echo "==> Optional Flatpak setup (not required for the apt applications)..."
if command -v flatpak >/dev/null 2>&1; then
  if ! flatpak remote-list --columns=name 2>/dev/null | grep -qx flathub; then
    "${SUDO[@]}" flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo || true
  fi
fi

echo
echo "==> Finished."
echo "Installed groups:"
echo "  - 2D: Inkscape, GIMP, Krita, darktable"
echo "  - 3D/CAD: Blender, FreeCAD, OpenSCAD, MeshLab"
echo "  - Electronics: KiCad"
echo "  - Audio/video: FFmpeg, Audacity, Ardour, LMMS, OBS Studio, VLC"
echo "  - Astronomy: KStars, Stellarium, Celestia"
echo "  - Mapping/GPS: GPXSee, QGIS, GPSBabel, Marble"
echo
echo "Notes:"
echo "  * KStars is the astronomy application (assuming 'kstar' meant KStars)."
echo "  * For Debian 12, package versions come from your configured APT repositories."
echo "  * This installs development libraries as well as end-user applications."
echo "  * Some packages may be unavailable on non-Debian derivatives."
