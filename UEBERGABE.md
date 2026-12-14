# Übergabe: NACHTSCHICHT 4.0 – THE BLACKOUT

Diese Datei fasst den Stand des Projekts zusammen, damit ein anderer Assistent
(oder Mensch) nahtlos weitermachen kann. Sprache des Auftraggebers: **Deutsch**.

- Repository: https://github.com/sokolimerlind-sys/zombie-game
- Arbeits-Branch: **`claude/threejs-port`** (alles Aktuelle liegt hier, nicht auf `main`)
- ZIP des Branches: https://github.com/sokolimerlind-sys/zombie-game/archive/refs/heads/claude/threejs-port.zip

---

## 1. Was das Spiel ist

Ein Wellen-Überlebensspiel im Stil „Zombies-Modus“ (eigene Welt, keine fremden
Figuren/Marken): Spieler verteidigen eine verlassene Klinik („Klinik 13“) gegen
Wellen von Infizierten, kaufen Waffen, öffnen Räume, reparieren Barrikaden.
Plattform: **Roblox** (Luau). Eine ältere Web-Version (Three.js) liegt in `web/`.

## 2. Ordnerstruktur

| Pfad | Inhalt |
|---|---|
| `roblox/Plan.luau` | Einstellungen: Waffen, Wellen, Grafikstufen, Spuk, Sound-IDs |
| `roblox/Regie.luau` | Grafikstufen LOW–ULTRA, Gewitter/Blitze, Spuk-Ereignisse, Vorhänge, Musik-Schleifen, `R.play` mit Ersatz-Sounds |
| `roblox/Infizierte.luau` | Zombie-Körper (Parts/Ellipsoide), prozedurale Animation über `P.pose`, Ragdolls, Waffenmodelle |
| `roblox/Dienst.luau` | Server: Wellen, Treffer, Kriecher, Horror-Regisseur |
| `roblox/Visite.luau` | Client: Menü, HUD, Einstellungen, Kamera, Effekte |
| `roblox/Kasse.luau`, `Wege.luau` | Speicherstand (DataStore), Wegfindung |
| `roblox/Huelle.luau` | Realistische Hülle: Skinned-Mesh-Zombie folgt der Teile-Figur über `Bone.Transform`, Ragdoll, Pool, Rückfall (Test: `lune run skin`) |
| `roblox/map.luau` | **Lune-Build-Skript**: baut die komplette Karte und schreibt `Nachtschicht-4-Blackout.rbxl/.rbxlx` |
| `roblox/paths.luau joint.luau pulse.luau gui.luau boss.luau spuk.luau` | Lune-Tests (alle grün beim letzten Build) |
| `roblox/BLACKOUT.txt` | Änderungsprotokoll + Einschränkungen der Version 4.0 |
| `roblox/Nachtschicht-4-Blackout.rbxl` | Spielbare Datei, in Roblox Studio öffnen |
| `blender/` | Neue realistische Grafik-Pipeline (siehe 4.) |
| `assets/texturen/` | PBR-Texturen (ambientCG, CC0), Liste in `LIZENZEN.txt` |
| `Vorschau/` | Vorschaubilder (Blackout-Galerie, Zombie-Modell, Flur) |

In Studio: `Plan`, `Regie`, `Infizierte` → ReplicatedStorage;
`Dienst`, `Kasse`, `Wege` → ServerScriptService; `Visite` → StarterPlayerScripts.

