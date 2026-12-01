#!/usr/bin/env bash
# Kaze OS — fuera lo de Plasma que Kaze no usa.
#
# La base (Fedora Kinoite) trae el escritorio Plasma entero. Kaze OS tiene su
# propio escritorio, así que aquí:
#
# 1. Se desactiva el asistente de primer arranque de KDE (plasma-setup): el
#    primer arranque es la Bienvenida de Kaze.
# 2. Se quita la sesión "Plasma" de la pantalla de inicio: solo queda Kaze.
# 3. Se desinstalan las piezas del escritorio Plasma que nada más necesita.
#    Con cuidado: solo se quita un paquete si ningún otro que se queda lo
#    necesita (rpm lo comprueba), así que la pantalla de inicio de sesión y las
#    apps de KDE (Dolphin, Konsole, Discover, Okular…) siguen funcionando. Las
#    apps no se tocan.
set -euo pipefail

# --- 1. El asistente de KDE --------------------------------------------------
systemctl disable plasma-setup.service 2>/dev/null || true
systemctl mask plasma-setup.service 2>/dev/null || true
touch /etc/plasma-setup-done

# --- 2. Solo la sesión de Kaze -----------------------------------------------
rm -fv /usr/share/wayland-sessions/plasma*.desktop /usr/share/xsessions/plasma*.desktop
test -f /usr/share/wayland-sessions/kaze.desktop

# sudo: permisos correctos para lo de Kaze (Git en Windows no los guarda)
[ -f /etc/sudoers.d/kaze ] && chmod 0440 /etc/sudoers.d/kaze

# --- 2b. Arranque más ligero ---------------------------------------------------
# El catálogo de apps para Discover se rehacía en cada arranque tras actualizar
# (más de un minuto y medio en equipos lentos). Discover lo hace solo al abrirlo.
systemctl mask fedora-atomic-desktop-appstream-cache-refresh.service 2>/dev/null || true

# Flathub, listo para instalar apps (antes lo ponía el módulo de apps de serie)
mkdir -p /etc/flatpak/remotes.d
if curl -fsSL --retry 3 -o /etc/flatpak/remotes.d/flathub.flatpakrepo https://dl.flathub.org/repo/flathub.flatpakrepo; then
  echo "Kaze OS: Flathub configurado"
else
  rm -f /etc/flatpak/remotes.d/flathub.flatpakrepo
  echo "Kaze OS: no se ha podido bajar la configuración de Flathub (se pondrá al instalar la primera app)"
fi

# Piezas de KDE que se ponían en marcha solas al entrar en Kaze sin que nada
# las use: el servicio de avisos "push" de KDE, su monedero de contraseñas (Kaze
# usa el llavero), KDE Connect y el agente de pruebas de ubicación
systemctl --global mask kunifiedpush-distributor.service 2>/dev/null || true
for pam in /etc/pam.d/* /usr/lib/pam.d/*; do
  [ -f "$pam" ] && grep -q pam_kwallet "$pam" && sed -i '/pam_kwallet/d' "$pam"
done
for inicio in org.kde.kunifiedpush-distributor org.kde.kdeconnect.daemon geoclue-demo-agent; do
  rm -fv "/etc/xdg/autostart/$inicio.desktop"
done

# --- 2c. La pantalla de inicio de sesión, con el fondo de Kaze -------------------
# Lo normal es /etc/plasmalogin.conf.d/00-kaze.conf; por si esa versión no lo
# lee, el fondo de serie de Plasma también pasa a ser el de Kaze.
for imagen in /usr/share/wallpapers/Next/contents/images*/*; do
  [ -f "$imagen" ] || continue
  case "$imagen" in
    *.png) cp -f /usr/share/kaze-os/inicio.png "$imagen" ;;
    *.jpg | *.jpeg) cp -f /usr/share/kaze-os/inicio.jpg "$imagen" ;;
  esac
done

# --- 3. Piezas de Plasma que sobran -------------------------------------------
# Lo que tiene que seguir en su sitio pase lo que pase
imprescindibles=()
for archivo in \
  /usr/lib/systemd/system/plasmalogin.service \
  /usr/lib/systemd/system/sddm.service \
  /usr/lib64/qt6/plugins/platformthemes/KDEPlasmaPlatformTheme6.so \
  /usr/bin/dolphin /usr/bin/konsole /usr/bin/plasma-discover \
  /usr/bin/nmcli /usr/bin/flatpak /usr/bin/bootc; do
  [ -e "$archivo" ] && imprescindibles+=("$archivo")
done

candidatos=(
  plasma-setup plasma-welcome plasma-welcome-fedora
  plasma-workspace-wallpapers plasma-browser-integration
  kde-connect kdeconnectd kde-connect-libs kde-connect-nautilus
  khelpcenter plasma-drkonqi plasma-vault plasma-thunderbolt plasma-disks plasma-firewall
  kmenuedit krdp krdp-libs krfb krfb-libs kwrited
  kdeplasma-addons plasma-milou plasma-keyboard
  plasma-nm plasma-nm-openvpn plasma-nm-openconnect plasma-nm-vpnc plasma-pa
  bluedevil powerdevil kscreen kde-gtk-config sddm-kcm
  plasma-lookandfeel-fedora
  plasma-desktop plasma-desktop-doc plasma-workspace-x11 kwin-x11
)

antes=$(du -sxm /usr | cut -f1)
quitados=()
cambio=1
while [ "$cambio" -eq 1 ]; do
  cambio=0
  for paquete in "${candidatos[@]}"; do
    rpm -q "$paquete" >/dev/null 2>&1 || continue
    # ¿Lo necesita algún paquete que se queda? Entonces se queda también
    rpm -e --test "$paquete" >/dev/null 2>&1 || continue
    if rpm -e "$paquete" >/dev/null 2>&1; then
      quitados+=("$paquete")
      cambio=1
    fi
  done
done
despues=$(du -sxm /usr | cut -f1)

for archivo in "${imprescindibles[@]}"; do
  if [ ! -e "$archivo" ]; then
    echo "Kaze OS: ¡ojo! al quitar Plasma ha desaparecido $archivo" >&2
    exit 1
  fi
done

echo "Kaze OS: piezas de Plasma quitadas (${#quitados[@]}): ${quitados[*]:-ninguna}"
echo "Kaze OS: se quedan porque algo las necesita: $(for p in "${candidatos[@]}"; do rpm -q "$p" >/dev/null 2>&1 && printf '%s ' "$p"; done)"
echo "Kaze OS: /usr ocupaba ${antes} MB y ahora ${despues} MB"
