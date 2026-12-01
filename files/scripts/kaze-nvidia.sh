#!/usr/bin/env bash
# Kaze OS (versión NVIDIA) — lo que va alrededor de los drivers.
set -euo pipefail

# Así sabe el sistema que esta es la versión con drivers (lo mira kaze-grafica)
mkdir -p /usr/share/kaze
touch /usr/share/kaze/nvidia

# Los drivers tienen que estar de verdad: sin ellos esta versión no tendría
# sentido (y no habría driver de pantalla), así que mejor que no se publique
if ! find /usr/lib/modules -name 'nvidia*.ko*' | grep -q .; then
  echo "No están los drivers de NVIDIA" >&2
  exit 1
fi

# Al arrancar: el driver libre (nouveau) fuera y el de NVIDIA llevando la
# pantalla. Kaze, como todos los escritorios Wayland, lo necesita así.
mkdir -p /usr/lib/bootc/kargs.d
cat >/usr/lib/bootc/kargs.d/10-kaze-nvidia.toml <<'FIN'
kargs = ["rd.driver.blacklist=nouveau", "modprobe.blacklist=nouveau", "nvidia-drm.modeset=1", "nvidia-drm.fbdev=1", "nvidia.NVreg_PreserveVideoMemoryAllocations=1"]
FIN

# Suspender y despertar: la gráfica guarda lo que tiene en memoria antes de
# dormir y lo recupera al volver (si no, al despertar la pantalla se queda en
# negro). Lo hacen estos servicios del propio driver.
for servicio in nvidia-suspend nvidia-resume nvidia-hibernate nvidia-suspend-then-hibernate; do
  if [ -e "/usr/lib/systemd/system/$servicio.service" ]; then
    systemctl enable "$servicio.service" || echo "Aviso: no se ha podido activar $servicio"
  else
    echo "Aviso: no está $servicio.service"
  fi
done

# La llave con la que van firmados los drivers (hace falta con el arranque seguro)
test -f /etc/pki/akmods/certs/akmods-ublue.der || echo "Aviso: no está la llave de los drivers"
