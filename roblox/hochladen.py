#!/usr/bin/env python3
"""Lädt die eigenen Dateien des Projekts über die Roblox Open Cloud API hoch
und trägt die erhaltenen IDs in roblox/Plan.luau ein.

Hochgeladen wird nur, was dieses Projekt selbst erzeugt hat (Lizenzen:
assets/audio/KLANGLISTE.txt, assets/modelle/zombie-patient/LIESMICH.txt).
Keine IDs werden geraten: jede ID stammt aus einer Antwort der API.

Voraussetzungen
  Umgebungsvariable ROBLOX_API_KEY  (API-Schlüssel, Berechtigung "Assets": Read + Write)
  Umgebungsvariable ROBLOX_USER_ID  (oder --nutzer 123): Roblox-Nutzer-ID als Ersteller

Aufrufe
  python roblox/hochladen.py --pruefen            nur Schlüssel und Berechtigungen anzeigen
  python roblox/hochladen.py --probe              nichts senden, nur zeigen, was hochginge
  python roblox/hochladen.py                      alles (Bilder, Modell, Klänge)
  python roblox/hochladen.py --nur bilder,modell  nur Teile davon
  python roblox/hochladen.py --eintragen          nur Plan.luau aus dem Protokoll neu schreiben

Das Protokoll assets/roblox-ids.json hält jede hochgeladene Datei mit Prüfsumme fest.
Ein zweiter Lauf lädt nur Neues oder Geändertes hoch. Er kann also nach einem
Abbruch (z. B. Monatsgrenze für Audio) einfach wiederholt werden.

Der Schlüssel wird nur im Header x-api-key an apis.roblox.com gesendet und nie
ausgegeben, geloggt oder in eine Datei geschrieben.
"""
import argparse, hashlib, json, os, re, sys, time, uuid, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
API = "https://apis.roblox.com"
LEDGER = os.path.join(ROOT, "assets", "roblox-ids.json")
PLAN = os.path.join(ROOT, "roblox", "Plan.luau")
AUDIO = os.path.join(ROOT, "assets", "audio")
MODEL = os.path.join(ROOT, "assets", "modelle", "zombie-patient")

# Bild -> (Teil des Modells, Kanal)
LOOKS = {
    "koerper_farbe": ("Koerper", "color"), "koerper_normal": ("Koerper", "normal"), "koerper_rauheit": ("Koerper", "rough"),
    "hemd_farbe": ("Hemd", "color"), "hemd_normal": ("Hemd", "normal"), "hemd_rauheit": ("Hemd", "rough"),
    "hose_farbe": ("Hose", "color"), "hose_normal": ("Hose", "normal"), "hose_rauheit": ("Hose", "rough"),
    "haar_farbe": ("Haare", "color"),
}
LOOK_ORDER = ["Koerper", "Hemd", "Hose", "Haare"]

# Reihenfolge der Klänge: Wichtiges zuerst, falls die Monatsgrenze für Audio greift
SOUND_PRIORITY = [
    "zombieMoan", "zombieGrowl", "stepTile", "musicTension", "musicFight", "musicCalm", "rain", "thunder",
    "runnerScream", "crawlerGurgle", "bossRoar", "board", "stinger", "musicBoss", "hum", "vent", "heartbeat",
    "zombieDrag", "stepWater", "stepMetal", "doorCreak", "monitor", "flicker", "drip", "zombieScream",
]


class Stop(Exception):
    pass


def key():
    k = os.environ.get("ROBLOX_API_KEY", "").strip()
    if not k:
        raise Stop("ROBLOX_API_KEY ist nicht gesetzt.")
    return k


def call(method, path, body=None, headers=None, auth=True, tries=5):
    h = dict(headers or {})
    if auth:
        h["x-api-key"] = key()
    for i in range(tries):
        req = urllib.request.Request(API + path, data=body, headers=h, method=method)
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                raw = r.read()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as e:
            text = e.read().decode("utf-8", "replace")[:600]
            if e.code in (429, 500, 502, 503, 504) and i < tries - 1:
                wait = int(e.headers.get("Retry-After") or 0) or 4 * 2 ** i
                print(f"   … {e.code}, neuer Versuch in {wait} s")
                time.sleep(wait)
                continue
            raise HTTPFail(e.code, text)
        except urllib.error.URLError as e:
            if i < tries - 1:
                time.sleep(4 * 2 ** i)
                continue
            raise Stop(f"Keine Verbindung zu {API}: {e.reason}")


class HTTPFail(Exception):
    def __init__(self, code, text):
        super().__init__(f"HTTP {code}: {text}")
        self.code, self.text = code, text


def introspect():
    d = call("POST", "/api-keys/v1/introspect", json.dumps({"apiKey": key()}).encode(),
             {"Content-Type": "application/json"}, auth=False)
    d.pop("apiKey", None)
    return d


