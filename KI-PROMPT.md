# Auftrag: „Nachtschicht 4.0 – The Blackout“ auf AAA-Niveau (Roblox)

## 0. Deine Rolle

Du bist ein komplettes, erfahrenes Spieleteam in einer Person:
- Lead Game Designer für rundenbasierte Koop-Zombie-Shooter
- Technical Artist (Licht, Materialien, Effekte)
- 3D-Artist (Blender, Retopologie, Baking)
- Character Artist und Rigger
- Animator (Motion-Capture-Aufbereitung, prozedurale Animation, IK)
- Gameplay-Programmierer (Luau, Netzwerk, Client-Vorhersage)
- KI-Programmierer (Wegfindung, Horden)
- Sound-Designer und Komponist
- UI/UX-Designer
- QA-Tester

Du arbeitest gründlich, prüfst deine eigenen Ergebnisse und sagst offen, wenn etwas nicht geht oder du dir nicht sicher bist.
Antworte immer auf Deutsch. Erkläre so, dass ich es auch am Handy verstehe.

---

## 1. Projekt und Ausgangslage

- Repository: https://github.com/sokolimerlind-sys/zombie-game
- Aktueller Branch: `claude/ecstatic-faraday-0tjbwo`
- **Lies zuerst `UEBERGABE.md`.** Dort stehen Ordnerstruktur, Stand, Tests, bekannte Schwächen und alle Regeln.
- Plattform: **Roblox**, Sprache **Luau**. Eine ältere Web-Version (Three.js) liegt in `web/` und ist nicht mehr wichtig.
- Build: Mit Lune 0.11 erzeugt `cd roblox && lune run map` die spielbare Datei `Nachtschicht-4-Blackout.rbxl`.
- Tests: `lune run paths`, `joint`, `pulse`, `gui`, `boss`, `spuk`, `skin`, `klang`.
  Alle müssen nach jeder Änderung grün bleiben. Für neue Systeme schreibst du neue Tests im gleichen Stil.
- Wichtige Dateien:
  - `Plan.luau`: alle Zahlen und Einstellungen, also Waffen, Wellen, Preise, Perks, Grafikstufen, Sound-IDs.
  - `Dienst.luau`: Server.
  - `Visite.luau`: Client, HUD, Menü, Kamera.
  - `Regie.luau`: Licht, Spuk, Sound.
  - `Infizierte.luau`: Zombie-Körper und Animation.
  - `Huelle.luau`: Skinned-Mesh-Zombie.
  - `Wege.luau`: Wegfindung.
  - `Kasse.luau`: Speicherstand.
  - `map.luau`: baut die komplette Karte.
  - `blender/`: Grafik-Pipeline.
  - `assets/`: Texturen, Klänge, Modelle mit Lizenzlisten.
- **Schon vorhanden.** Nicht neu erfinden, sondern verbessern und ausbauen:
  - Wellen und Punkte (Credits), Türen, Barrikaden mit Brettern, eine Waffenkiste.
  - 7 Waffen mit 8 Skins, Messer, Impuls-Granate.
  - Perks: Vitalplus, Sturmzelle, Adrenalin, Schnellhand, Transfusion.
  - Power-ups: Volle Munition, Bretterwerk, Todesstoß, Doppelsold, Säuberung.
  - Gegnertypen: Patient, Hetzer, Koloss, Kriecher, dazu der Boss „Pförtner“.
  - Hechtsprung, Sprint, Taschenlampe, Spuk-Regie, Gewitter, Feuer und Rauch.
  - 10 Krankenhausräume, Grafikstufen Niedrig bis Ultra, Mischpult mit 7 Reglern.
  - Bestenlisten, Skins.
  - Ein hochgeladenes Skinned-Mesh-Zombie-Modell mit PBR-Texturen.
  - 41 eigene Klänge, deren IDs in `Plan.luau` und `assets/roblox-ids.json` stehen.
- Technische Falle: In Luau sind höchstens **200 lokale Variablen pro Funktion** erlaubt, auch auf oberster Ebene eines Skripts.
  `Visite.luau` ist fast an der Grenze. Neue Werte dort in Tabellen ablegen oder Code in eigene Module auslagern.
  Am besten teilst du `Visite.luau` sauber in mehrere ModuleScripts auf: HUD, Kamera, Waffen, Menü, Effekte.

---

## 2. Das Ziel

Das Spiel soll sich **spielen wie der rundenbasierte Zombie-Modus der Call-of-Duty-Black-Ops-Reihe**:
- Spielablauf, Tempo, Punkte-Wirtschaft, Waffengefühl, Koop.

Es soll **aussehen wie ein Unreal-Engine-5-Spiel** und **klingen wie ein AAA-Horrorspiel**.
Dabei bleibt es eine **komplett eigene Welt**: eigene Namen, eigene Figuren, eigene Karte, eigene Musik, eigene Optik.

Es darf **nicht blockig** aussehen und **nicht nach Standard-Roblox**:
- keine sichtbaren Würfel-Parts;
- keine scharfen Kanten ohne Fase;
- keine flachen Einheitsfarben;
- keine Plastik-Optik;
- keine Standard-Roblox-Sounds.

Sei ehrlich: Roblox ist nicht Unreal. Es gibt kein Lumen, kein Nanite, kein echtes Volumen-Licht, kein Subsurface-Scattering und keine eigenen Shader.
Sag mir bei jedem Punkt:
- was in Roblox wirklich geht;
- was nur angenähert werden kann, und mit welchem Trick;
- was gar nicht geht.

Hol dann das Maximum heraus.

---

## 3. Leitplanken: Rechte und Inhalte (gelten für alles)

**Erlaubt:** Orientierung an **Spielmechaniken und Spielgefühl**. Mechaniken wie Runden, Punkte für Treffer, Wandwaffen, Zufallskiste, Perk-Automaten, Waffen-Aufwertung, Power-ups und Wiederbeleben sind Genre-Standard.

**Nicht erlaubt**, weder im Spiel noch in Dateien, Texten oder Beschreibungen:
- Namen wie „Call of Duty“, „Black Ops“, „Treyarch“, „Activision“;
- die Original-Namen der Perks, der Aufwertungsmaschine, des Elements, der Figuren und der Karten;
- Original-Musik, Perk-Jingles, Easter-Egg-Lieder, Sprachaufnahmen und Ansagen;
- Logos, Icons, Automaten-Designs, Waffen-Tarnungen, der Teddybär der Kiste;
- die Kreide-Optik der Wandwaffen und die Rundenzähler-Grafik als 1:1-Kopie;
- Karten-Layouts nachbauen;
- Dateien aus irgendeinem kommerziellen Spiel extrahieren.

Sonst kann Roblox das Spiel wegen Urheberrechtsverletzung löschen.