### Bauen / Testen
- Lune 0.11.x installieren (https://github.com/lune-org/lune/releases)
- `cd roblox && lune run map` → erzeugt die `.rbxl`
- Tests: `lune run paths`, `joint`, `pulse`, `gui`, `boss`, `spuk`, `skin`, `klang`

## 3. Aktueller Auftrag (vom Nutzer)

„AAA-Upgrade“ auf realistische Optik und Sound, **alle Spielmechaniken bleiben**:
1. Fotorealistische Menschen und Zombies (anatomisch korrekt, 5 Finger,
   Kleidung, Haar-Karten), getrennte Typen: Ärzte, Pflege, Patienten,
   Sicherheitsdienst, Besucher. Skinned Meshes mit Knochen und Gewichten.
2. Animationen wie Motion-Capture: IK, Fußplatzierung, Klettern,
   Bretter aus Barrikaden reißen, Übergang in Ragdoll.
3. PBR-Materialien (SurfaceAppearance, MeshParts, Normal/Roughness/Metalness).
4. Krankenhausbereiche: Notaufnahme, OP, Intensiv, Patientenzimmer, Leichenhalle,
   Untersuchung, Wartungsgänge, Keller, Treppenhäuser, Pausenräume.
   Kino-Licht: flackernde Neonröhren, Mond, rotes Notlicht, Staub, Nebel, Regen, Stromausfall, Taschenlampe.
5. Sound: lizenzierte Stimmaufnahmen (Atmen, Flüstern, Stöhnen, Schreie), jeder
   Gegnertyp eigene Sounds, 3D-Raumklang mit Verdeckung und Hall pro Raum,
   Ambience/Foley (Schritte je Untergrund), dynamische Musik,
   Lautstärkeregler Master/Musik/Ambient/Gegner/Stimmen/SFX/UI.
6. Leistung: LOD, Culling, Pooling, Stufen LOW–ULTRA, Ziel 60 FPS.
7. **Erst eine Beispielszene** (Flur + 1 Zombie + Licht + Sound), dann aufs ganze Spiel übertragen.

### Harte Regeln des Nutzers
- **Nur Assets mit passenden Nutzungsrechten**, Herkunft und Lizenz jeder externen Datei dokumentieren.
- **Keine Roblox-Asset-IDs erfinden.** Keine aus kommerziellen Spielen extrahierten Dateien.
- Roblox-Inhaltsrichtlinien einhalten (Gore im erlaubten Rahmen).
- Klar trennen: umgesetzt / getestet / nur vorgeschlagen.
- Der Nutzer ist oft am Handy: **nach jedem fertigen Stand Vorschaubilder schicken.**
- API-Schlüssel nie im Chat einfügen lassen.

## 4. Blender-Pipeline (neu, Stand jetzt)

Läuft mit Blender 5.x oder dem Python-Modul `bpy` 5.3 (CPU, Cycles).

- `blender/makehuman/`: MakeHuman-1.x-Basismesh, Skelett (163 Knochen), Gewichte, Körper-Targets, alles **CC0** (siehe `LICENSE.md` dort und `blender/QUELLEN.txt`).
- `blender/zombie.py` baut den Zombie:
  - Körper aus dem Basismesh (alter, abgemagerter Mann), eingefallene Wangen und Augenhöhlen;
  - Armature aus `default.mhskel` mit Gewichten aus `default_weights.mhw`;
  - zerrissener Kittel und Hose, die mitverformt werden;
  - prozedurale Materialien (Haut mit Adern/Poren/Blut, Stoff mit Dreck/Blut);
  - Pose mit vorgestreckten Armen;
  - Ausgabe `blender/szenen/zombie.blend` (13 886 Vertices, 163 Knochen).
  - Aufruf: `python blender/zombie.py` (mit bpy) oder `blender -b -P blender/zombie.py`.
- `blender/render.py` rendert `voll.png` und `gesicht.png` vom Zombie (Studio-Licht).
- `blender/flur.py` baut die Beispielszene „Krankenhausflur“:
  - 18 m Flur mit ambientCG-Texturen (Fliesen, Putz, Beton, Rost, Stoff);
  - nasse Pfützen über eine Roughness-Maske;
  - 4 Neonleuchten (an, schwach, kaputt), rotes Notlicht, Mondfenster;
  - Rohre, Handläufe, Türen, Liege, Papiere, Deckenloch, Volumen-Nebel;
  - der Zombie wird aus `zombie.blend` angehängt.
  - Renders: `Vorschau/Flur/flur-weit.png`, `flur-zombie-nah.png`.
  - Steuerung über Umgebungsvariablen `SAMPLES`, `EXPO`, `SHOTS=weit,nah`.

- `blender/export_roblox.py` baut daraus das Roblox-Paket `assets/modelle/zombie-patient/`:
  - FBX mit 71 Knochen; alle Teile unter 20 000 Dreiecken;
  - Texturen gebacken (Farbe, Normal, Rauheit, 1024 px);
  - Anleitung in `LIESMICH.txt`.

### Bekannte Schwächen / nächste Grafik-Schritte
- Zombie: Kittel könnte lockerer fallen; Zähne nur bei offenem Mund sichtbar.
- Upload nach Roblox erledigt (siehe 6.); im echten Spiel noch zu prüfen.
- In der Flur-Szene: Liege zu klotzig, hängende Deckenplatte wirkt unnatürlich, Tür nur angedeutet.
- Weitere Figuren (Arzt, Pflegekraft, Wachmann, Besucher): gleiche Pipeline, andere Targets und Kleidung.
- **Realistische Erwartung:** Roblox rendert in Echtzeit. Das Ergebnis im Spiel wird
  deutlich schlichter als die Cycles-Renderings:
  - Nebel nur global oder über Partikel;
  - weniger indirektes Licht und Spiegelungen;
  - kein Subsurface-Scattering.

## 5. Sound (Stand: umgesetzt, im Spiel noch mit Ersatzklängen bis zum Upload)

**Klangbibliothek** `assets/audio/` (41 Dateien, OGG), erzeugt mit `klang/synth.py`:
- komplett synthetisch, also eigene Arbeit ohne Fremdaufnahmen; Liste in `assets/audio/KLANGLISTE.txt`;
- Ambiente: Brummen, Lüftung, Regen, Donner, Tropfen;
- Foley: Schritte auf Fliese, Metall, Wasser und schleifend; Brett aus der Barrikade;
- Spuk: Tür, Monitor, Flackern;
- Gegnerstimmen per Formantsynthese: Stöhnen, Knurren, Hetzer-Schrei, Kriecher-Gurgeln, Pförtner-Brüllen;
- Musik: Ruhe, Spannung, Kampf, Boss, Stinger.

Hörproben: `assets/audio/hoerprobe_flur.mp3` (Szene, 60 s, mit Raumklang) und `klangauswahl.mp3`.

**Im Spiel** (`roblox/Regie.luau`, Test `lune run klang`):
- SoundGroups Master/Musik/Ambiente/Gegner/Stimmen/Effekte/Oberflaeche mit Reglern im Einstellungsmenü;
- 3D-Quellen mit Verdeckung: Raycast zur Kamera, dann Equalizer, Höhen −26 dB;
- Hall je Raum über `AmbientReverb`;
- jede Figur hat eine eigene Stimme, die ihr folgt (höchstens 6 gleichzeitig);
- Musik-Schichten nach Gefahr (Spannung → Kampf);
- Schritte je Untergrund, mit Pfützen-Erkennung.

`P.sounds` in `Plan.luau` nimmt IDs oder Listen von IDs. `P.soundFiles` ordnet jedem Schlüssel die Dateien zu. Solange keine ID eingetragen ist, laufen die eingebauten Ersatzklänge.

**Noch offen:**
- Upload erledigt (siehe 6.); 35 Klänge warten noch auf die Prüfung durch Roblox.
- Echte, lizenzierte Stimmaufnahmen als Ersatz für die synthetischen Stimmen, falls gewünscht:
  - Quellen: Freesound (nur CC0 oder CC-BY), Sonniss GDC Bundle, Roblox Creator Store;
  - die Lizenz jeder Datei dokumentieren.

## 5b. Karte, HUD und Feuer (Stand: umgesetzt und in Lune getestet, nicht in echtem Roblox gesehen)

Der Nutzer will alles **nur im Krankenhaus**, also keine Stadt und keinen Außenbereich.
Als Stil-Referenz hat er ein Video geschickt: nasse Straße bei Nacht, Feuer, Rauch, Ich-Perspektive mit Rotpunkt-Waffe
und schlichtem Shooter-HUD. Übernommen werden nur Look und HUD.

**Karte:** 10 Räume im 60er-Raster.
- `P.rooms` trägt die Seiten `win` (Fenster) und `out` (zwei Isolationsschächte = Zombie-Eingänge).
- Türseiten kommen aus `P.doors`, alle übrigen Seiten werden Wände.
- Neue Räume: 05 Patientenzimmer, 06 Pausenraum, 07 Leichenhalle, 08 Keller, 09 Wartungsgang, 10 Treppenhaus
  (Bauer `patientRoom`, `breakRoom`, `morgue`, `basement`, `service`, `stairwell` in `map.luau`).
- `Wege.luau` berechnet die Rastergrenzen aus den Wänden. `P.room` nimmt den nächsten Raummittelpunkt.

**HUD** (`Visite.luau`, Tabelle `look`):
- keine Kästen; Welle und Zahl der Infizierten oben links; Kompass oben mittig;
- Leben als `+ 100` mit 5 Segmenten unten links; Munition groß unten rechts;
- Countdown „NÄCHSTE WELLE IN n“ und „WELLE n GESCHAFFT“ in der Mitte.
- `roblox/hudbild.luau` exportiert den GUI-Baum als JSON; `blender/hud_vorschau.py` zeichnet daraus Vorschaubilder.

**Feuer:**
- `fire()` in `map.luau` erzeugt einen Brandherd: Partikel mit den eingebauten Texturen `rbxasset://textures/particles/fire_main.dds`
  und `smoke_main.dds`, ein flackerndes `PointLight` und spiegelnde Löschwasser-Lachen.
- Regie: `w.fires` (Menge je Grafikstufe über `P.quality.fire`) und `w.flames` (Flackern in `R.step`).
- Noch ohne Knister-Sound.

**Tests:** `paths` prüft 46 Türkombinationen mit 10 Räumen. `spuk` prüft Brandherde und Feuermenge je Stufe.
`pulse` und `boss` suchen die Bretter-Prompts jetzt über die Namen 1A/1B.

**Offen aus der Referenz:** detailliertes Waffenmodell mit Rotpunkt-Visier und Händen (Blender → FBX), Knister-Sound.

## 6. Upload nach Roblox (erledigt am 14.12.2026)

Weg: **Roblox Open Cloud API**, Skript `roblox/hochladen.py`.
- Schlüssel liegt als Umgebungsvariable `ROBLOX_API_KEY` in der Cloud-Umgebung „zombie-game“, Berechtigung Assets Read + Write.
  Er wird nur im Header `x-api-key` gesendet und nie ausgegeben.
- Creator ist der Nutzer selbst. Das Skript liest die Nutzer-ID aus dem Schlüssel; `--nutzer` überschreibt sie.
- Hochgeladen wurden alle 52 Dateien ohne Fehler:
  - 10 Texturen als Typ **Image**, damit die ID direkt die Bild-ID ist;
  - das Modell `zombie_patient.fbx` als **Model**;
  - 41 Klänge als **Audio**.
- Ein erster Versuch als Decal steht unter `ungenutzt` im Protokoll. Decals liefern keine Bild-ID; diese Assets sind im Spiel nicht benutzt.
- Protokoll: `assets/roblox-ids.json` (ID, Typ, SHA-256 je Datei). Ein neuer Lauf lädt nur Neues oder Geändertes hoch.
- Die IDs stehen in `Plan.luau`: `P.sounds` (Zahl oder Liste) und `P.zombieModel` (Modell + Bild-IDs je Teil).
  `python roblox/hochladen.py --eintragen` schreibt sie aus dem Protokoll neu.
- Prüfstatus direkt nach dem Upload:
  - Bilder, Modell und 6 Klänge: Approved;
  - 35 Klänge: noch „Reviewing“, bis zur Freigabe bleiben sie stumm.

**Einbindung im Spiel** (umgesetzt, in Lune getestet, in echtem Roblox noch nicht gesehen):
- `map.luau` legt `ReplicatedStorage.Oberflaechen` mit vier SurfaceAppearances an: Koerper, Hemd, Hose, Haare.
  Deren Bild-Eigenschaften lassen sich im Spiel nicht per Skript setzen, deshalb passiert das schon beim Bauen.
- `Dienst.luau` ruft beim Start `Huelle.loadServer(P)` auf:
  - lädt das Modell per `InsertService:LoadAsset`;
  - kopiert die Oberflächen in die MeshParts (Zuordnung über den Namen);
  - legt das Ergebnis als `ReplicatedStorage.ZombiePatient` ab.
  - Schlägt das fehl, bleiben die Teile-Figuren und es kommt nur eine Warnung.
- **Wichtig für den Test:** `LoadAsset` und private Audio funktionieren nur in einem Spiel, das dem Nutzer selbst gehört.
  Also die `.rbxl` zuerst in Studio veröffentlichen (Datei → Auf Roblox veröffentlichen), dann testen.
- Noch offen:
  - ob der FBX-Import über die API das Skelett behält; sonst greift der Rückfall;
  - ob die Teilenamen im Modell zu Koerper/Hemd/Hose/Haare passen. Sonst `H.partLook` anpassen.

**Nebenbei behoben:** `Visite.luau` kompilierte seit dem HUD-Commit nicht mehr, weil auf oberster Ebene mehr als 200 lokale Namen standen.
Docks und Beschriftungen liegen jetzt in den Tabellen `fit` und `look`, einige Hilfsnamen in `do … end`-Blöcken.
Reserve: etwa 9 weitere lokale Namen auf oberster Ebene. Neue Werte deshalb in Tabellen ablegen.

## 7. Verlauf (Commits auf `claude/threejs-port`, neueste zuerst)

- Roblox-Upload (52 Dateien) und Einbindung von Modell, Oberflächen und Klängen; Kompilierfehler in Visite behoben

- Feuer und Rauch (Brandherde, flackerndes Licht, Löschwasser)
- HUD im Shooter-Stil nach Referenzvideo
- Karte: 10 Räume (6 neue Bereiche), Vorschau-Renderbilder

- Beispielszene Krankenhausflur (Blender, PBR-Texturen, Zombie, Licht, Nebel)
- Blender-Pipeline: realistischer Zombie aus MakeHuman (CC0), 163 Knochen
- 4.0 „The Blackout“:
  - Licht: Future-Licht, Lichtkegel, Gewitter;
  - Spiel: Spuk-Regie, Kriecher-Gegner, Schrittphase nach Strecke, Trefferzucken;
  - Menü und Gefühl: Einstellungsmenü, Herzschlag;
  - Paket: Doku, ZIP.
- Version 4:
  - Spielablauf: Hauptmenü, Nachladen, Messer, Power-ups;
  - Optik: Gore, Blutspuren, Schatten an allen Lampen, Dunst, Staub;
  - Fortschritt: Bestenlisten, Skins nur für Robux.
- Roblox-Port der Web-Version; Web-Version mit Three.js
