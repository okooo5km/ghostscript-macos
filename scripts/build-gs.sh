#!/bin/bash
# build-gs.sh — Build Ghostscript with static linking for macOS
# Created by okooo5km(十里)
set -euo pipefail

GS_VERSION="${GS_VERSION:-10.06.0}"
GS_TAG="gs$(echo "$GS_VERSION" | tr -d '.')"
HOMEBREW_PREFIX=$(brew --prefix)
WORKDIR="$(pwd)/build"
INSTALL_PREFIX="$WORKDIR/install"

echo "=== Building Ghostscript $GS_VERSION for $(uname -m) ==="

# 1. Download Ghostscript source
mkdir -p "$WORKDIR"
cd "$WORKDIR"

if [ ! -f "ghostpdl-${GS_VERSION}.tar.xz" ]; then
    echo "--- Downloading Ghostscript source ---"
    curl -L -o "ghostpdl-${GS_VERSION}.tar.xz" \
        "https://github.com/ArtifexSoftware/ghostpdl-downloads/releases/download/${GS_TAG}/ghostpdl-${GS_VERSION}.tar.xz"
fi

echo "--- Extracting source ---"
tar xf "ghostpdl-${GS_VERSION}.tar.xz"
cd "ghostpdl-${GS_VERSION}"

# 2. Remove vendored libraries (use system ones like Homebrew formula does)
echo "--- Removing vendored libraries ---"
for lib in expat freetype jbig2dec jpeg lcms2mt libpng openjpeg tiff zlib; do
    rm -rf "$lib"
done
# Remove OCR/Archive components (not needed for PDF compression)
rm -rf leptonica tesseract

# 3. Create static-only staging directory
# Key trick: only .a files, no .dylib — forces linker to use static libs
echo "--- Preparing static dependencies ---"
STATIC_DIR="$WORKDIR/static-deps"
mkdir -p "$STATIC_DIR/lib" "$STATIC_DIR/include" "$STATIC_DIR/lib/pkgconfig"

CORE_DEPS="jbig2dec libtiff libpng jpeg-turbo little-cms2 libidn fontconfig freetype openjpeg"
TRANS_DEPS="gettext zstd xz brotli pcre2 bzip2"

for pkg in $CORE_DEPS $TRANS_DEPS; do
    PKG_DIR="$HOMEBREW_PREFIX/opt/$pkg"
    if [ ! -d "$PKG_DIR" ]; then
        echo "  Warning: $pkg not found at $PKG_DIR, skipping"
        continue
    fi
    echo "  Collecting static libs from $pkg"
    cp "$PKG_DIR/lib/"*.a "$STATIC_DIR/lib/" 2>/dev/null || true
    cp -R "$PKG_DIR/include/"* "$STATIC_DIR/include/" 2>/dev/null || true
    cp "$PKG_DIR/lib/pkgconfig/"*.pc "$STATIC_DIR/lib/pkgconfig/" 2>/dev/null || true
done

# Fix pkg-config files to point to our static dir
if command -v sed &>/dev/null; then
    for pc in "$STATIC_DIR/lib/pkgconfig/"*.pc; do
        [ -f "$pc" ] || continue
        sed -i.bak "s|$HOMEBREW_PREFIX/opt/[^/]*/|$STATIC_DIR/|g" "$pc"
        rm -f "${pc}.bak"
    done
fi

# 4. Configure
echo "--- Configuring Ghostscript ---"
export LDFLAGS="-L$STATIC_DIR/lib"
export CFLAGS="-O2 -I$STATIC_DIR/include"
export CPPFLAGS="-I$STATIC_DIR/include"
export PKG_CONFIG_PATH="$STATIC_DIR/lib/pkgconfig"

# Explicit transitive dependency libs for static linking:
# - freetype needs: libpng, libbz2
# - fontconfig needs: libintl (gettext), libexpat
# - libtiff needs: libzstd, liblzma (xz)
# - libintl needs: CoreFoundation (for language preferences on macOS)
# - various libs need: libz (system)
export LIBS="-lpng16 -lbz2 -lintl -lzstd -llzma -lz -lbrotlidec -lbrotlicommon -framework CoreFoundation"

# Disable dynamic library search paths that could pull in .dylib
export DYLD_LIBRARY_PATH=""

./configure \
    --prefix="$INSTALL_PREFIX" \
    --disable-compile-inits \
    --disable-cups \
    --disable-gtk \
    --with-system-libtiff \
    --without-x \
    --without-tesseract

# 5. Build and install
echo "--- Building ($(sysctl -n hw.ncpu) cores) ---"
make -j"$(sysctl -n hw.ncpu)"
make install

# 6. Verify the binary
echo ""
echo "=== Build complete ==="
echo "--- Binary info ---"
file "$INSTALL_PREFIX/bin/gs"
echo ""
echo "--- Dynamic dependencies ---"
otool -L "$INSTALL_PREFIX/bin/gs"
echo ""
echo "--- Binary size ---"
ls -lh "$INSTALL_PREFIX/bin/gs"