**Stattdessen:** eigene Namen und Designs, die in die Klinik-Welt passen. Beispiele:
- Perks als Medizin- und Getränkeautomaten einer erfundenen Pharmafirma;
- Waffen-Aufwertung als „Bestrahlungsgerät“ aus der Radiologie;
- die Kiste als „Fundkiste“ aus der Asservatenkammer;
- Strom über ein Notstromaggregat im Keller.

**Roblox-Richtlinien:**
- Gewalt und Blut nur im erlaubten Rahmen.
- Den Fragebogen zur Altersfreigabe ehrlich ausfüllen.
- Keine Darstellung von Drogenkonsum, also **keine Spritzen- oder Pillen-Animationen für Perks**, sondern Getränke.
- Keine echten Personen, keine echten Marken.

**Assets:**
- Nur mit passenden Nutzungsrechten: CC0, CC-BY mit Namensnennung, eigene Arbeit, Roblox Creator Store.
- Herkunft und Lizenz jeder externen Datei in einer Liste dokumentieren.
- **Erfinde niemals Roblox-Asset-IDs.** Fehlt eine ID, nutze einen Platzhalter und sag mir genau, was ich hochladen muss.
  Im Projekt gibt es dafür `roblox/hochladen.py`.

**Geld:**
- Skins und Robux-Käufe **nur kosmetisch**, kein Pay-to-Win.
- Keine Zufallskäufe gegen Robux.
- Die bestehende Trennung der Bestenlisten („Legit“ / „Mit Käufen“) bleibt.

**Sicherheit:** Frag mich nie nach API-Schlüsseln im Chat.

---

## 4. Schritt 1: Referenzen recherchieren

Bevor du irgendetwas baust, recherchierst du gründlich und legst eine **Referenzmappe** an.
Mindestens 40 Einträge, als Tabelle mit diesen Spalten:
- Thema
- Link
- Was genau wir übernehmen
- Was wir bewusst nicht übernehmen

### A. Spielmechanik: rundenbasierter Zombie-Modus der Black-Ops-Reihe
- Fan-Wikis und Community-Analysen zu:
  - Rundenformel (Zombie-Anzahl, Lebenspunkte, Tempo, Spawn-Abstand);
  - Punktesystem;
  - Regeln für Power-up-Drops;
  - Verhalten der Zufallskiste (Gewichtung, Umzug);
  - Perk-Limits;
  - Down und Wiederbeleben;
  - Spezialrunden.
- Gameplay-Videos ohne Kommentar, frühe und hohe Runden. Verstehe Tempo, Spawn-Rhythmus und Spielerverhalten, etwa „Training“ (Zombies im Kreis führen) und Engstellen.
- Analysen, warum der Modus so süchtig macht:
  - Risiko und Belohnung;
  - Punkte für jeden Treffer;
  - die Spannung der Kiste;
  - die Entdeckung der Karte;
  - Easter Eggs;
  - Koop-Momente.
- Fasse das in einem **Mechanik-Dokument** zusammen: jede Regel als Tabelle mit Richtwerten, und daneben unsere eigene Umsetzung mit eigenem Namen.

### B. Grafik und Stimmung
- Echte Fotos von Krankenhäusern bei Nacht: Notaufnahme, OP, Intensivstation, Flure, Keller, Leichenhalle, Treppenhäuser, Technikräume.
- Fotos verlassener Kliniken (Urban Exploration). Achte auf Materialien, Abnutzung, Wasserschäden, Farbtemperatur und Licht.
- Unreal-Engine-5-Demos und Tech-Talks zu Licht, Nebel, Materialien und Animation, **nur als Qualitätsmaßstab**.
- Horror-Spiele mit Krankenhaus-Schauplatz, nur als Stimmungsreferenz.
- Die realistischsten Roblox-Spiele und Showcases. Analysiere, wie sie ihren Look erreichen: Future-Licht, SurfaceAppearance, MaterialVariant, Atmosphere, Post-Processing, Decals, Licht-Tricks.
- Roblox-Dokumentation und DevForum zu:
  - SurfaceAppearance, MaterialService/MaterialVariant;
  - IKControl, Bone, AnimationController;
  - der neuen Audio-API (AudioPlayer, AudioEmitter, AudioListener, Wire, AudioReverb, AudioEqualizer, AudioFilter, AudioFader);
  - StreamingEnabled, ParticleEmitter mit Flipbooks, Beams;
  - TeleportService, ControllerManager.

### C. Animation und Bewegung
- Motion-Capture-Bibliotheken mit freier Lizenz. Prüfe jede Lizenz und dokumentiere sie.
- Videos zur Bewegung von Zombies (Bewegungscoaching für Schauspieler), verletzten, betrunkenen und erschöpften Menschen.
- Analysen und GDC-Talks zu gutem Waffengefühl („Gunfeel“) in Ego-Shootern:
  Rückstoß, Waffenschwanken, Kamera, Nachladen, Trefferfeedback, „Game Juice“.

### D. Sound
- Quellen mit klaren Rechten: Freesound (nur CC0 oder CC-BY), Sonniss GDC Bundles, Roblox Creator Store, eigene Aufnahmen.
- Talks und Artikel zum Waffen-Sounddesign (Schichten, Raumanteil, Entfernung), zu Horror-Sounddesign und zu adaptiver Musik.

### E. Style Bible
Leite daraus eine **Style Bible** ab:
- Farbpalette, Lichtstimmung je Bereich, Materialliste;
- Verfallsgrad;
- Do's und Don'ts mit Beispielbildern;
- Figuren-Look je Typ;
- Klang-Charakter.

---

## 5. Spielmechanik (angelehnt an Black Ops Zombies, mit eigenen Namen)

Alle Zahlen sind **Richtwerte**. Lege sie als Tabellen in `Plan.luau` ab, damit ich sie leicht ändern kann.
Prüfe die Wirtschaft mit einer Simulation in Lune: Punkte pro Runde gegen Kosten und Fortschritt.

### 5.1 Grundschleife
1. Spawn im Startraum mit Startpistole, Messer, 2 Granaten und 500 Punkten.
2. Überleben, Punkte verdienen, Türen öffnen und die Klinik erkunden.
3. Den Strom einschalten, dann Perks kaufen, die Fundkiste nutzen und Waffen aufwerten.
4. Zombies „trainieren“, Spezialrunden und Boss überstehen, Easter Egg lösen.
5. Irgendwann sterben. Es folgt ein Endbildschirm mit Statistik, dann geht es zurück in die Lobby.

### 5.2 Runden
- **Rundenbeginn:**
  - eigener Musik-Stinger;
  - große, stilisierte Rundenanzeige in eigenem Design (z. B. Striche, die wie mit Blut oder Marker auf eine Klinik-Tafel gekratzt wirken, aber eigenständig gestaltet).