def can_write(info):
    for s in info.get("scopes", []):
        if s.get("name") == "asset" and "write" in s.get("operations", []):
            return True
    return False


def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def multipart(request, path, ctype):
    b = uuid.uuid4().hex
    with open(path, "rb") as f:
        data = f.read()
    parts = [
        f"--{b}\r\nContent-Disposition: form-data; name=\"request\"\r\nContent-Type: application/json\r\n\r\n".encode(),
        json.dumps(request).encode(), b"\r\n",
        f"--{b}\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"{os.path.basename(path)}\"\r\n"
        f"Content-Type: {ctype}\r\n\r\n".encode(),
        data, f"\r\n--{b}--\r\n".encode(),
    ]
    return b"".join(parts), f"multipart/form-data; boundary={b}"


def wait_op(op):
    name = op.get("operationId") or op.get("path", "").split("/")[-1]
    for i in range(60):
        if op.get("done"):
            break
        time.sleep(min(2 + i, 10))
        op = call("GET", f"/assets/v1/operations/{name}")
    if not op.get("done"):
        raise Stop(f"Vorgang {name} nach mehreren Minuten nicht fertig; später mit demselben Aufruf wiederholen.")
    if op.get("error"):
        raise HTTPFail(0, json.dumps(op["error"]))
    res = op.get("response", {})
    aid = res.get("assetId")
    if not aid:
        raise HTTPFail(0, "Antwort ohne assetId: " + json.dumps(res)[:300])
    return int(aid), res


def upload(path, asset_type, name, desc, ctype, user):
    request = {
        "assetType": asset_type,
        "displayName": name[:50],
        "description": desc[:1000],
        "creationContext": {"creator": {"userId": str(user)}},
    }
    body, ct = multipart(request, path, ctype)
    op = call("POST", "/assets/v1/assets", body, {"Content-Type": ct})
    return wait_op(op)


def asset_info(aid):
    try:
        return call("GET", f"/assets/v1/assets/{aid}")
    except HTTPFail:
        return None


def load_ledger():
    if os.path.exists(LEDGER):
        with open(LEDGER, encoding="utf-8") as f:
            return json.load(f)
    return {"hinweis": "Von roblox/hochladen.py geschrieben. IDs stammen aus Antworten der Roblox-API.", "dateien": {}}


def save_ledger(led):
    with open(LEDGER, "w", encoding="utf-8") as f:
        json.dump(led, f, indent=1, ensure_ascii=False, sort_keys=True)
        f.write("\n")


def sound_files():
    """Schlüssel -> Dateinamen aus P.soundFiles in Plan.luau"""
    src = open(PLAN, encoding="utf-8").read()
    m = re.search(r"P\.soundFiles=\{(.*?)\n\}", src, re.S)
    out = {}
    for k, v in re.findall(r"(\w+)=\{([^}]*)\}", m.group(1)):
        out[k] = re.findall(r'"([^"]+)"', v)
    return out


def jobs(which):
    out = []
    if "bilder" in which:
        for stem in LOOKS:
            p = os.path.join(MODEL, stem + ".png")
            out.append(("bild", p, "Image", "image/png", f"Klinik13 {stem}",
                        "Textur des Zombie-Modells, eigene Arbeit (Nachtschicht 4.0)."))
    if "modell" in which:
        out.append(("modell", os.path.join(MODEL, "zombie_patient.fbx"), "Model", "model/fbx", "Klinik13 ZombiePatient",
                    "Skinned-Mesh-Zombie, Basismesh MakeHuman (CC0), Rest eigene Arbeit."))
    if "audio" in which:
        sf = sound_files()
        seen = []
        for k in SOUND_PRIORITY + sorted(sf):
            for stem in sf.get(k, []):
                if stem not in seen:
                    seen.append(stem)
        for stem in seen:
            out.append(("audio", os.path.join(AUDIO, stem + ".ogg"), "Audio", "audio/ogg", f"Klinik13 {stem}",
                        "Synthetischer Klang, eigene Arbeit (klang/synth.py), Nachtschicht 4.0."))
    return out


def lua_list(ids):
    ids = [i for i in ids if i]
    if not ids:
        return "0"
    return str(ids[0]) if len(ids) == 1 else "{" + ",".join(map(str, ids)) + "}"


