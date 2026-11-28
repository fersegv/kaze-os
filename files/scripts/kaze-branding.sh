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

# Refresca la caché de iconos para que aparezca el logo en el menú
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true

# --- Sesión de Kaze en la pantalla de inicio de sesión ------------------------
# (Git en Windows no guarda el permiso de ejecución, así que se lo damos aquí)
chmod 755 /usr/bin/kaze-sesion

echo "Kaze OS: marca aplicada ✓"