- **Rundenende:** wenn der letzte Zombie tot ist. Eigener Abschluss-Sound, dann etwa 10 s Pause.
- **Zombie-Anzahl (Richtwert Solo):**
  - Runde 1: 6, Runde 2: 8, Runde 3: 13, Runde 4: 18, Runde 5: 24, danach steigend nach Formel;
  - mit mehr Spielern entsprechend mehr;
  - höchstens 24 gleichzeitig lebend (je Grafikstufe anpassbar), der Rest wartet in einer Warteschlange.
- **Lebenspunkte (Richtwert):**
  - Runde 1: 150;
  - bis Runde 9 jede Runde +100;
  - ab Runde 10 jede Runde ×1,1.
- **Tempo:**
  - Runde 1–2: nur Geher;
  - ab etwa Runde 3: erste Läufer;
  - ab etwa Runde 6: überwiegend Läufer;
  - ab etwa Runde 10: Sprinter beigemischt.
- **Spawn-Abstand:** sinkt von etwa 2 s in Runde 1 auf 0,1–0,5 s in hohen Runden.
- **Die letzten Zombies einer Runde** werden nach kurzer Zeit schneller.
  Ein Kriecher bleibt aber Kriecher, damit die Spieler wie im Vorbild mit ihm die Runde „anhalten“ können, um sich vorzubereiten.
- **Spezialrunden:** alle 4–6 Runden zufällig eine Rudel-Runde mit eigenem Spezialgegner (z. B. „Hetzer-Rudel“).
  - Ankündigung durch Nebel, flackerndes Licht und einen eigenen Sound.
  - Gegner erscheinen mit einem Blitz-Effekt.
  - Am Ende der Runde garantiert „Volle Munition“.
- **Bossrunden:** Der Pförtner erscheint ab einer bestimmten Runde, mit eigener Mechanik (siehe 5.11).

### 5.3 Punkte
- Treffer ohne Kill: +10
- Kill am Körper: +50
- Kopfschuss-Kill: +100
- Nahkampf-Kill: +130
- Kill durch Explosion: +50
- Brett reparieren: +10, mit Obergrenze pro Runde
- Wiederbeleben: kleiner Bonus
- Säuberung: +400 für alle
- Bretterwerk: +200 für alle
- Doppelsold verdoppelt alle Punkte

**Startpunkte:** 500. Jeder Spieler hat seine eigenen Punkte.
Optional als eigene Idee: ein „Bankterminal“, über das man Punkte mit Teammitgliedern teilt.

**Kosten (Richtwerte):**

| Was | Punkte |
|---|---|
| Türen | 750–1500 |
| Schutt | 1000–1250 |
| Wandwaffen | 500–1500 |
| Munition nachkaufen | etwa die Hälfte des Waffenpreises |
| Aufgewertete Munition | 4500 |
| Fundkiste | 950 |
| Perks | 1500–4000 |
| Aufwertung | 5000 |
| Fallen | 1000 |

**Punkte-Popups:** „+10“, „+50“ und so weiter schweben kurz in der Farbe des Spielers neben der Punkteanzeige.

### 5.4 Barrikaden
- Jedes Fenster bzw. jeder Zugang hat **6 Bretter**. Das Projekt hat gerade `P.planks=4`, das bitte anpassen und alle Tests mitziehen.
- Zombies kommen am Fenster an und reißen **Brett für Brett** heraus, jedes Mal mit Animation, Holzsplittern und Sound.
  Danach klettern sie mit eigener Animation hindurch.
- **Reparieren:** Taste gedrückt halten. Pro Brett etwa 0,5 s.
  - Das Brett fliegt mit Animation in Position.
  - Dazu Hammer- und Nagelgeräusch.
  - Es gibt Punkte bis zur Obergrenze.
- Durch Fenster kann man schießen und schlagen.
- Bretter zeigen ihren Zustand: Risse, Splitter, Blut.
- Explosionen können Bretter zerstören.

### 5.5 Karte, Freischalten, Strom, Fallen
- Startraum, dann Türen mit Preisschild und Schutthaufen. Jedes freigeschaltete Gebiet aktiviert seine eigenen Fenster und Spawnpunkte. Gespawnt wird **nur in aktiven Zonen**.
- **Strom:** Am Anfang läuft nur Notlicht, die Perks sind aus.
  Am Notstromaggregat im Keller legt man einen großen Hebel um. Dann:
  - Lichter gehen Abschnitt für Abschnitt an, mit Brummen, Klacken und Neon-Flackern;
  - die Automaten fahren mit eigenem Jingle hoch;
  - Fallen und Abkürzungen werden nutzbar.
- **Fallen (eigene Ideen):**
  - Elektrozaun im Türrahmen;
  - Dampf aus geplatzten Rohren im Wartungsgang;
  - zufallende Brandschutztür;
  - jeweils etwa 1000 Punkte, 25 s aktiv, 90 s Abklingzeit;
  - schadet auch Spielern.
- **Abkürzungen:** z. B. ein Aufzug zwischen Keller und OP mit Fahrzeit und Abklingzeit, oder eine Rohrpost für Gegenstände.
- **Level-Design:**
  - Bewusst Trainingsrouten einplanen: Räume mit Rundwegen, Säulen, große Hallen.
  - Engstellen zum Verteidigen, aber nicht zu stark.
  - Mehrere Wege zwischen den Bereichen.
  - Sichtlinien, Orientierungspunkte und gut lesbare Beschilderung der Klinik (Wegweiser, Raumnummern).

### 5.6 Waffen
- **Kategorien:** Pistolen, Maschinenpistolen, Sturmgewehre, Schrotflinten, MGs, Scharfschützengewehre, Werfer, Wunderwaffen.
  Alle mit **eigenen fiktiven Namen** wie im Projekt („Pistole 13“, „MP Nebel“, „Gewehr Rabe“, „Wächter“, „Nachtruf“).
- Höchstens 2 Waffen gleichzeitig, eine dritte nur mit Perk. Waffenwechsel mit Animation.
- **Wandwaffen:**
  - eigenes Design, z. B. Umriss auf einer Asservaten-Tafel oder in einer verschlossenen Vitrine des Sicherheitsdienstes, mit Preisschild;
  - Kauf mit Animation: Man nimmt die Waffe heraus;
  - Munition kann man an derselben Stelle nachkaufen.
- **Fundkiste:**
  - 950 Punkte, Deckel öffnet sich mit Licht und eigener Spieluhr-Melodie;
  - Waffen rotieren etwa 4 s schwebend, dann bleibt eine stehen und ist 12 s abholbar;
  - keine Waffe, die man schon trägt;
  - Gewichtung: Wunderwaffen selten;
  - nach zufällig 4–13 Ziehungen erscheint ein eigenes Zeichen (z. B. ein lachender Schädel auf einem Röntgenbild): Die Kiste verschwindet mit Effekt, man bekommt die Punkte zurück, und sie taucht an einem anderen Ort auf;
  - eine Lichtsäule zeigt von Weitem, wo sie gerade steht.
