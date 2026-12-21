#!/usr/bin/env bash
set -Eeuo pipefail
REPOSITORY="https://github.com/im-ali-ahmad/packit.git"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/packit"
BUILD_DIR="$CACHE_DIR/repository"
INSTALL_DIR="$CACHE_DIR/tmp-install-packit"
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'
die() {
  printf "${RED}${BOLD}ERROR:${RESET} ${RED}%s${RESET}\n" "$1" >&2
  exit 1
}
info() {
  printf "\n${BLUE}${BOLD}==>${RESET} ${CYAN}%s${RESET}\n" "$1"
}
success() {
  printf "${GREEN}${BOLD}✓${RESET} ${GREEN}%s${RESET}\n" "$1"
}
warning() {
  printf "${YELLOW}${BOLD}!${RESET} ${YELLOW}%s${RESET}\n" "$1"
}
for dependency in git cargo rustc; do
  command -v "$dependency" >/dev/null 2>&1 ||
    die "Missing dependency: $dependency"
done
info "Checking Rust toolchain"
printf "${CYAN}"
rustc --version
cargo --version
printf "${RESET}"
info "Preparing repository cache"
mkdir -p "$CACHE_DIR"
if [[ -d "$BUILD_DIR/.git" ]]; then
  cd "$BUILD_DIR"
  git pull --ff-only ||
    die "Failed to update PackIt repository."
else
  rm -rf "$BUILD_DIR"
  git clone "$REPOSITORY" "$BUILD_DIR" ||
    die "Failed to clone PackIt repository."
  cd "$BUILD_DIR"
fi
success "Repository ready"
info "Building PackIt"
cargo build --release
EXECUTABLE="$BUILD_DIR/target/release/packit"
[[ -x "$EXECUTABLE" ]] ||
  die "PackIt executable was not generated."
success "Build completed"
info "Preparing installation archive"
rm -rf "$INSTALL_DIR"
mkdir -p "$INSTALL_DIR"
cp "$EXECUTABLE" "$INSTALL_DIR/packit"
cp README.md LICENSE "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/packit"
cd "$INSTALL_DIR"
tar -czf packit.tar.gz packit README.md LICENSE
VERSION=$(./packit version --only-numbers)
[[ -n "$VERSION" ]] ||
  die "Failed to determine PackIt version."

cat > packit-config.toml <<EOF
type = "TARLOCAL"
path = "packit.tar.gz"
[[commands]]
file = "packit"
name = "packit"
[project]
uid = "packit.cli"
name = "PackIt"
description = "A simple tool to package your project into a distributable format."
author = ["im-ali-ahmad"]
version = "$VERSION"
license = "MIT"
EOF
info "Installing PackIt $VERSION"
./packit build packit-config.toml --install
success "PackIt installation completed"
info "Cleaning temporary files"
rm -rf "$INSTALL_DIR"
success "Temporary files cleaned"
printf "\n${GREEN}${BOLD}✓ PackIt %s installed successfully!${RESET}\n\n" "$VERSION"
