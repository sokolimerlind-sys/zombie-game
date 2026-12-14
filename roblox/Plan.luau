-- Alle Preise außer der optionalen Wiederbelebung sind erspielte Credits.
local P={}
P.product={name="Klinik 13 - Wiederbelebung",id=0}
-- Räume im 60er-Raster. win: Seite mit Fenster, out: Seite mit den zwei Isolationsschächten
-- (dort steigen Infizierte ein). Seiten: "x-","x+","z-","z+". Seiten mit Tür ergeben sich aus P.doors,
-- alle übrigen Seiten werden geschlossene Wände. floor: Bodenart (Fliese oder Gitter).
P.rooms={
 {x=0,z=0,name="NOTAUFNAHME",color="4DEBDA",win="x-",out="z+"},
 {x=60,z=0,name="INTENSIV",color="FFB656",out="x+"},
 {x=60,z=-60,name="OP 03",color="C893FF",out="x+"},
 {x=0,z=-60,name="DIAGNOSTIK",color="65BCFF",out="z-"},
 {x=60,z=60,name="PATIENTENZIMMER",color="9FE08A",win="x+",out="x-"},
 {x=60,z=120,name="PAUSENRAUM",color="FFD38A",win="x+",out="x-"},
 {x=-60,z=-60,name="LEICHENHALLE",color="A8D8F0",out="z+"},
 {x=-60,z=-120,name="KELLER",color="E0A060",out="x-",floor="grate"},
 {x=60,z=-120,name="WARTUNGSGANG",color="F0E060",out="z-",floor="grate"},
 {x=120,z=-120,name="TREPPENHAUS",color="7CF0B0",win="z-",out="x+"},
}
P.doors={
 {a=1,b=2,x=30,z=0,yaw=-90,price=600},
 {a=1,b=4,x=0,z=-30,yaw=0,price=850},
 {a=2,b=3,x=60,z=-30,yaw=0,price=1200},
 {a=4,b=3,x=30,z=-60,yaw=-90,price=1200},
 {a=5,b=2,x=60,z=30,yaw=0,price=950},
 {a=6,b=5,x=60,z=90,yaw=0,price=1100},
 {a=7,b=4,x=-30,z=-60,yaw=-90,price=1300},
 {a=7,b=8,x=-60,z=-90,yaw=0,price=1500},
 {a=3,b=9,x=60,z=-90,yaw=0,price=1400},
 {a=9,b=10,x=90,z=-120,yaw=-90,price=1600},
}
P.machines={
 {id="vital",name="Vitalplus",desc="180 maximale LP",color="FA677A",price=900,room=1,x=-26,z=-16,yaw=90},
 {id="storm",name="Sturmzelle",desc="Schnellere Impulse",color="FFD764",price=1100,room=2,x=86,z=1,yaw=-90},
 {id="sprint",name="Adrenalin",desc="Schneller laufen",color="4DEBDA",price=800,room=2,x=44,z=26,yaw=180},
 {id="frost",name="Schnellhand",desc="Doppelt so schnell nachladen",color="67CAFF",price=950,room=4,x=-26,z=-76,yaw=90},
 {id="heal",name="Transfusion",desc="+12 LP pro Abschuss",color="FF89CC",price=1650,room=3,x=86,z=-60,yaw=-90},
 {id="arc",name="Stromkarabiner",desc="Springt auf zwei Ziele über",color="78E6FF",price=1250,room=4,x=0,z=-86,yaw=0,gun=2},
 {id="nova",name="Nova-Flinte",desc="Flächenimpuls",color="FFB75C",price=1450,room=2,x=76,z=26,yaw=180,gun=3},
 {id="forge",name="Resonator",desc="Alle Waffen verstärken",color="D6A0FF",price=1600,room=3,x=77,z=-86,yaw=0},
}
P.guns={
 {name="Pistole 13",damage=40,interval=.20,color="F8BC74",mag=12,reserve=96,reload=1.35},
 {name="Stromkarabiner",damage=47,interval=.26,color="62CEFF",mag=30,reserve=180,reload=2},
 {name="Nova-Flinte",damage=88,interval=.52,color="FFAE54",mag=6,reserve=48,reload=2.5},
 {name="MP Nebel",damage=31,interval=.087,color="63DBC6",mag=32,reserve=224,reload=1.8},
 {name="Gewehr Rabe",damage=73,interval=.18,color="FFC091",mag=20,reserve=160,reload=2.1},
 {name="Wächter",damage=114,interval=.29,color="DEABED",mag=25,reserve=150,reload=2.4},
 {name="Nachtruf",damage=98,interval=.215,color="F16B69",mag=10,reserve=90,reload=2.4},
}
P.boxCost=750
P.boxes={
 {x=14,z=-9,yaw=0,room=1},
 {x=-26,z=12,yaw=90,room=1},
 {x=34,z=-12,yaw=90,room=2},
 {x=46,z=-42,yaw=0,room=3},
 {x=13,z=-34,yaw=180,room=4},
 {x=74,z=134,yaw=180,room=6},
 {x=-74,z=-110,yaw=90,room=8},
 {x=60,z=-136,yaw=0,room=9},
}
-- 0 ist der Stoffbär. Gewichte in Prozent.
P.draws={{2,18},{3,18},{4,20},{5,15},{6,11},{7,6},{0,12}}
function P.draw(roll)
 for _,v in P.draws do
  roll-=v[2]
  if roll<=0 then return v[1] end
 end
 error("Ungültiges Los")