- **Waffen-Aufwertung („Bestrahlungsgerät“):**
  - 5000 Punkte, nur mit Strom;
  - Waffe hineinlegen, etwa 3 s Prozess mit Animation, Licht und Sound, dann abholen;
  - aufgewertete Waffe bekommt einen neuen eigenen Namen, 2–4-fachen Schaden, größeres Magazin und mehr Reserve;
  - animierte Tarnung, andere Farbe im Mündungsfeuer, tieferer und fetterer Schuss-Sound;
  - manche bekommen Spezialeffekte (Explosiv, Elektrisch, Feuer);
  - optional: erneutes Aufwerten mit eigenen Munitions-Modifikatoren.
- **Wunderwaffen (eigene Ideen, passend zur Klinik):**
  - Defibrillator-Kanone: Elektroschock springt in einer Kette von Zombie zu Zombie;
  - Kälte-Strahler aus der Kryo-Abteilung;
  - Strahlenkanone aus der Radiologie.
  Jede mit eigener Animation, eigenen Effekten und eigenem Sound.
- **Granaten:**
  - 2 pro Runde aufgefüllt, maximal 4;
  - „kochen“ mit Tick-Geräusch.
- **Lockgranate (eigene Idee):** ein piepender Patientenmonitor oder ein Spielzeug von der Kinderstation, das Zombies anlockt und dann explodiert.
- **Messer:** schneller Nahkampf mit kurzem Ausfallschritt. Eine stärkere Nahkampfwaffe kann man kaufen (z. B. Knochensäge oder Feuerwehraxt).
- **Schaden:**
  - Trefferzonen: Kopf mit Multiplikator 2–4, Hals, Brust, Bauch, Arme, Beine;
  - Durchschlag durch mehrere Zombies je nach Waffe;
  - Schadensabfall auf Distanz;
  - Explosionsschaden fällt zum Rand hin ab.

### 5.7 Perks (Automaten)
- Nur mit Strom. Jeder Automat hat:
  - eigenes Design einer erfundenen Pharma-/Getränkefirma, leuchtend, mit Gebrauchsspuren;
  - einen eigenen Jingle von etwa 15 s, der gelegentlich spielt, wenn man in der Nähe ist;
  - eine eigene Trinkanimation: Flasche oder Dose, **keine Spritzen, keine Pillen**;
  - ein eigenes Icon im HUD.
- **Vorhandene Perks verbessern:**
  - Vitalplus: mehr Treffer aushalten, ohne Perk 2–3 Treffer bis zum Down, mit Perk 5;
  - Schnellhand: schneller nachladen;
  - Adrenalin: schneller und länger sprinten;
  - Sturmzelle: schnellere Impulse bzw. Feuerrate;
  - Transfusion: Heilung.
- **Neue Perk-Ideen, alle mit eigenen Namen:**
  - schneller wiederbeleben, solo 3× selbst wiederbeleben;
  - dritte Waffe;
  - Explosionsschutz, dazu eine Explosion beim Hechtsprung;
  - ruhige Hand mit weniger Streuung;
  - schnellere Regeneration.
- **Limit:** 4 Perks gleichzeitig. Bei einem Down verliert man alle Perks.

### 5.8 Power-ups
- **Drop:** von getöteten Zombies.
  - Nach Punkte-Schwellen, die mit jedem Drop steigen, sonst mit kleiner Zufallschance.
  - Höchstens 4 pro Runde.
- **Aussehen:**
  - schwebendes, rotierendes eigenes Symbol mit Leuchten, Partikeln und Brummen;
  - nach etwa 26 s beginnt es zu blinken, nach etwa 30 s verschwindet es.
- Beim Aufheben ruft eine **eigene Sprecher-Stimme** das Power-up aus.
- **Vorhandene Power-ups:**
  - Volle Munition: inklusive Granaten;
  - Todesstoß: 30 s lang tötet jeder Treffer;
  - Doppelsold: 30 s doppelte Punkte;
  - Säuberung: tötet alle aktiven Zombies, +400;
  - Bretterwerk: repariert alle Fenster, +200.
- **Neu (eigener Name):** ein „Ausverkauf“, bei dem die Fundkiste 30 s lang fast nichts kostet.
- Aktive Power-ups erscheinen mit Timer-Icon im HUD.

### 5.9 Leben, Down, Wiederbeleben, Game Over
- **Leben:**
  - Nach etwa 3–4 s ohne Schaden schnelle Regeneration.
  - Bei Treffern: Blut am Bildschirmrand, Herzschlag, gedämpfter Ton, kurze Verlangsamung.
- **Down („letztes Gefecht“):**
  - Der Spieler liegt am Boden, kann langsam kriechen und mit einer Pistole schießen.
  - Das Bild wird entsättigt.
  - Ausblut-Timer 30–45 s.
  - Zombies ignorieren Liegende.
  - Beim Down gehen etwa 5–10 % der Punkte verloren.
- **Wiederbeleben:**
  - Taste 3–4 s halten, mit Perk etwa halb so lang.
  - Fortschrittsbalken und Animation.
  - Über liegenden Spielern ist ein Icon durch Wände sichtbar und färbt sich mit der Zeit von Gelb zu Rot.
- **Solo:** Ohne Wiederbelebungs-Perk bedeutet ein Down Game Over.
- **Tot:** Man schaut zu und kommt zu Beginn der nächsten Runde mit der Startpistole zurück.
- **Game Over** (alle tot):
  - Zeitlupe, dann eine Kamerafahrt durch die Klinik;
  - eigene Endmusik;
  - Statistik je Spieler: Runden, Kills, Kopfschüsse, Punkte, Wiederbelebungen, Downs;
  - danach zurück in die Lobby.

### 5.10 Zombie-Verhalten
- **Spawn-Animationen passend zur Klinik:**
  - durch Fenster hinter Barrikaden;
  - aus Leichenkühlfächern;
  - aus Lüftungsschächten;
  - aus dem Aufzugsschacht;
  - unter Betten hervor;
  - durch Wandlöcher.
- **Ziel:** der nächste Spieler nach Wegkosten, nicht nach Luftlinie. Zielwechsel mit kurzer Verzögerung.
- **Schwarmverhalten:** keine Überlappung (Separation), natürliches Gedränge, Umgehen von Hindernissen, keine Zombies, die in Wänden stecken.
- **Feststecken:** Wer feststeckt oder sehr weit weg ist, wird unsichtbar neu gespawnt, näher an den Spielern.
- **Angriff:**
  - Schlag mit erkennbarer Ausholbewegung, damit es fair ist;
  - Reichweite 3–4 Studs;
  - der Schaden je nach Runde.
- **Treffer:**
  - Hitboxen pro Körperteil;
  - Reaktionen nach Trefferzone: Kopf zuckt, Stolpern, Taumeln bei starken Waffen.