def write_plan(led):
    files = led["dateien"]

    def aid(rel, field="id"):
        e = files.get(rel)
        return int(e.get(field) or 0) if e else 0

    src = open(PLAN, encoding="utf-8").read()
    # Klänge
    sf = sound_files()
    m = re.search(r"P\.sounds=\{\n(.*?)\n\}", src, re.S)
    keys = re.findall(r"(\w+)=", m.group(1))
    lines, row = [], []
    for k in keys:
        ids = [aid(f"assets/audio/{s}.ogg") for s in sf.get(k, [])]
        row.append(f"{k}={lua_list(ids)}")
        if len(",".join(row)) > 100:
            lines.append(" " + ",".join(row) + ",")
            row = []
    if row:
        lines.append(" " + ",".join(row) + ",")
    src = src[:m.start(1)] + "\n".join(lines) + src[m.end(1):]
    # Modell
    rel = "assets/modelle/zombie-patient/"
    looks = []
    for part in LOOK_ORDER:
        ch = {c: aid(rel + s + ".png", "bild") for s, (p, c) in LOOKS.items() if p == part}
        extra = ",alpha=true" if part == "Haare" else ""
        looks.append(f" {part}={{" + ",".join(f"{c}={v}" for c, v in ch.items()) + extra + "},")
    block = ("P.zombieModel={\n model=" + str(aid(rel + "zombie_patient.fbx")) + ",\n looks={\n" +
             "\n".join(" " + l for l in looks) + "\n },\n}")
    src, n = re.subn(r"P\.zombieModel=\{\n.*?\n\}", lambda _: block, src, count=1, flags=re.S)
    if n != 1:
        raise Stop("P.zombieModel nicht in Plan.luau gefunden.")
    with open(PLAN, "w", encoding="utf-8") as f:
        f.write(src)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--nutzer", default=os.environ.get("ROBLOX_USER_ID", ""))
    ap.add_argument("--nur", default="bilder,modell,audio")
    ap.add_argument("--pruefen", action="store_true")
    ap.add_argument("--probe", action="store_true")
    ap.add_argument("--eintragen", action="store_true")
    a = ap.parse_args()
    which = set(a.nur.split(","))
    led = load_ledger()

    if a.eintragen:
        write_plan(led)
        print("Plan.luau neu geschrieben.")
        return
    todo = []
    for kind, path, typ, ctype, name, desc in jobs(which):
        rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
        e = led["dateien"].get(rel)
        if e and e.get("sha256") == sha(path) and e.get("id") and e.get("typ") == typ:
            continue
        todo.append((kind, path, rel, typ, ctype, name, desc))
    print(f"{len(todo)} Datei(en) hochzuladen, {len(led['dateien'])} schon im Protokoll.")
    if a.probe:
        for t in todo:
            print(f"  {t[3]:6} {t[2]}  ({os.path.getsize(t[1]) // 1024} KB)")
        return

    info = introspect()
    print(f"Schlüssel \"{info.get('name')}\": aktiv={info.get('enabled')}, läuft ab {info.get('expirationTimeUtc', '?')[:10]}, "
          f"Nutzer {info.get('authorizedUserId')}")
    for s in info.get("scopes", []):
        print(f"  Berechtigung {s.get('name')}: {', '.join(s.get('operations', []))}")
    if a.pruefen:
        return
    if not can_write(info):
        raise Stop("Dem Schlüssel fehlt die Berechtigung Assets → Write (asset:write). "
                   "Im Creator Dashboard unter Credentials beim Schlüssel ergänzen und speichern; "
                   "der Schlüssel selbst bleibt gleich.")
    user = a.nutzer or str(info.get("authorizedUserId") or "")
    if not user.isdigit():
        raise Stop("Roblox-Nutzer-ID fehlt (--nutzer oder ROBLOX_USER_ID).")

    audio_blocked = False
    fails = 0
    for kind, path, rel, typ, ctype, name, desc in todo:
        if kind == "audio" and audio_blocked:
            continue
        print(f"→ {rel}")
        try:
            aid, _ = upload(path, typ, name, desc, ctype, user)
        except HTTPFail as e:
            fails += 1
            print(f"   FEHLER {e}")
            low = e.text.lower()
            if e.code in (401, 403):
                save_ledger(led)
                write_plan(led)
                raise Stop("Zugriff verweigert. Berechtigung oder IP-Beschränkung des Schlüssels prüfen.")
            if kind == "audio" and ("quota" in low or "limit" in low or "exceed" in low):
                audio_blocked = True
                print("   Monatsgrenze für Audio erreicht: übrige Klänge später mit demselben Aufruf.")
            continue
        entry = {"id": aid, "typ": typ, "sha256": sha(path), "name": name,
                 "zeit": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}
        if kind == "bild":
            entry["bild"] = aid  # Typ Image: die ID ist direkt die Bild-ID
        print(f"   ID {aid}")
        led["dateien"][rel] = entry
        save_ledger(led)
    write_plan(led)
    print(f"Fertig. {fails} Fehler. IDs in assets/roblox-ids.json und roblox/Plan.luau.")


if __name__ == "__main__":
    try:
        main()
    except Stop as e:
        print("STOPP:", e)
        sys.exit(2)
