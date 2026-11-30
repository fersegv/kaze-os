#!/usr/bin/bash
# Convierte la imagen de Kaze OS en "Kaze OS en vivo" (corre dentro del contenedor,
# al construir la imagen). Sigue el contrato de ISOs de Titanoboa:
# https://github.com/ublue-os/titanoboa
set -euxo pipefail

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# /root es un enlace a /var/roothome: que exista
mkdir -p "$(realpath -m /root)"
# En la imagen /var viene casi vacío: dracut necesita /var/tmp
mkdir -p /var/tmp
chmod 1777 /var/tmp

# ── 1. Arranque en vivo: un initramfs que sabe montar el sistema desde el USB ──
dnf install -y dracut-live
kernel="$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -exec test -e '{}/vmlinuz' \; -printf '%P\n' | sort -V | tail -n 1)"
test -n "$kernel"
DRACUT_NO_XATTR=1 dracut -v --force --zstd --reproducible --no-hostonly \
  --add "dmsquash-live dmsquash-live-autooverlay" \
  "/usr/lib/modules/${kernel}/initramfs.img" "${kernel}"

# ── 2. Arranque UEFI: shim y GRUB donde Titanoboa los busca (/boot/efi/EFI) ──
arq="$(uname -m)"
if [ "$arq" = "x86_64" ]; then
  dnf install -y grub2-efi-x64-cdboot
else
  dnf install -y grub2-efi-aa64-modules
fi
mkdir -p /boot/efi
if compgen -G "/usr/lib/efi/*/*/EFI" >/dev/null; then
  cp -av /usr/lib/efi/*/*/EFI /boot/efi/
elif [ -d /usr/lib/bootupd/updates/EFI ]; then
  cp -av /usr/lib/bootupd/updates/EFI /boot/efi/
fi
# El "fallback" del shim arrancaría otra cosa: en su sitio, GRUB
if [ "$arq" = "x86_64" ]; then
  cp -v /boot/efi/EFI/fedora/grubx64.efi /boot/efi/EFI/BOOT/fbx64.efi
  test -f /boot/efi/EFI/BOOT/BOOTX64.EFI
else
  cp -v /boot/efi/EFI/fedora/grubaa64.efi /boot/efi/EFI/BOOT/fbaa64.efi
  test -f /boot/efi/EFI/BOOT/BOOTAA64.EFI
fi

# ── 3. Lo propio del modo en vivo (usuario, entrar solo, "Instalar Kaze OS") ──
cp -a "$AQUI/sistema/." /
chmod 0755 /usr/libexec/kaze-vivo-preparar
chmod 0440 /etc/sudoers.d/kaze-vivo
systemctl enable kaze-vivo-preparar.service
# Qué imagen instala "Instalar Kaze OS" (la lee /usr/libexec/kaze-instalar)
echo "imagen=${IMAGEN:-ghcr.io/fersegv/kaze-os:latest}" >> /usr/share/kaze/vivo

# ── 3b. Kaze OS dentro de la ISO: se instala desde el USB, sin Internet ──
# La misma imagen de la que parte esta ISO, guardada tal cual (formato OCI). El
# instalador la usa si está (/usr/libexec/kaze-instalar); si no, la descarga.
if [ "${KAZE_ISO_SIN_IMAGEN:-}" != 1 ]; then
  rm -rf /usr/share/kaze/imagen
  # (sin las firmas: el formato OCI en disco no las admite; el sistema instalado
  # comprueba las firmas al actualizarse desde ghcr.io)
  skopeo copy --insecure-policy --remove-signatures --retry-times 3 \
    "docker://${IMAGEN:-ghcr.io/fersegv/kaze-os:latest}" "oci:/usr/share/kaze/imagen:latest"
  test -f /usr/share/kaze/imagen/index.json
  du -sh /usr/share/kaze/imagen
fi

# En vivo no hay Bienvenida (no se crea ninguna cuenta) ni apps que instalar solas:
# todo lo que se descargase iría a la memoria RAM
mkdir -p /var/lib/kaze
touch /var/lib/kaze/bienvenida-terminada
systemctl disable kaze-bienvenida-preparar.service kaze-bienvenida-apps.service || true
for unidad in system-flatpak-setup.service system-flatpak-setup.timer \
  rpm-ostreed-automatic.timer bootc-fetch-apply-updates.timer uupd.timer \
  rpm-ostree-countme.timer flatpak-system-update.timer; do
  systemctl mask "$unidad" || true
done
for unidad in user-flatpak-setup.service user-flatpak-setup.timer flatpak-user-update.timer; do
  systemctl --global mask "$unidad" || true
done

# Idioma (español, si el sistema lo trae). El nombre del equipo va en el menú de
# arranque (systemd.hostname=kaze-os): /etc/hostname aquí no se guarda
if locale -a 2>/dev/null | grep -qi '^es_ES\.utf-\?8$'; then
  echo 'LANG=es_ES.UTF-8' >/etc/locale.conf
fi

# ── 4. Sitio para instalar ──
# En vivo, / está en la RAM y /var/tmp sería muy pequeño; al instalar hace falta
# bastante sitio temporal: un tmpfs más grande.
rm -rf /var/tmp
mkdir -p /var/tmp
cat >/etc/systemd/system/var-tmp.mount <<'FIN'
[Unit]
Description=Kaze OS en vivo: más sitio en /var/tmp

[Mount]
What=tmpfs
Where=/var/tmp
Type=tmpfs
Options=size=50%%,nr_inodes=1m,x-systemd.graceful-option=usrquota

[Install]
WantedBy=local-fs.target
FIN
systemctl enable var-tmp.mount

# ── 5. El menú de arranque del USB ──
mkdir -p /usr/lib/bootc-image-builder
cp "$AQUI/iso.yaml" /usr/lib/bootc-image-builder/iso.yaml

dnf clean all