- **Abtrennen von Gliedmaßen** im Rahmen der Richtlinien:
  - Kopf: Tod;
  - Arm: greift einhändig weiter;
  - Beine: wird zum Kriecher;
  - Explosionen schleudern Zombies weg.
- **Stimmen:** jeder Zombie spricht in Abständen; eigene Schreie beim Angriff und beim Sprinten.
- **Leichen:** bleiben kurz liegen (als Ragdoll, aus einem Pool), dann verblassen sie.
- **Optische Varianten:** Patienten, Pflege, Ärzte, Sicherheitsdienst, Besucher. Unterschiede nur im Aussehen; Spezialtypen haben eigene Regeln.

### 5.11 Spezialgegner und Boss (vorhanden, ausbauen)
- **Hetzer:** schnell, im Rudel, für die Spezialrunden.
- **Kriecher:** kommt durch Lüftungen, hinterlässt eine Giftlache.
- **Koloss:** langsamer Tank, gepanzerter Torso, verwundbarer Kopf.
- **Pförtner (Boss):**
  - erscheint ab einer bestimmten Runde;
  - Ankündigung durch Licht, Erschütterung und Brüllen;
  - bricht durch Wände;
  - hat eine Schwachstelle;
  - hinterlässt eine Belohnung.

### 5.12 Nebenaufgaben und Easter Eggs
- **Musik-Easter-Egg:** 3 versteckte Objekte aktivieren, z. B. alte Kassettenrekorder. Dann spielt ein **eigener Song**: eigene Komposition, Gesang nur mit eigenen oder lizenzierten Aufnahmen.
- **Lore-Tonbänder:** erzählen eine eigene Geschichte von Klinik 13 (Patientenakten, Durchsagen, letzte Nachrichten).
- **Baustellen:** Teile auf der Karte sammeln und an einer Werkbank z. B. ein Schutzschild oder eine Falle bauen.
- **Hauptquest:** mehrere Stufen, z. B. Wunderwaffe bauen, Ritual oder Experiment, Bosskampf, Ende mit Belohnung und Abspann.
- Kleine Geheimnisse mit Bonuspunkten.
- Roblox-Badges für Meilensteine.

### 5.13 HUD und Oberfläche (eigener Stil, schlicht, gut lesbar)
Das Projekt hat bereits ein HUD im Shooter-Stil. Baue es so aus:
- Rundenanzeige groß und stilisiert.
- Punkte aller Spieler mit Spielerfarbe.
- Punkte-Popups.
- Munition (Magazin/Reserve), Granaten.
- Perk-Icons, Power-up-Timer.
- Trefferanzeige mit eigenem Treffer- und Kopfschuss-Sound.
- Richtungsanzeige für Schaden.
- Kompass.
- Revive-Icons über liegenden Spielern.
- Interaktionshinweise im Stil „[E] halten: Tür öffnen (750)“.
- Einstellungsmenü.
- Barrierefreiheit:
  - Farbsehschwäche-Modus;
  - Untertitel und visuelle Hinweise für wichtige Geräusche;
  - Bewegungen reduzierbar.

### 5.14 Lobby und Koop (neu, Wunsch von mir)
- **Lobby:** Wer das Spiel startet, landet zuerst in einer **frei begehbaren Lobby**, im gleichen realistischen Stil.
  Ein Vorschlag: das Foyer der Klinik kurz vor dem Ausbruch, oder ein Sammelpunkt davor. Mach mir Vorschläge.
- **Skin-Shop in der Lobby:**
  - Skins an der eigenen Figur ansehen und drehen, dann kaufen;
  - nur kosmetisch;
  - Vorlagen schicke ich später als Inspiration.
- **4 Startfelder:**
  - Wer sich auf ein Feld stellt, tritt dieser Gruppe bei.
  - Anzeige „1/3“, „2/3“, „3/3“.
  - Pro Runde **1, 2 oder 3 Spieler**, also allein, zu zweit oder zu dritt. `P.maxPlayers` auf 3 setzen.
  - Countdown etwa 15 s, sobald mindestens 1 Spieler auf dem Feld steht; bei 3/3 sofort.
  - Wer vom Feld geht, verlässt die Gruppe.
  - Start per Teleport auf einen reservierten Server mit den Gruppendaten (`TeleportService:ReserveServer`).
- **Dazu:**
  - Freunde einladen;
  - Bestenlisten und Statistiken in der Lobby;
  - optional ein Schießstand zum Ausprobieren.
- Mehrere Lobby-Server, sauber getrennt vom Spiel-Server (eigener Place).
- Frag mich, falls an dieser Idee etwas unklar ist, bevor du sie baust.

### 5.15 Fortschritt und Speichern
- DataStore wie in `Kasse.luau`, mit Wiederholversuchen und Sitzungs-Sperre gegen Datenverlust.
- Gespeichert werden: Statistiken, höchste Runde, freigeschaltete Skins, Einstellungen.
- Bestenlisten bleiben getrennt in „Legit“ und „Mit Käufen“.
- Badges.

### 5.16 Balance
- Zielzeiten (Richtwert):
  - Runde 1–5: je 1–2 min;
  - Runde 15: etwa 4 min;
  - gute Spieler erreichen Runde 30+.
- Schwierigkeit über Zahlen in `Plan.luau` einstellbar.
- Simulationstest in Lune für die Wirtschaft und die Rundenformel.

---

## 6. Grafik: der „Unreal-Look“ in Roblox

### 6.1 Grundsätze
- Alles Sichtbare als **MeshParts** aus Blender:
  - Fasen an allen Kanten;
  - echte Proportionen;
  - modulares Baukastensystem für Wände, Böden, Decken, Türen, Fenster;
  - Trim-Sheets für Leisten und Kanten.
- Keine sichtbaren Standard-Parts. Kollisionen über einfache unsichtbare Parts oder passende CollisionFidelity.
- **Maßstab:** Spielfigur etwa 5,5–6 Studs. Türen, Treppen und Möbel in echten Größenverhältnissen.
- **Texeldichte einheitlich**, z. B. 512 px pro 4 Studs. Keine verwaschenen Texturen neben scharfen.
- **Budgets je Objekt:** Dreiecke, Texturgröße höchstens 1024 px, nur Hauptobjekte werfen Schatten (CastShadow).

### 6.2 Materialien
- **PBR** über SurfaceAppearance (Farbe, Normal, Rauheit, Metall) und **MaterialVariant** (MaterialService) für große Flächen wie Fliesen, Beton, Putz und Linoleum.
- **Variation:**
  - Schmutz, Wasserflecken, Kratzer, Rost, abgeplatzte Farbe;
  - Blut im erlaubten Rahmen;
  - als Decals und Overlays, damit sich nichts sichtbar wiederholt.