end
function P.relocate(old,available)
 local choices={}
 for i,spot in P.boxes do
  if i~=old and available[spot.room] then table.insert(choices,i) end
 end
 return choices[math.random(#choices)]
end
P.medals={{5,"Nachtdienst","64E8FF"},{10,"Oberarzt","D7A2FF"},{15,"Chefarzt","FFC35E"},{25,"Legende","FF7185"}}
function P.rank(wave)
 local n=0
 for i,v in P.medals do if wave>=v[1] then n=i end end
 return n
end
function P.wave(n,players)
 return 5+3*n+math.max(0,players-1)*(3+n),44+14*n+math.floor(n*n*.75),math.min(14,6+n*.34)
end
function P.price(level) return 1600+level*850 end
function P.power(level) return 1+level*.65+level*level*.045 end
-- Raum an einer Stelle: der nächstgelegene Raummittelpunkt (Raster 60)
function P.room(x,z)
 local best,dist=1,math.huge
 for i,r in P.rooms do
  local d=math.max(math.abs(x-r.x),math.abs(z-r.z))
  if d<dist-1e-6 then best=i dist=d end
 end
 return best
end
-- Bis zu vier Spieler pro Server
P.maxPlayers=4
-- Power-ups, die Infizierte fallen lassen. Wirkung für das ganze Team.
P.drops={
 {id="ammo",name="Volle Munition",color="6CFF8A",icon="▮▮▮"},
 {id="boards",name="Bretterwerk",color="FFB84A",icon="╳"},
 {id="kill",name="Todesstoß",color="FF4A3A",icon="☠"},
 {id="double",name="Doppelsold",color="FFD24A",icon="2×"},
 {id="purge",name="Säuberung",color="BFEFFF",icon="✸"},
}
P.dropChance=.035
P.dropLimit=4
P.boostTime=20
-- Messer
P.knife={damage=150,range=6.2,cooldown=.6}
-- Waffenskins kosten Robux (Game Pass). Nur der Werkszustand ist gratis.
-- Die Pass-IDs auf roblox.com anlegen und hier bei pass eintragen (statt 0).
P.skins={
 {id="std",name="Werkszustand"},
 {id="coal",name="Kohle",pass=0,robux=49,metal="0E0F10",poly="0B0B0C",steel="161718",mat="SmoothPlastic"},
 {id="rust",name="Rost",pass=0,robux=79,metal="5A3220",poly="3A2418",steel="6A3A22",mat="CorrodedMetal"},
 {id="bone",name="Knochen",pass=0,robux=99,metal="B8AD94",poly="9C9078",steel="8A8070",mat="SmoothPlastic"},
 {id="blood",name="Blutlack",pass=0,robux=129,metal="5A0808",poly="2A0404",steel="3A0606",mat="Glass"},
 {id="wood",name="Waldtarn",pass=0,robux=149,metal="3C4A2C",poly="59603C",steel="2A2A1E",mat="Fabric"},
 {id="digi",name="Nachtraster",pass=0,robux=149,metal="2E3A4C",poly="1E2632",steel="141A22",mat="DiamondPlate"},
 {id="gold",name="Gold",pass=0,robux=299,metal="C89A3A",poly="1A1612",steel="D8AA48",mat="Foil"},
}
-- Grafikstufen. ULTRA = alles, was Roblox hergibt; LOW für schwache Geräte.
-- shadows: welche Deckenlampen Schatten werfen ("all", "main", "none")
P.quality={
 {id="LOW",name="Niedrig",shadows="none",torchShadows=false,dust=0,beams=false,dof=false,bloom=.12,blood=.35,pools=8,debris=3,ragdoll=4,lod=16,meshes=0,meshRange=0,curtains=false,lightning=.6,fire=.4},
 {id="MEDIUM",name="Mittel",shadows="main",torchShadows=true,dust=.4,beams=false,dof=false,bloom=.18,blood=.6,pools=16,debris=5,ragdoll=6,lod=25,meshes=6,meshRange=70,curtains=true,lightning=.8,fire=.7},
 {id="HIGH",name="Hoch",shadows="main",torchShadows=true,dust=.8,beams=true,dof=true,bloom=.22,blood=1,pools=24,debris=8,ragdoll=9,lod=34,meshes=12,meshRange=120,curtains=true,lightning=1,fire=1},
 {id="ULTRA",name="Ultra",shadows="all",torchShadows=true,dust=1,beams=true,dof=true,bloom=.26,blood=1.3,pools=34,debris=12,ragdoll=14,lod=48,meshes=20,meshRange=170,curtains=true,lightning=1,fire=1.25},
}
-- Lizenzierte Audiodateien aus dem Roblox Creator Store. 0 = nicht eingerichtet,
-- dann nutzt das Spiel eingebaute Ersatzklänge. IDs bitte selbst eintragen, keine erfundenen.
-- Eine Zahl oder eine Liste {id,id,...} für Varianten (zufällige Auswahl).
P.sounds={
 rain=140481977560016,thunder={109804558199023,121272371228080},heartbeat=77679119073731,drip=101083084491246,
 hum=82706061452080,vent=115667303893242,whisper=0,doorCreak=101856914157682,monitor=108852993002286,flicker=112871118894376,
 board=132858701715081,stinger=132119962597255,zombieMoan={97938075081144,117291817581838,137332635868289,78439287335840},
 zombieGrowl={94836316984724,76624380565953,129740284485229},zombieScream=119490149643886,runnerScream={131771175409346,119490149643886},
 crawlerGurgle={104942199866563,93217665953120},bossRoar=96541521266731,zombieDrag={78584536917075,73073516981269,132512494321071},
 stepTile={84764629430776,120588792658576,123933720226851,103347309236882},stepMetal={89300411065882,82102822257632,122994337895233},
 stepWater={109142605498647,120370464109344,131016911487906},musicCalm=118161937971818,musicTension=110545340460698,
 musicFight=70509680109022,musicBoss=87807178568691,
}
-- Welche eigene Datei (assets/audio/*.ogg, klang/synth.py) zu welchem Schlüssel gehört.
-- Das Hochlade-Werkzeug trägt die erhaltenen IDs oben ein.
P.soundFiles={
 rain={"amb_regen"},hum={"amb_brummen"},vent={"amb_lueftung"},thunder={"donner_1","donner_2"},drip={"tropfen"},
 heartbeat={"herzschlag"},monitor={"monitor"},doorCreak={"tuer_knarren"},flicker={"flackern"},board={"barrikade_brett"},stinger={"stinger_schreck"},
 zombieMoan={"zombie_stoehnen_1","zombie_stoehnen_2","zombie_stoehnen_3","zombie_stoehnen_4"},
 zombieGrowl={"zombie_knurren_1","zombie_knurren_2","zombie_knurren_3"},zombieScream={"hetzer_schrei_2"},
 runnerScream={"hetzer_schrei_1","hetzer_schrei_2"},crawlerGurgle={"kriecher_gurgeln_1","kriecher_gurgeln_2"},bossRoar={"pfoertner_bruellen"},
 zombieDrag={"schritt_schleifen_1","schritt_schleifen_2","schritt_schleifen_3"},
 stepTile={"schritt_fliese_1","schritt_fliese_2","schritt_fliese_3","schritt_fliese_4"},
 stepMetal={"schritt_metall_1","schritt_metall_2","schritt_metall_3"},stepWater={"schritt_wasser_1","schritt_wasser_2","schritt_wasser_3"},
 musicCalm={"musik_ruhe"},musicTension={"musik_spannung"},musicFight={"musik_kampf"},musicBoss={"musik_boss"},
}
-- Hochgeladenes Skinned-Mesh-Modell (assets/modelle/zombie-patient). Trägt roblox/hochladen.py ein.
-- model: Modell-ID für InsertService; looks: Bild-IDs der Oberflächen je Teil. 0 = nicht hochgeladen.
P.zombieModel={
 model=135856164288504,
 looks={
  Koerper={color=136537960621899,normal=72209045082493,rough=131504688136057},
  Hemd={color=126965661888381,normal=79814379029866,rough=110468875982817},
  Hose={color=94496009616012,normal=128594954208448,rough=78733328205793},
  Haare={color=128348473224421,alpha=true},
 },
}
-- Spukereignisse: selten, zufällig, nie zweimal hintereinander gleich. Gewicht pro Art.
P.spook={
 {id="blackout",weight=2},{id="flicker",weight=4},{id="shadow",weight=3},{id="monitor",weight=3},
 {id="noise",weight=5},{id="gate",weight=3},{id="wheelchair",weight=2},{id="silhouette",weight=2},
}
P.spookGap={38,95}
P.startCredits=100
-- Belohnung je Art: Patient, Hetzer, Koloss, Kriecher
P.rewards={35,45,180,40}
P.headMultiplier=2.25
P.planks=4
P.stock=2
P.limit=4
function P.bonus(n) return n%5==0 and 250 or 60 end
-- Client and server evaluate the same skeletal pose. Small numeric codes hold the
-- board impact cycle (1..100) or the complete vault (101..255) in one byte.
-- gait (optional): Schrittphase aus der zurückgelegten Strecke (Client), damit die Füße nicht rutschen.
-- kind 4 = Kriecher: Rumpf fast waagrecht, Beine schleifen hinterher.
function P.pose(id,kind,pos,yaw,tm,stage,attack,gait)
 local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
 local fast,boss=kind==2,kind==3
 local k=if boss then 1.32 else 1
 local v=id%4
 local crawl=kind==4
 local t=if gait then gait+id*.768 else (tm%4096)*(if fast then 11.6 elseif boss then 5.2 elseif crawl then 4.1 else 6.4+v*.19)+id*.768
 local wave=math.sin(t+.26*math.sin(t*.51))
 local jerk=math.max(0,math.sin(t*.54))^14
 local swing=wave
 local tilt=(v%2==0 and 1 or -1)
 local bash=stage>0 and stage<=100
 local u=math.clamp((stage-101)/154,0,1)
 local climb=math.sin(math.pi*u)^2
 local vault=math.sin(math.pi*u)
 local slam=if bash then math.sin(math.pi*stage/100)^2 else 0
 local lunge=attack or 0
 local base=if fast then -.49 elseif boss then -.3 elseif crawl then -1.38 else -.28
 local bend=base-lunge*.31-vault*.59+slam*.29+.046*math.sin(2*t)
 if stage>0 then swing*=.16 end
 local height=k*(2.88+.102*math.abs(swing)-lunge*.09)+2.39*climb-.27*math.max(0,math.sin((u-.75)*math.pi*4))
 if u<.75 then height=k*(2.88+.102*math.abs(swing)-lunge*.09)+2.39*climb end
 if crawl then height=1.2+.08*math.abs(swing)+2.39*climb end
 local body=C(pos+V(0,height,0))*A(0,yaw,0)
 local torso=body*A(bend,.128*swing+.31*climb*tilt,.107*swing+(.074-.2*climb)*tilt)
 local head=torso*C(0,1.86*k,-.08*k)*A(-bend*.69+.079*math.cos(t)+jerk*.24,.09*swing-.19*jerk,tilt*(.174+.105*swing-.27*jerk))
 return torso,head,body,t,swing,vault,slam,u
end
return P
