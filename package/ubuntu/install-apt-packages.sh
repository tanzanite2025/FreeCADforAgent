#!/bin/bash
set -euox pipefail

# Wraps `apt update` so that it is retried upon failure.
apt_update_retryable() {
  local delay
  local log=/tmp/apt-update.log

  # The last delay should be zero so there's no wait after the last attempt
  for delay in 60 120 180 0; do

    if sudo apt-get -o Acquire::Check-Valid-Until=false update -q --error-on=any 2>&1 | tee "$log"; then
      return 0
    fi

    # If a signing key is rejected, no further attempt will succeed.
    if grep -qE 'NO_PUBKEY|EXPKEYSIG|BADSIG|EXPSIG|REVKEYSIG' "$log"; then
      echo "apt rejected a repository signing key; not retrying" >&2
      return 1
    fi

    sleep "$delay"
  done

  return 1
}

# Keep Ubuntu build dependencies on the package set from this dated archive snapshot.
ubuntu_apt_snapshot_timestamp="20261207T000000Z"
ubuntu_apt_snapshot_uri="https://snapshot.ubuntu.com/ubuntu/${ubuntu_apt_snapshot_timestamp}/"
ubuntu_apt_sources_file="/etc/apt/sources.list.d/ubuntu.sources"

if [[ -f "$ubuntu_apt_sources_file" ]]; then
  sudo sed -i "s#^URIs:.*#URIs: ${ubuntu_apt_snapshot_uri}#" "$ubuntu_apt_sources_file"
elif [[ -f /etc/apt/sources.list ]]; then
  sudo sed -i -E "s#https?://([[:alnum:].-]+\.)?ubuntu.com/ubuntu/?#${ubuntu_apt_snapshot_uri}#g" /etc/apt/sources.list
else
  echo "Could not find Ubuntu APT sources to pin to snapshot ${ubuntu_apt_snapshot_timestamp}" >&2
  exit 1
fi

apt_update_retryable

packages=(
  build-essential
  ccache
  cmake
  doxygen
  graphviz
  imagemagick
  libboost-date-time-dev
  libboost-dev
  libboost-filesystem-dev
  libboost-graph-dev
  libboost-iostreams-dev
  libboost-program-options-dev
  libboost-regex-dev
  libboost-serialization-dev
  libboost-thread-dev
  libcoin-dev
  libeigen3-dev
  libexpat1-dev
  libgtest-dev
  libgmock-dev
  libharfbuzz-dev
  libkdtree++-dev
  libmedc-dev
  libocct-data-exchange-dev
  libocct-ocaf-dev
  libocct-visualization-dev
  libopencamlib-dev
  libproj-dev
  libpcl-dev
  libpyside6-dev
  libqt6opengl6-dev
  libqt6svg6-dev
  libshiboken6-dev
  libspnav-dev
  libvtk9-dev
  libx11-dev
  libxerces-c-dev
  libyaml-cpp-dev
  libzipios++-dev
  netgen
  netgen-headers
  ninja-build
  nlohmann-json3-dev
  occt-draw
  pyside6-tools
  python3-cxx-dev
  python3-av
  python-is-python3
  python3-dev
  python3-defusedxml
  python3-git
  python3-lark
  python3-markdown
  python3-matplotlib
  python3-opencamlib
  python3-packaging
  python3-pip
  python3-ply
  python3-pybind11
  python3-pivy
  python3-pyside6.qtcore
  python3-pyside6.qtgui
  python3-pyside6.qtnetwork
  python3-pyside6.qtsvg
  python3-pyside6.qtsvgwidgets
  python3-pyside6.qtwidgets
  qt6-base-dev
  qt6-l10n-tools
  qt6-tools-dev
  qt6-tools-dev-tools
  swig
  xvfb
)

# Install all packages
sudo apt-get -o Acquire::Check-Valid-Until=false install -y --no-install-recommends "${packages[@]}"
