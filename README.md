# Kaze OS 風

Sistema operativo basado en Fedora Atomic con **su propio escritorio, Kaze** (repo `kaze-desktop`), y KDE Plasma de reserva: logo y fondo propios, pantalla de arranque y apps listas desde el primer día.

**Qué trae**
- **El escritorio Kaze**, compilado dentro de la imagen con lo último de `fersegv/kaze-desktop`, y elegido por defecto en la pantalla de inicio de sesión de un equipo nuevo (Plasma sigue ahí: se elige abajo a la izquierda)
- Lo que necesita Kaze: llavero de contraseñas que se abre al iniciar sesión, portales para las apps de Flatpak, USB, batería y permisos de administrador
- Escritorio KDE Plasma en modo oscuro estándar (Breeze Dark), iconos Papirus y fuente Inter
- Tema extra "Kaze Night" en grises, por si algún día lo quieres (Ajustes → Colores)
- Dock flotante centrado con el logo de Kaze en el menú de inicio
- Pantalla de arranque y de carga con el logo
- Google Chrome (navegador por defecto), Spotify, Discord, Steam, VLC, LibreOffice, Gwenview, Okular, Calculadora y Mission Center
- Discover como tienda de apps (todo Flathub)
- `fastfetch` con el logo de Kaze al abrir la terminal
- Actualizaciones automáticas y atómicas: si una actualización falla, en el arranque eliges la versión anterior

---

## Puesta en marcha (una sola vez)

### 1. Crea el repositorio
1. En GitHub, crea un repositorio **público** llamado `kaze-os`. Tiene que ser público para que las compilaciones sean gratis y el sistema pueda descargar las actualizaciones.
2. Sube estos archivos:
   ```bash
   cd kaze-os
   git init -b main
   git add .
   git commit -m "Kaze OS 風"
   git remote add origin https://github.com/TU_USUARIO/kaze-os.git
   git push -u origin main
   ```

### 2. Crea la clave de firma
Sirve para que tu sistema solo acepte actualizaciones firmadas por ti.

1. Descarga `cosign` desde <https://github.com/sigstore/cosign/releases> (en Windows, `cosign-windows-amd64.exe`).
2. Dentro de la carpeta del repo, ejecuta lo siguiente y pulsa **Enter dos veces** para dejarla sin contraseña:
   ```bash
   cosign generate-key-pair
   ```
3. Se crean dos archivos:
   - `cosign.pub`: súbelo al repo (`git add cosign.pub && git commit -m "clave" && git push`).
   - `cosign.key`: **NO lo subas nunca**. Copia todo su contenido y en GitHub ve a **Settings → Secrets and variables → Actions → New repository secret**, con nombre `SIGNING_SECRET` y el contenido como valor.

### 3. Compila el sistema
1. Ve a la pestaña **Actions** del repo y actívala si te lo pide.
2. Abre **Compilar Kaze OS → Run workflow**. Tarda entre 25 y 45 minutos (compila también el escritorio Kaze).
3. Cuando termine en verde, ve a tu perfil → **Packages → kaze-os → Package settings → Change visibility → Public**.

### 4. Genera la ISO
1. En **Actions → Crear ISO y disco de VM → Run workflow** (deja `amd64`).
2. Al terminar, abajo del todo, en **Artifacts**, tienes:
   - `kaze-os-anaconda-iso`: el instalador para USB o VirtualBox.
   - `kaze-os-qcow2`: un disco ya instalado para QEMU o virt-manager (usuario `kaze`, contraseña `kaze`).

---

## Probarlo

**VirtualBox**: nueva máquina con la ISO, tipo Linux / Fedora 64-bit, **activa EFI** (Sistema → Habilitar EFI), al menos 4 GB de RAM, 2 CPU y 40 GB de disco.

