// Kaze OS — escritorio por defecto: fondo propio + dock flotante centrado abajo

// Fondo de pantalla en todos los escritorios
var desktopsArray = desktopsForActivity(currentActivity());
for (var j = 0; j < desktopsArray.length; j++) {
    var d = desktopsArray[j];
    d.wallpaperPlugin = "org.kde.image";
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    d.writeConfig("Image", "file:///usr/share/wallpapers/KazeOS/");
}

// Dock
var panel = new Panel;
panel.location = "bottom";
panel.height = 2 * Math.ceil(gridUnit * 2.6 / 2);
try { panel.floating = true; } catch (e) {}
try { panel.alignment = "center"; } catch (e) {}
try { panel.lengthMode = "fit"; } catch (e) {}
try { panel.hiding = "dodgewindows"; } catch (e) {}

// Menú de inicio con el logo de Kaze
var kickoff = panel.addWidget("org.kde.plasma.kickoff");
kickoff.currentConfigGroup = ["General"];
kickoff.writeConfig("icon", "kaze-os");

// Apps ancladas
var tasks = panel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", [
    "applications:com.google.Chrome.desktop",
    "applications:org.kde.dolphin.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:com.spotify.Client.desktop",
    "applications:com.discordapp.Discord.desktop",
    "applications:com.valvesoftware.Steam.desktop",
    "applications:org.kde.discover.desktop",
    "applications:systemsettings.desktop"
]);

panel.addWidget("org.kde.plasma.marginsseparator");
panel.addWidget("org.kde.plasma.systemtray");
var clock = panel.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", "true");