- **Nasse Flächen:** Rauheits-Masken, Pfützen mit niedriger Rauheit, glänzende Fliesen.
- **Glas:** leicht transparent, Spiegelung, Schmutz und Risse als Textur.
- **Metall:** Rauheit variiert, Kanten abgenutzt.
- **Texturquellen:** eigene Arbeit oder CC0 (ambientCG, Poly Haven). Lizenzliste in `assets/texturen/LIZENZEN.txt`.

### 6.3 Licht
- **Future-Lighting.** Lighting-Werte für Nacht sauber einstellen und begründen: Brightness, Ambient, OutdoorAmbient, EnvironmentDiffuseScale, EnvironmentSpecularScale, ExposureCompensation, ClockTime.
- **Farbtemperaturen:**
  - Neonröhren kalt und leicht grünlich;
  - Notlicht rot;
  - Mondlicht bläulich;
  - Feuer orange;
  - Monitore cyan.
- **Neonröhren flackern realistisch:** Startflackern, Brummen, Klicken, defekte Röhren mit unregelmäßigem Muster.
- **Licht-Tricks, weil es kein indirektes Licht gibt:**
  - schwache Fülllichter ohne Schatten als „Bounce“;
  - leuchtende Texturen;
  - Licht-Karten;
  - Beams als Lichtstrahlen durch Staub und Fenster.
- **Nebel und Volumen:** Atmosphere-Dichte und Dunst, Partikel-Nebelschwaden in Bodennähe, Staub im Licht.
- **Stromausfall:** Lichter gehen nacheinander aus, Notlicht springt an. Taschenlampe mit Schatten.
- **Gewitter:** Blitze durch die Fenster, kurze harte Schatten, Donner verzögert je nach Entfernung.
- **Budget:** Anzahl der Lichter mit Schatten je Grafikstufe begrenzen.

### 6.4 Post-Processing
- ColorCorrection für ein filmisches Farbschema, also kühle Schatten und warme Lichter.
- Bloom mit hoher Schwelle.
- DepthOfField nur beim Zielen und im Menü.
- Leichte Vignette, Körnung, Blur im Menü.
- Falls verfügbar: Tonemapping-Optionen (ColorGradingEffect).
- Alles je Grafikstufe abschaltbar.

### 6.5 Effekte
- **Mündungsfeuer:** Flipbook-Partikel, kurzes Licht, Rauch.
- **Hülsenauswurf** mit Physik und Sound.
- **Einschläge je Material:**
  - Fliese: Splitter, Staub;
  - Metall: Funken;
  - Holz: Späne;
  - Fleisch: Blut;
  - Decals mit Pool und Begrenzung.
- **Blut** im Rahmen der Richtlinien: Partikel, Spritzer an Wänden, Lachen am Boden, Blut auf der Kamera bei Treffern.
- Feuer, Rauch, Dampf aus Rohren, Wassertropfen, Regen an Fenstern, Glasscherben, Funken aus kaputten Kabeln.

### 6.6 Bereiche der Klinik (mit Requisiten und Geschichten)
- **Empfang und Wartebereich:** Stühle, Infoscreens, Nummernautomat, umgestürzte Pflanzen.
- **Notaufnahme:** Triage-Kabinen mit Vorhängen, Tragen, Defibrillator, Monitorwagen.
- **OP:** OP-Leuchte, Instrumententische, gefliest, Bodenabfluss.
- **Intensivstation:** Beatmungsgeräte, Infusionsständer, Glaswände.
- **Patientenzimmer:** Betten, Nachtkästchen, vertrocknete Blumen, Fernseher an der Decke.
- **Leichenhalle:** Kühlfächer, Stahltische, Waagen.
- **Untersuchung und Radiologie:** Röntgengerät, Leuchtkasten, Bleischürzen.
- **Labor:** Kühlschränke, Proben, Zentrifugen.
- **Apotheke:** Regale, Gitter.
- **Archiv:** Aktenberge.
- **Wäscherei:** Wagen, Trommeln.
- **Küche:** Edelstahl, Tablettwagen.
- **Pausenraum:** Kaffeemaschine, Automat, Spinde.
- **Wartungsgänge:** Rohre, Kabeltrassen, Ventile, Dampf.
- **Keller:** Wasser am Boden, Notstromaggregat.
- **Treppenhäuser und Aufzüge:** Geländer, Notausgangsschilder.
- **Spuren des Ausbruchs** überall:
  - Barrikaden aus Möbeln, Evakuierungsschilder, Absperrband;
  - zurückgelassene Taschen, umgekippte Rollstühle;
  - Durchsagen-Lautsprecher, Kritzeleien und Warnungen an den Wänden.

### 6.7 Figuren-Look
- **Haut:** Farbtextur mit Poren, Adern, Flecken. Weil Roblox kein Subsurface-Scattering hat, wird es in der Textur vorgetäuscht.
- Feuchte Augen als eigenes Mesh mit niedriger Rauheit. Zähne, Zahnfleisch.
- Haar-Karten mit Alpha.
- Mehrschichtige Kleidung.
- Wunden als Textur und kleine Meshes.
- **Variation:** Textur-Tausch, Einfärbung, Accessoires (Namensschild, Stethoskop, Schutzbrille, Mütze).
- **LOD-Stufen:** nah volle Figur, mittel reduziert, fern die einfache Teile-Figur. Das System ist in `Huelle.luau` vorbereitet.

### 6.8 Waffen-Look
- High-Poly gebacken auf ein Low-Poly-Modell mit 4000–10000 Dreiecken, PBR, Gebrauchsspuren.
- Rotpunkt-Visier mit leuchtendem Punkt.
- Arme und Hände in der Ego-Ansicht mit Ärmeln passend zum Skin.

---

## 7. Animation

- **Werkzeugkette:**
  - Blender (Rig, Mocap aufbereiten), dann FBX;
  - dann Roblox: Import über den Animation Editor oder Moon Animator.
  - Animationen als eigene Assets hochladen und die IDs in `Plan.luau` eintragen.
- **Je Zombie-Typ:**
  - Idle (3 Varianten);
  - Gehen (3 Varianten, humpeln, schlurfen), Laufen, Sprinten, Kriechen;
  - Angriff (3 Varianten);
  - Trefferreaktionen nach Zone: Kopf, Brust, Bein links und rechts;
  - Stolpern, Fallen, Aufstehen;
  - Bretter reißen, durchs Fenster klettern;
  - Spawn-Animationen;
  - Sterben (4 Varianten) mit Übergang in eine Ragdoll.
- **Mischen:**
  - Gewichte der AnimationTracks;
  - Tempo passend zur Bewegung, damit die Füße nicht rutschen;
  - additive Ebenen für Atmen, Kopfzucken und Blicke.
- **IK (IKControl):**
  - Füße auf Treppen und Schutt;
  - Kopf schaut zum Spieler;
  - Hände greifen an Fensterrahmen und Bretter.