**PC viejo**: graba la ISO en un USB con [Fedora Media Writer](https://fedoraproject.org/workstation/download) y arranca desde él.

En el primer arranque, si el equipo aún no tiene ninguna cuenta, sale la **Bienvenida de Kaze**: idioma, región y hora, teclado, red, tu cuenta, privacidad, tema y apps (como al estrenar un PC con Windows). Al terminar, entras con tu cuenta. Para volver a verla en un equipo ya configurado: `sudo /usr/libexec/kaze-bienvenida-preparar --forzar && sudo systemctl restart display-manager` (crea otra cuenta).

Las apps (Chrome, Spotify…) se instalan solas en segundo plano y avisan con una notificación cuando terminan. Necesitan internet y unos minutos.

> Si el PC tiene gráfica **NVIDIA**, esta base no lleva sus drivers. Habría que cambiar la imagen base.

---


## La ISO: el instalador de Kaze OS

En **Actions → "Crear ISO en vivo" → Run workflow** se crea `kaze-os-vivo.iso` (se descarga en *Artifacts*; unos 8 GB, se graba con Rufus en modo DD). Al arrancar un PC o una máquina virtual desde ella no se entra en el escritorio: sale directamente el **instalador de Kaze**, a pantalla completa, como al instalar Windows. Kaze OS va dentro de la ISO, así que **se instala sin Internet** (el wifi es opcional: sirve para que el equipo ya tenga la red guardada). Comprueba el equipo, te deja elegir el disco viendo qué hay en cada uno (mínimo 25 GB, mejor 64) e instala Kaze OS ya comprimido. Al reiniciar te recibe la Bienvenida para crear tu cuenta y elegir tus apps y, al terminarla, entras directamente en Kaze. Si en el equipo hay un Windows, al encender sale un menú para elegir entre Kaze OS y Windows.

- Solo arranca en **UEFI** (los PC de los últimos 10 años). En VirtualBox: Configuración → Sistema → **Habilitar EFI**, y al menos 4 GB de memoria.
- Cómo se hace: `vivo/Containerfile` parte de la imagen de Kaze OS y `vivo/src/construir.sh` le añade el arranque en vivo (dracut-live), la cuenta `vivo` sin contraseña que entra sola, y el menú de arranque (`vivo/src/iso.yaml`). [Titanoboa](https://github.com/ublue-os/titanoboa) lo convierte en ISO.
- Usa la última imagen publicada: espera a que "Compilar Kaze OS" esté en verde.

## Gráficas NVIDIA

Además de `kaze-os` se publican dos versiones iguales pero con un driver de NVIDIA dentro:

- `kaze-os-nvidia` (`recipes/recipe-nvidia.yml`): el driver actual, para las GTX 16xx, RTX 20xx y posteriores.
- `kaze-os-nvidia-580` (`recipes/recipe-nvidia-580.yml`): el driver 580, el último que vale para las GTX 745/750, GTX 9xx, GTX 10xx y GT 1030.

Nadie tiene que elegir. Kaze OS mira qué tarjeta hay, descarga la versión que le toca en segundo plano la primera vez que tiene Internet (o cuando se le pide en Configuración → Gráfica), avisa cuando está y se activa al reiniciar. Si se cambia la tarjeta o el disco pasa a otro equipo, vuelve a mirarlo. Las gráficas de Intel y AMD llevan su driver en el sistema y no necesitan nada.

Mientras llega el driver, y con las NVIDIA más antiguas (para las que NVIDIA ya no publica ninguno), la gráfica va con el driver libre (nouveau) y Kaze pinta la pantalla con el procesador para ir suelto. Con el arranque seguro (Secure Boot) activado hay que aceptar una vez la llave de los drivers en la pantalla azul que sale al reiniciar (contraseña `kazeos`): la llave se deja pedida al terminar la descarga y Configuración → Gráfica enseña los cuatro pasos.

- Para volver a la versión anterior: `sudo bootc rollback` (o elegir la entrada anterior en el menú de arranque).
- Si cambias algo en `recipe.yml`, cámbialo también en `recipe-nvidia.yml` y `recipe-nvidia-580.yml`: son iguales salvo el bloque "NVIDIA".

## Cómo se modifica

Todo sale de este repositorio. Cambias algo, haces `git push` y GitHub recompila. Los PCs con Kaze OS se actualizan solos.

| Quiero cambiar… | Archivo |
|---|---|
| El escritorio Kaze | se compila solo desde `fersegv/kaze-desktop` (etapa `kaze-desktop` de `recipes/recipe.yml`, script `files/scripts/compilar-kaze.sh`) |
| Cómo arranca la sesión Kaze | `files/system/usr/bin/kaze-sesion` |
| La Bienvenida del primer arranque | en `fersegv/kaze-desktop` (`kaze-shell/src/bienvenida/` y `sistema/usr/libexec/kaze-bienvenida-*`); aquí solo se activan sus servicios (`recipes/recipe.yml` → módulo `systemd`) |
| Programas del sistema | `recipes/recipe.yml` → módulo `dnf` |
| Apps preinstaladas | `recipes/recipe.yml` → `default-flatpaks` (IDs de flathub.org) |
| Colores por defecto | `files/system/etc/xdg/kdeglobals` (ColorScheme=) |
| Dock y apps ancladas | `files/system/usr/share/plasma/look-and-feel/org.kazeos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js` |
| Pantalla de carga | `.../org.kazeos.desktop/contents/splash/Splash.qml` |
| Pantalla de arranque | `files/system/usr/share/plymouth/themes/kaze/` |
| Logo y fondo (originales) | `art/` (`logoA/B/C.svg` son las 3 opciones; el fondo se regenera con `python3 art/wall.py`) |
| Efectos de ventanas | `files/system/etc/xdg/kwinrc` |

Para forzar una actualización en un PC ya instalado: `sudo bootc upgrade` y reiniciar.

El dock y los colores se aplican a los usuarios **nuevos**. Si ya habías entrado antes de un cambio, ve a Ajustes del sistema → Tema global → Kaze OS.
