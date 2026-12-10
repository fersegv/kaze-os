#!/usr/bin/env bash
# Kaze OS (versiones con drivers de NVIDIA) — lo que va alrededor de los drivers.
# Vale para las dos: la del driver actual y la del driver 580.
set -euo pipefail

# Saca un servicio del arranque y lo deja para un par de minutos después
# (kaze-tras-arranque.timer): tareas de mantenimiento que no hacen falta para
# llegar al escritorio y que, en pleno arranque, compiten por el disco con todo
# lo demás. Los que ya llevan su condición "solo tras actualizar" no se tocan.
aplazar() {
  local unidad=$1 archivo="" carpeta enlace quitado=0
  for carpeta in /usr/lib/systemd/system /etc/systemd/system; do
    [ -f "$carpeta/$unidad" ] && archivo="$carpeta/$unidad"
  done
  if [ -z "$archivo" ]; then
    echo "Kaze OS: $unidad no está en esta imagen"
    return 0
  fi
  echo "Kaze OS: $archivo:"
  cat "$archivo"
  if grep -q '^ConditionNeedsUpdate' "$archivo"; then
    echo "Kaze OS: $unidad solo corre tras actualizar: se queda como está"
    return 0
  fi
  for enlace in /usr/lib/systemd/system/*.wants/"$unidad" /etc/systemd/system/*.wants/"$unidad"; do
    [ -L "$enlace" ] || continue
    rm -f "$enlace"
    quitado=1
  done
  if [ "$quitado" -eq 0 ]; then
    echo "Kaze OS: $unidad no arranca por su cuenta: se queda como está"
    return 0
  fi
  mkdir -p /usr/share/kaze
  grep -qxF "$unidad" /usr/share/kaze/tras-arranque 2>/dev/null || echo "$unidad" >>/usr/share/kaze/tras-arranque
  echo "Kaze OS: $unidad pasa a un par de minutos después del arranque"
}

# Los drivers tienen que estar de verdad: sin ellos esta versión no tendría
# sentido (y no habría driver de pantalla), así que mejor que no se publique
modulo=$(find /usr/lib/modules -name 'nvidia.ko*' | head -n1)
if [ -z "$modulo" ]; then
  echo "No están los drivers de NVIDIA" >&2
  exit 1
fi

# Qué driver es: el actual o el 580 (el de las tarjetas de la generación
# anterior). Así sabe el sistema qué versión es esta (lo mira kaze-grafica).
version=$(modinfo -F version "$modulo" 2>/dev/null || true)
if [ -z "$version" ]; then
  version=$(rpm -qa --qf '%{NAME} %{VERSION}\n' | sed -n 's/^kmod-nvidia[^ ]* //p' | head -n1)
fi
rama=${version%%.*}
case "$rama" in
  '' | *[!0-9]*)
    echo "Aviso: no se sabe qué versión del driver de NVIDIA es: se da por la actual"
    driver=moderna
    ;;
  *)
    if [ "$rama" -le 580 ]; then driver=580; else driver=moderna; fi
    ;;
esac
echo "Kaze OS: driver de NVIDIA ${version:-desconocido} ($driver)"
mkdir -p /usr/share/kaze
echo "$driver" >/usr/share/kaze/nvidia

# Al arrancar: el driver libre (nouveau) fuera y el de NVIDIA llevando la
# pantalla. Kaze, como todos los escritorios Wayland, lo necesita así. Al
# suspender, el driver actual (el abierto) guarda y recupera solo la memoria de
# la gráfica si recibe los avisos del kernel; el 580 (cerrado) lo hace con sus
# servicios nvidia-suspend/resume y no conoce ese ajuste.
mkdir -p /usr/lib/bootc/kargs.d
if [ "$driver" = 580 ]; then
  cat >/usr/lib/bootc/kargs.d/10-kaze-nvidia.toml <<'FIN'
kargs = ["rd.driver.blacklist=nouveau", "modprobe.blacklist=nouveau", "nvidia-drm.modeset=1", "nvidia-drm.fbdev=1"]
FIN
else
  cat >/usr/lib/bootc/kargs.d/10-kaze-nvidia.toml <<'FIN'
kargs = ["rd.driver.blacklist=nouveau", "modprobe.blacklist=nouveau", "nvidia-drm.modeset=1", "nvidia-drm.fbdev=1", "nvidia.NVreg_UseKernelSuspendNotifiers=1"]
FIN
fi

# Al arrancar se cargaban a la fuerza, uno detrás de otro y antes de buscar el
# disco, los drivers de Intel, AMD y NVIDIA, tenga el equipo la gráfica que
# tenga. A la fuerza queda solo el de NVIDIA (el que lleva la pantalla); los
# demás siguen en el arranque y se cargan solos si el equipo tiene esa gráfica.
conf=/usr/lib/dracut/dracut.conf.d/99-nvidia.conf
if [ -f "$conf" ] && grep -q '^force_drivers+=' "$conf"; then
  forzados=()
  si_hay=()
  for modulo in $(sed -n -E 's/^force_drivers\+="(.*)"/\1/p' "$conf"); do
    case "$modulo" in
      nvidia | nvidia_modeset | nvidia_drm) forzados+=("$modulo") ;;
      nvidia_peermem) ;;
      *) si_hay+=("$modulo") ;;
    esac
  done
  if [ "${#forzados[@]}" -gt 0 ]; then
    sed -i -E '/^force_drivers\+=/d' "$conf"
    printf 'force_drivers+=" %s "\n' "${forzados[*]}" >>"$conf"
    [ "${#si_hay[@]}" -gt 0 ] && printf 'add_drivers+=" %s "\n' "${si_hay[*]}" >>"$conf"
  fi
  echo "Kaze OS: drivers de gráfica en el arranque:"
  cat "$conf"
else
  echo "Aviso: no está $conf (o ha cambiado): los drivers del arranque se quedan como vienen"
fi

# La lista de gráficas para contenedores se rehacía en pleno arranque
aplazar nvidia-cdi-refresh.service

# La llave con la que van firmados los drivers (hace falta con el arranque seguro)
test -f /etc/pki/akmods/certs/akmods-ublue.der || echo "Aviso: no está la llave de los drivers"