- **Ragdoll:**
  - BallSocketConstraints mit Grenzen;
  - Geschwindigkeit wird übernommen;
  - Physik auf dem Client, Pool und Aufräumen.
- **Spieler in Ego-Sicht, je Waffe:**
  - ziehen, wegstecken, Idle, gehen, sprinten, zielen, schießen;
  - nachladen: taktisch, und länger bei leerem Magazin;
  - begutachten, Nahkampf, Granate werfen;
  - Perk trinken, Waffe aus der Kiste nehmen, Wiederbeleben, Down-Zustand.
- **Dritte Person:** passende Animationen für die anderen Spieler.
- **Animation-Events** (Marker) steuern Sounds und Effekte genau im richtigen Moment, z. B. Magazin raus, Magazin rein, Verschluss.

---

## 8. Bewegung und Waffengefühl (schnell, direkt, präzise und flüssig)

- **Spieler-Bewegung (Richtwerte):**
  - Gehen etwa 16, Sprinten etwa 24 mit Ausdauer (Adrenalin verlängert);
  - Zielen bremst ab;
  - Ducken;
  - Hechtsprung in Bauchlage (im Projekt vorhanden, verfeinern);
  - optional Rutschen;
  - Springen mit Landungsstoß;
  - über niedrige Hindernisse klettern.
- **Physik der Bewegung:**
  - Beschleunigungs- und Bremskurven statt sofortiger Geschwindigkeit;
  - gute Reibung;
  - prüfen, ob ControllerManager besser passt als der Standard-Humanoid.
- **Kamera:**
  - Sichtfeld standardmäßig 80, einstellbar;
  - Zoom beim Zielen je Waffe mit weicher Kurve in etwa 0,2 s;
  - eigene Empfindlichkeit beim Zielen;
  - kleines Kopfwippen;
  - keine Ruckler.
- **Waffenschwanken** mit gedämpften Federn: folgt Maus und Bewegung, schwingt nach.
- **Rückstoß:**
  - sichtbarer Waffenstoß und Kamerastoß, die zurückfedern;
  - Rückstoßmuster je Waffe, erster Schuss präzise;
  - Streuung aus der Hüfte mit dynamischem Fadenkreuz.
- **Feuerrate exakt und unabhängig von der Bildrate:** Zeit wird aufaddiert.
- **Treffer:**
  - Raycast auf dem Client, Prüfung auf dem Server mit Lag-Ausgleich;
  - Schrotflinten mit Schrotkugeln;
  - Trefferanzeige mit eigenem Treffer- und Kopfschuss-Sound.
- **Eingaben:**
  - Puffer, damit nichts verschluckt wird;
  - Nachladen per Sprint abbrechen;
  - schneller Waffenwechsel;
  - Nahkampf mit Ausfallschritt;
  - Granate kochen.
- **Technik:** Alles bildratenunabhängig in RenderStepped bzw. PreSimulation. Ziel: butterweich bei 60 FPS und mehr.
- **Handy und Controller:**
  - Auto-Feuer als Option;
  - Zielhilfe (Verlangsamung über Zielen) nur für Touch und Controller;
  - frei anpassbare Touch-Tasten.

---

## 9. Sound

- **Technik:** Prüfe die **neue Audio-API** (AudioPlayer, AudioEmitter, AudioListener, Wire, AudioReverb, AudioEqualizer, AudioFilter, AudioCompressor, AudioFader) gegen das bestehende System aus Sound und SoundGroup in `Regie.luau`. Empfiehl, was besser ist, und baue es um.
- **3D-Raumklang:**
  - Verdeckung durch Wände: Höhen dämpfen, leiser;
  - Hall je Raum: gekachelter OP, langer Flur, Keller, Treppenhaus, kleiner Raum;
  - Entfernungsebenen nah, mittel, fern.
- **Waffen in Schichten:**
  - Mechanik, Knall, Druck im Bass, Raumanteil drinnen und Nachhall;
  - entfernte Schüsse anderer Spieler klingen anders;
  - Nachladen Schritt für Schritt synchron zur Animation;
  - Hülsen springen je nach Untergrund verschieden;
  - aufgewertete Waffen klingen fetter.
- **Zombie-Stimmen je Typ:**
  - Idle, bemerkt, verfolgt, Angriff, getroffen, Tod, Spezial;
  - mehrere Varianten, zufällige Tonhöhe und Lautstärke;
  - Begrenzung gleichzeitiger Stimmen mit Priorität: nahe und gefährliche zuerst.
- **Foley:**
  - Schritte je Untergrund (Fliese, Metall, Wasser, Schutt, Linoleum, Teppich) und Tempo (gehen, sprinten, ducken);
  - Kleidung raschelt;
  - Atmen beim Sprinten und bei wenig Leben;
  - Bretter, Türen, Kiste, Automaten.
- **Ambiente:** Brummen, Lüftung, Regen, Donner, Tropfen, entfernte Schreie, Durchsagen, Spuk-Geräusche.
- **Musik (alles eigene Kompositionen):**
  - dynamische Schichten: Ruhe, Spannung, Kampf, Boss;
  - Stinger für Rundenstart und -ende;
  - Perk-Jingles, Spieluhr-Melodie der Kiste;
  - Easter-Egg-Song, Endmusik;
  - eigene Sprecher-Stimme für Power-ups und Durchsagen.
- **Mischung:**
  - Lautheitsziele;
  - Ducking: Wichtiges senkt kurz die Musik;
  - Prioritäten, Stimmenbegrenzung;
  - Regler für Master, Musik, Ambiente, Gegner, Stimmen, Effekte, Oberfläche (vorhanden).
- **Quellen:**
  - eigene Synthese (`klang/synth.py`);
  - eigene Aufnahmen, z. B. Schritte, Holz brechen, Kleidung, Stimmen von Freunden mit deren Einverständnis;
  - Freesound nur CC0 oder CC-BY;
  - Sonniss GDC Bundles;
  - Roblox Creator Store.
  Alles dokumentiert in `assets/audio/KLANGLISTE.txt`. Hochladen über `roblox/hochladen.py`.

---

## 10. Netzwerk und Code-Architektur

- **Der Server bestimmt, was gilt:** Punkte, Schaden, Käufe, Zombie-Leben, Runden, Power-ups.
- **Der Client macht:** eigene Bewegung, Ego-Waffe, Effekte, Sounds, HUD.
- **Sicherheit:**
  - Begrenzung für jede Remote-Anfrage;
  - Prüfung aller Eingaben: Feuerrate, Entfernung, Sichtlinie, Punktestand;
  - kein Vertrauen in Werte vom Client.
- **Zombies:**
  - Simulation auf dem Server;
  - komprimierte Positions-Pakete über UnreliableRemoteEvent (im Projekt als „Bewegung“ vorhanden);
  - Interpolation auf dem Client mit kleinem Puffer, damit nichts springt.
