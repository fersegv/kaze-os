#!/usr/bin/env bash
# Kaze OS — compila Kaze Desktop (compositor, barra, archivos y portal) desde
# github.com/fersegv/kaze-desktop, en una etapa aparte: las herramientas de compilar
# no acaban en el sistema, solo el resultado (en /out, que la receta copia a /).
set -euo pipefail

dnf -y install --setopt=install_weak_deps=False \
  rust cargo gcc git pkgconf-pkg-config \
  gtk4-devel gtk4-layer-shell-devel libxkbcommon-devel wayland-devel \
  mesa-libEGL-devel mesa-libgbm-devel libdrm-devel systemd-devel libinput-devel libseat-devel

git clone --depth 1 https://github.com/fersegv/kaze-desktop.git /tmp/kaze-desktop
cd /tmp/kaze-desktop
version="$(git log -1 --format='%h · %s · %cs')"
echo "Kaze Desktop: $version"

cargo build --release --locked
bash ./instalar.sh /out
mkdir -p /out/usr/share/kaze
echo "$version" >/out/usr/share/kaze/version
