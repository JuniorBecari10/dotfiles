#!/usr/bin/env bash
set -euo pipefail

PROGRAMS="$HOME/programs"
PARENT="$PROGRAMS/src"
ASEPRITE="$PARENT/aseprite"

# 0. Remove old installation.
# Doesn't stop the script if it fails.
rm -rf "$ASEPRITE" && true
rm "$PROGRAMS/aseprite" && true

# 1. Dependencies (installing as orphan packages)
sudo xbps-install -Sy -A \
  git curl unzip cmake ninja pkg-config clang \
  libcxx-devel libcxxabi-devel \
  fontconfig-devel freetype-devel harfbuzz-devel zlib-devel \
  libX11-devel libXcursor-devel libXi-devel libXrandr-devel \
  libXext-devel libXrender-devel libglvnd-devel

# 2. Get last release
TAG=$(curl -fsSL https://api.github.com/repos/aseprite/aseprite/releases/latest \
      | grep -m1 '"tag_name"' | cut -d'"' -f4)
echo ">> Last release: $TAG"

# 3. Shallow clone, only from tag
mkdir -p "$PARENT"
if [ ! -d "$ASEPRITE" ]; then
  git clone --branch "$TAG" --single-branch --depth 1 \
      --recursive --shallow-submodules \
      https://github.com/aseprite/aseprite.git "$ASEPRITE
    "
fi
cd "$ASEPRITE"

# 4. Download Skia
source laf/misc/platform.sh # define $cpu
skia_tag=$(cat laf/misc/skia-tag.txt)

SKIA_DIR="$ASEPRITE/.deps/skia-$(echo "$skia_tag" | cut -d '-' -f 1)"
SKIA_LIB_DIR="$SKIA_DIR/out/Release-$cpu"

if [ ! -d "$SKIA_LIB_DIR" ]; then
  mkdir -p "$SKIA_DIR"

  skia_url=$(bash laf/misc/skia-url.sh Release)
  skia_file=$(basename "$skia_url")

  [ -f "$SKIA_DIR/$skia_file" ] || curl -L -o "$SKIA_DIR/$skia_file" "$skia_url"
  unzip -n -d "$SKIA_DIR" "$SKIA_DIR/$skia_file"
fi

echo ">> Skia: $SKIA_DIR"

# 5. Join C++ library from the downloaded Skia one
skia_file=$(basename "$(bash laf/misc/skia-url.sh Release)")

export CC=clang CXX=clang++
EXTRA_FLAGS=()

if [[ "$skia_file" == *libc++* ]]; then
  echo ">> Skia is libc++: using clang + libc++"
  EXTRA_FLAGS+=(
    -DCMAKE_CXX_FLAGS="-stdlib=libc++ -include algorithm -include cstring -include cstdint"
    -DCMAKE_EXE_LINKER_FLAGS="-stdlib=libc++"
  )
else
  echo ">> Skia is libstdc++: using clang with system's libstdc++"
fi

# 6. cmake + ninja (clean build)
rm -rf build
cmake -S . -B build -G Ninja \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DLAF_BACKEND=skia \
  -DSKIA_DIR="$SKIA_DIR" \
  -DSKIA_LIBRARY_DIR="$SKIA_LIB_DIR" \
  "${EXTRA_FLAGS[@]}"

ninja -C build aseprite

# 7. Symlink im ~/programs
mkdir -p "$PROGRAMS"
ln -sf "$ASEPRITE/build/bin/aseprite" "$PROGRAMS/aseprite"

echo ">> Done: $PROGRAMS/aseprite -> $ASEPRITE/build/bin/aseprite"
echo
echo "Don't forget to remove the dependencies using either:"
echo "| sudo xbps-remove -Oo"
echo "| x ro"