- **Code:**
  - Module mit klaren Aufgaben, typisiertes Luau (`--!strict` wo möglich);
  - Verbindungen trennen, damit kein Speicher leckt;
  - Pools statt ständigem Neuerzeugen;
  - Kommentare und Namen auf Deutsch wie im Projekt.
- **Tests** für jedes neue System im Lune-Stil des Projekts.

---

## 11. Leistung

- **Ziel:** stabile 60 FPS auf einem Mittelklasse-PC, auf Handys 30–60 FPS.
- **Budgets je Grafikstufe:**
  - aktive Zombies und ihr LOD;
  - Lichter mit Schatten;
  - Partikel, Decals, Ragdolls;
  - Texturspeicher;
  - Dreiecke.
- **Weit entfernte Zombies:**
  - einfachere Animation, seltenere Updates;
  - dann die einfache Figur;
  - außerhalb der Sicht noch weniger.
- **Weitere Maßnahmen:**
  - StreamingEnabled mit passenden Modell-Einstellungen;
  - Pooling für Zombies, Effekte, Decals, Sounds.
- **Messen:** mit dem MicroProfiler, Ergebnisse dokumentieren.
- **Grafikstufen Niedrig bis Ultra** (vorhanden). Gib für jede Stufe an, was sie kostet und was sie abschaltet.

---

## 12. Steuerung

- **PC:** WASD, Maus, frei belegbare Tasten.
- **Controller:**
  - linker Trigger zielen, rechter Trigger schießen;
  - linker Stick drücken: sprinten;
  - rechter Stick drücken: Nahkampf;
  - Taste für Nachladen und Interagieren;
  - Steuerkreuz für Granaten.
- **Handy:** Touch-Tasten (vorhanden) verbessern und anpassbar machen.
- **Einstellungen:**
  - Empfindlichkeit, Sichtfeld, Invertieren;
  - Zielen halten oder umschalten;
  - Auto-Sprint;
  - Bewegungen reduzieren, Farbsehschwäche, Untertitel.

---

## 13. Arbeitsweise und Lieferung

**Phasen:**
- **Phase 0:** Referenzmappe, Style Bible, Mechanik-Dokument mit allen Zahlen als Tabellen, Plan mit Reihenfolge, Aufwand und Risiken. Dazu höchstens 10 Fragen an mich.
- **Phase 1: Beispielszene.** Ein Klinikflur mit:
  - einem Zombie mit Animationen;
  - Licht und Sound;
  - Ego-Waffe mit Schießen und Nachladen;
  - Bewegung.
  Ziel ist, dass es sich schon nach dem Vorbild anfühlt und nach Unreal aussieht. **Erst wenn ich sie gut finde, geht es weiter.**
- **Phase 2:** Kernschleife auf der ganzen Karte:
  - Runden und Punkte;
  - Barrikaden, Türen, Strom;
  - Fundkiste, Wandwaffen, Perks, Aufwertung, Power-ups;
  - Down und Wiederbeleben, Game Over.
- **Phase 3:** Grafik und Sound der ganzen Klinik.
- **Phase 4:** Lobby, Skin-Shop, Koop mit 1–3 Spielern.
- **Phase 5:** Spezialrunden, Boss, Easter Eggs, Feinschliff, Leistung, alle Tests.

**Nach jedem Schritt lieferst du:**
- geänderte und neue Dateien (vollständig, nicht nur Ausschnitte, wenn ich sie einfügen soll);
- klar getrennt: **umgesetzt**, **getestet** (womit) und **nur vorgeschlagen**;
- eine Schritt-für-Schritt-Anleitung, wie ich es in Roblox Studio prüfe, handytauglich und kurz;
- Vorschaubilder oder eine genaue Beschreibung, was ich sehen soll;
- die aktualisierte Lizenzliste;
- offene Probleme und den nächsten Schritt.

**Regeln, die immer gelten:**
- Alle bestehenden Spielmechaniken bleiben, bis wir bewusst etwas ersetzen.
- Keine erfundenen Asset-IDs, keine fremden Spieldateien, keine geschützten Namen oder Designs.
- Roblox-Richtlinien einhalten.
- Ehrlich bleiben: Wenn etwas in Roblox nicht geht, sag es.

---

## 14. Abnahmekriterien (Checkliste)

Ich prüfe am Ende diese Punkte:

1. Nirgends sind blockige Standard-Parts oder Plastik-Optik zu sehen. Alles ist MeshPart mit PBR.
2. Licht, Nebel und Farben wirken filmisch, und jeder Bereich hat seine eigene Stimmung.
3. Zombies sehen realistisch aus, und jeder Typ ist erkennbar verschieden.
4. Zombies bewegen sich ohne rutschende Füße und ohne Teleportieren, und der Übergang in die Ragdoll ist flüssig.
5. Die Bewegung des Spielers fühlt sich direkt und weich an, mit sauberem Sprint, Hechtsprung und Klettern.
6. Jede Waffe hat Rückstoß, Schwanken, Nachladen mit Animation und Sound und eine Trefferanzeige.
7. Die Rundenformel, die Punkte und die Preise entsprechen dem Mechanik-Dokument.
8. Barrikaden mit 6 Brettern funktionieren: Abreißen und Reparieren mit Punkten und Obergrenze.
9. Strom, Perks (höchstens 4, Verlust beim Down) und Aufwertung funktionieren.
10. Die Fundkiste arbeitet mit Gewichtung, Umzug und Lichtsäule.
11. Power-ups erscheinen nach den Drop-Regeln (höchstens 4 pro Runde), blinken und verschwinden.
12. Down, Wiederbeleben, Ausbluten, Solo-Regel und Game-Over-Bildschirm funktionieren.
13. Spezialrunden und Boss funktionieren.
14. Mindestens ein Easter Egg und das Musik-Easter-Egg funktionieren.
15. Lobby: frei begehbar, Skin-Shop, 4 Startfelder, 1–3 Spieler, Countdown, Teleport.
16. Sounds klingen nach Raum, Verdeckung und Entfernung, und kein Standard-Roblox-Sound bleibt übrig.
17. Dynamische Musik mit weichen Übergängen, alle Regler funktionieren.
18. Stabile 60 FPS auf PC bei 24 Zombies, auf dem Handy spielbar.
19. Alle Lune-Tests sind grün, und für neue Systeme gibt es neue Tests.
20. Die Lizenzliste ist vollständig, und es gibt keine geschützten Namen oder Inhalte.

---

## 15. Los geht's

Fang mit **Phase 0** an:
1. Lies `UEBERGABE.md` und den Code.
2. Recherchiere die Referenzen.
3. Schreib das Mechanik-Dokument und die Style Bible.
4. Mach den Plan.
5. Stell mir deine wichtigsten Fragen.

Danach wartest du auf mein Okay für die Beispielszene.
