-- Alle Preise außer der optionalen Wiederbelebung sind erspielte Credits.
local P={}
P.product={name="Klinik 13 - Wiederbelebung",id=0}
P.rooms={
 {x=0,z=0,name="NOTAUFNAHME",color="4DEBDA"},
 {x=60,z=0,name="STATION B",color="FFB656"},
 {x=60,z=-60,name="OP 03",color="C893FF"},
 {x=0,z=-60,name="DIAGNOSTIK",color="65BCFF"},
}
P.doors={
 {a=1,b=2,x=30,z=0,yaw=-90,price=600},
 {a=1,b=4,x=0,z=-30,yaw=0,price=850},
 {a=2,b=3,x=60,z=-30,yaw=0,price=1200},
 {a=4,b=3,x=30,z=-60,yaw=-90,price=1200}
}
P.machines={
 {id="vital",name="Vitalplus",desc="180 maximale LP",color="FA677A",price=900,room=1,x=-26,z=-16,yaw=90},
 {id="storm",name="Sturmzelle",desc="Schnellere Impulse",color="FFD764",price=1100,room=2,x=86,z=1,yaw=-90},
 {id="sprint",name="Adrenalin",desc="Schneller laufen",color="4DEBDA",price=800,room=2,x=44,z=26,yaw=180},
 {id="frost",name="Schnellhand",desc="Doppelt so schnell nachladen",color="67CAFF",price=950,room=4,x=-26,z=-76,yaw=90},
 {id="heal",name="Transfusion",desc="+12 LP pro Abschuss",color="FF89CC",price=1650,room=3,x=86,z=-60,yaw=-90},
 {id="arc",name="Stromkarabiner",desc="Springt auf zwei Ziele über",color="78E6FF",price=1250,room=4,x=0,z=-86,yaw=0,gun=2},
 {id="nova",name="Nova-Flinte",desc="Flächenimpuls",color="FFB75C",price=1450,room=2,x=76,z=26,yaw=180,gun=3},
 {id="forge",name="Resonator",desc="Alle Waffen verstärken",color="D6A0FF",price=1600,room=3,x=60,z=-85,yaw=0},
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
 {x=73,z=-78,yaw=0,room=3},
 {x=13,z=-34,yaw=180,room=4}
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
function P.room(x,z) return if z< -30 then (if x>30 then 3 else 4) else (if x>30 then 2 else 1) end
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
-- Waffenskins. Mit pass>0 sind sie per Game Pass für Robux erhältlich,
-- sonst werden sie durch Spielen freigeschaltet. Die Pass-IDs auf roblox.com anlegen und hier eintragen.
P.skins={
 {id="std",name="Werkszustand"},
 {id="coal",name="Kohle",metal="0E0F10",poly="0B0B0C",steel="161718",mat="SmoothPlastic"},
 {id="rust",name="Rost",need={waves=5},metal="5A3220",poly="3A2418",steel="6A3A22",mat="CorrodedMetal"},
 {id="bone",name="Knochen",need={kills=100},metal="B8AD94",poly="9C9078",steel="8A8070",mat="SmoothPlastic"},
 {id="blood",name="Blutlack",pass=0,robux=99,metal="5A0808",poly="2A0404",steel="3A0606",mat="Glass"},
 {id="wood",name="Waldtarn",pass=0,robux=149,metal="3C4A2C",poly="59603C",steel="2A2A1E",mat="Fabric"},
 {id="digi",name="Nachtraster",pass=0,robux=149,metal="2E3A4C",poly="1E2632",steel="141A22",mat="DiamondPlate"},
 {id="gold",name="Gold",pass=0,robux=299,metal="C89A3A",poly="1A1612",steel="D8AA48",mat="Foil"},
}
P.startCredits=100
P.rewards={35,45,180}
P.headMultiplier=2.25
P.planks=4
P.stock=2
P.limit=4
function P.bonus(n) return n%5==0 and 250 or 60 end
-- Client and server evaluate the same skeletal pose. Small numeric codes hold the
-- board impact cycle (1..100) or the complete vault (101..255) in one byte.
function P.pose(id,kind,pos,yaw,tm,stage,attack)
 local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
 local fast,boss=kind==2,kind==3
 local k=if boss then 1.32 else 1
 local v=id%4
 local t=(tm%4096)*(if fast then 11.6 elseif boss then 5.2 else 6.4+v*.19)+id*.768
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
 local base=if fast then -.49 elseif boss then -.3 else -.28
 local bend=base-lunge*.31-vault*.59+slam*.29+.046*math.sin(2*t)
 if stage>0 then swing*=.16 end
 local height=k*(2.88+.102*math.abs(swing)-lunge*.09)+2.39*climb-.27*math.max(0,math.sin((u-.75)*math.pi*4))
 if u<.75 then height=k*(2.88+.102*math.abs(swing)-lunge*.09)+2.39*climb end
 local body=C(pos+V(0,height,0))*A(0,yaw,0)
 local torso=body*A(bend,.128*swing+.31*climb*tilt,.107*swing+(.074-.2*climb)*tilt)
 local head=torso*C(0,1.86*k,-.08*k)*A(-bend*.69+.079*math.cos(t)+jerk*.24,.09*swing-.19*jerk,tilt*(.174+.105*swing-.27*jerk))
 return torso,head,body,t,swing,vault,slam,u
end
return P
