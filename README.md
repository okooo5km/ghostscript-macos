# ghostscript-macos

Pre-built macOS universal binary (arm64 + x86_64) of [Ghostscript](https://ghostscript.com/) for PDF compression.

## Download

Grab the latest release from the [Releases](https://github.com/okooo5km/ghostscript-macos/releases) page:

```bash
curl -L -o ghostscript-universal.tar.xz \
  https://github.com/okooo5km/ghostscript-macos/releases/download/v10.06.0/ghostscript-10.06.0-universal.tar.xz
tar xf ghostscript-universal.tar.xz
```

## Usage

```bash
./ghostscript/gs -dBATCH -dNOPAUSE -dSAFER -sDEVICE=pdfwrite \
  -I./ghostscript/share/ghostscript/10.06.0/Resource/Init \
  -sOutputFile=output.pdf input.pdf
```

## What's Included

- `gs` — Ghostscript universal binary with all non-system dependencies statically linked
- `share/ghostscript/10.06.0/Resource/` — Init scripts, fonts, CMap, ICC profiles
- `share/ghostscript/fonts/` — Standard PostScript fonts (GPL)

## Build Details

- **Source**: [Ghostscript 10.06.0](https://github.com/ArtifexSoftware/ghostpdl-downloads/releases/tag/gs10060)
- **Architecture**: Universal (arm64 + x86_64)
- **Linking**: All non-system dependencies statically linked
- **System dependencies only**: libz, libSystem, libiconv, libc++, libexpat

### Excluded (not needed for PDF compression)

- tesseract (OCR)
- leptonica (image processing for OCR)
- libarchive (archive handling)

## Building from Source

### Prerequisites

```bash
brew install pkgconf fontconfig freetype jbig2dec jpeg-turbo \
  libpng libtiff little-cms2 openjpeg libidn
```

### Build

```bash
git clone https://github.com/okooo5km/ghostscript-macos.git
cd ghostscript-macos
bash scripts/build-gs.sh
```

The built binary will be at `build/install/bin/gs`.

## License

Ghostscript is licensed under [AGPL-3.0](LICENSE). See [NOTICE](NOTICE) for third-party library licenses.

## Credits

- [Artifex Software](https://artifex.com/) — Ghostscript authors
- Built for use with [Zipic](https://zipic.5km.tech/) image compression tool
