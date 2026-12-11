#!/usr/bin/env bash
# Kaze OS — ajustes de marca que hay que hacer durante la compilación
set -euo pipefail

# --- Pantalla de arranque (Plymouth) ---------------------------------------
# Nuestro tema usa el motor "two-step" de Fedora. Copiamos las imágenes de la
# animación del tema spinner, pero sin pisar nuestro watermark.png (el logo).
THEME=/usr/share/plymouth/themes/kaze
if [ -d /usr/share/plymouth/themes/spinner ]; then
  for f in /usr/share/plymouth/themes/spinner/*.png; do
    b=$(basename "$f")
    [ -e "$THEME/$b" ] || cp "$f" "$THEME/$b"
  done
fi

# --- Tema de KDE por defecto ------------------------------------------------
# Fedora trae sus propios valores por defecto. Cualquier fichero de config que
# apunte al tema de Fedora pasa a apuntar al de Kaze OS.
for dir in /etc/xdg /usr/share/kde-settings; do
  [ -d "$dir" ] || continue
  grep -rl --null "^LookAndFeelPackage=" "$dir" 2>/dev/null | while IFS= read -r -d '' f; do
    sed -i 's/^LookAndFeelPackage=.*/LookAndFeelPackage=org.kazeos.desktop/' "$f"
  done
done

# Fondo por defecto también en el tema de Fedora, por si algo lo sigue usando
for d in /usr/share/plasma/look-and-feel/org.fedoraproject.fedora.desktop/contents; do
  [ -f "$d/defaults" ] || continue
  sed -i 's/^Image=.*/Image=KazeOS/' "$d/defaults"
done

# El fondo "por defecto" del sistema (el que usa la pantalla de inicio de sesión
# si no encuentra otro) apunta al de Fedora: que apunte al de Kaze
for nombre in Default Next; do
  enlace=/usr/share/wallpapers/$nombre
  if [ -L "$enlace" ]; then
    ln -sfn KazeOS "$enlace"
    echo "Kaze OS: fondo $nombre -> KazeOS"
  fi
done

# Refresca la caché de iconos para que aparezca el logo en el menú
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true

# --- Sesión de Kaze en la pantalla de inicio de sesión ------------------------
# (Git en Windows no guarda el permiso de ejecución, así que se lo damos aquí)
chmod 755 /usr/bin/kaze-sesion

# --- Llavero de contraseñas ----------------------------------------------------
# Que la pantalla de inicio de sesión abra el llavero con tu contraseña (Fedora ya
# lo trae; por si acaso, si no está, se añade al final)
for pam in /etc/pam.d/sddm /usr/lib/pam.d/sddm; do
  [ -f "$pam" ] || continue
  grep -q pam_gnome_keyring "$pam" && continue
  printf '%s\n' \
    '-auth       optional      pam_gnome_keyring.so' \
    '-session    optional      pam_gnome_keyring.so auto_start' >>"$pam"
  echo "Kaze OS: llavero añadido a $pam"
done

# --- Actualizaciones que no se pierden -----------------------------------------
# Kaze OS guarda /boot dentro del propio sistema. systemd, por su cuenta, monta
# además ahí la partición de arranque (EFI) cuando alguien la mira; al apagar,
# la actualización descargada intenta escribir en /boot, se encuentra con ese
# montaje y falla ("Remounting /boot read-write: Invalid argument"): se arranca
# otra vez con la versión de antes. Sin ese montaje automático, se aplica bien.
mkdir -p /etc/systemd/system
ln -sfn /dev/null /etc/systemd/system/boot.automount

# --- Arranque sin esperas de más -------------------------------------------------
# Lo de las carpetas de red del tipo NFS arranca siempre, lo uses o no, y hace
# que la pantalla de inicio espere a la red (varios segundos en cada arranque).
# Se saca del arranque: una carpeta NFS normal se sigue pudiendo montar; quien
# use NFS con Kerberos lo vuelve a activar con
# `sudo systemctl enable --now gssproxy nfs-client.target`.
for unidad in nfs-client.target gssproxy.service; do
  if systemctl disable "$unidad" 2>/dev/null; then
    echo "Kaze OS: $unidad ya no arranca solo"
  fi
done

# --- Kaze Desktop ---------------------------------------------------------------
if [ -x /usr/bin/kaze-compositor ]; then
  echo "Kaze OS: Kaze Desktop incluido ($(cat /usr/share/kaze/version 2>/dev/null))"
else
  echo "Kaze OS: ¡ojo! no está Kaze Desktop en la imagen" >&2
fi

echo "Kaze OS: marca aplicada ✓"
