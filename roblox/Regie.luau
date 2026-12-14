-- Regie: Grafikstufen, Gewitter, Spukereignisse und Vorhänge (THE BLACKOUT)
-- Reine Funktionen (rng, pick, gap, tier, scan, apply) laufen auf Server und Client.
-- start/step/spook nur im Client.
local Rep=game:GetService("ReplicatedStorage")
local P=require(Rep.Plan)
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local R={}

-- Eigener Zufall (LCG), damit Server-Entscheidungen reproduzierbar testbar sind
function R.rng(seed)
 local x=math.floor(math.abs(seed or 1))%2147483647
 if x==0 then x=1 end
 return function()
  x=(x*48271)%2147483647
  return x/2147483647
 end
end
-- Gewichtete Auswahl, nie zweimal hintereinander dasselbe Ereignis
function R.pick(roll,last)
 local sum=0
 for _,e in P.spook do if e.id~=last then sum+=e.weight end end
 local x=roll*sum
 for _,e in P.spook do
  if e.id~=last then
   x-=e.weight
   if x<0 then return e.id end
  end
 end
 for i=#P.spook,1,-1 do if P.spook[i].id~=last then return P.spook[i].id end end
 return P.spook[1].id
end
function R.gap(roll) return P.spookGap[1]+roll*(P.spookGap[2]-P.spookGap[1]) end
function R.tier(id)
 for i,q in P.quality do if q.id==id then return q,i end end
 return P.quality[3],3
end
-- Standard je Gerät: Telefon/Tablet MEDIUM, sonst HIGH. ULTRA nur von Hand.
function R.default(touch) return if touch then "MEDIUM" else "HIGH" end

-- Sammelt alles, was die Grafikstufe beeinflusst
function R.scan(map,lighting)
 local w={lamps={},dust={},beams={},curtains={},displays={},chairs={},storm={},rooms={},fires={},flames={},lighting=lighting}
 local stations=map:FindFirstChild("Stationen")
 for i,room in P.rooms do
  local m=stations and stations:FindFirstChild(room.name)
  w.rooms[i]={model=m,lamps={},displays={},chairs={}}
 end
 local function roomOf(o)
  for i,r in w.rooms do if r.model and o:IsDescendantOf(r.model) then return i end end
  return nil
 end
 w.puddles={}
 for _,o in map:GetDescendants() do
  local c=o.ClassName
  if o.Name=="Pfütze" and o:IsA("BasePart") then
   local q=o.CFrame.Position
   table.insert(w.puddles,{Vector3.new(q.X,0,q.Z),math.max(o.Size.Y,o.Size.Z)/2+.4})
  end
  if (c=="SurfaceLight" or c=="SpotLight" or c=="PointLight") and o:GetAttribute("Rang") then
   local entry={light=o,rank=o:GetAttribute("Rang"),base=o.Brightness,part=o.Parent}
   if o:GetAttribute("Feuer") then table.insert(w.flames,{light=o,base=o.Brightness,seed=#w.flames*2.31}) end
   table.insert(w.lamps,entry)
   local i=roomOf(o) if i then table.insert(w.rooms[i].lamps,entry) end
  elseif c=="ParticleEmitter" and o.Parent and o.Parent.Name=="Staub" then
   table.insert(w.dust,{emitter=o,rate=o.Rate})
  elseif c=="Beam" and o.Name=="Lichtkegel" then
   table.insert(w.beams,o)
  elseif c=="Part" and o.Name=="Vorhang" then
   table.insert(w.curtains,{part=o,base=o.CFrame,seed=#w.curtains*1.37})
  elseif c=="Part" and o.Name=="Display" then
   table.insert(w.displays,o)
   local i=roomOf(o) if i then table.insert(w.rooms[i].displays,o) end
  elseif c=="Model" and o.Name=="Rollstuhl" then
   table.insert(w.chairs,o)
   local i=roomOf(o) if i then table.insert(w.rooms[i].chairs,o) end
  elseif c=="PointLight" and o.Name=="Blitz" then
   table.insert(w.storm,o)
  elseif c=="ParticleEmitter" and o.Parent and o.Parent.Name=="Brandherd" then
   table.insert(w.fires,{emitter=o,rate=o.Rate})
  end
 end
 if lighting then
  w.bloom=lighting:FindFirstChildOfClass("BloomEffect")
  w.dof=lighting:FindFirstChildOfClass("DepthOfFieldEffect")
 end
 return w
end
-- Wendet eine Grafikstufe an. Gibt die Zahl schattenwerfender Lampen zurück.
function R.apply(w,id)
 local q=R.tier(id)
 local shadows=0
 for _,e in w.lamps do
  local on=q.shadows=="all" or (q.shadows=="main" and e.rank==1)
  e.light.Shadows=on
  if on then shadows+=1 end
 end
 for _,e in w.dust do
  e.emitter.Rate=e.rate*q.dust
  e.emitter.Enabled=q.dust>0
 end
 for _,e in w.fires do e.emitter.Rate=e.rate*(q.fire or 1) end
 for _,b in w.beams do b.Enabled=q.beams end
 if w.dof then w.dof.Enabled=q.dof end
 if w.bloom then w.bloom.Intensity=q.bloom end
 w.tier=q
 return shadows
end

-- ===== Client =====
local state=nil
local function now() return workspace:GetServerTimeNow() end
local FALLBACK={
 thunder={"impact_explosion_03.mp3",.22,.32},heartbeat={"action_jump_land.mp3",.5,.42},
 monitor={"electronicpingshort.wav",.25,.78},whisper={"swoosh.wav",.16,.36},
 doorCreak={"clickfast.wav",.3,.42},drip={"action_jump_land.mp3",.08,2.4},
 zombieScream={"ouch.ogg",.3,.4},hum={"action_falling.mp3",.05,.3},
 zombieMoan={"ouch.ogg",.19,.5},zombieGrowl={"ouch.ogg",.22,.44},runnerScream={"ouch.ogg",.26,.62},
 crawlerGurgle={"ouch.ogg",.16,.36},bossRoar={"ouch.ogg",.34,.3},
}
-- ===== Mischpult: Gruppen mit eigenen Reglern =====
R.GROUPS={{"Master","Gesamt"},{"Musik","Musik"},{"Ambiente","Umgebung"},{"Gegner","Gegner"},{"Stimmen","Stimmen"},{"Effekte","Effekte"},{"Oberflaeche","Menü"}}
local KEYGROUP={rain="Ambiente",hum="Ambiente",vent="Ambiente",thunder="Ambiente",drip="Ambiente",
 musicCalm="Musik",musicTension="Musik",musicFight="Musik",musicBoss="Musik",stinger="Musik",
 zombieMoan="Gegner",zombieGrowl="Gegner",zombieScream="Gegner",runnerScream="Gegner",crawlerGurgle="Gegner",bossRoar="Gegner",zombieDrag="Gegner",
 whisper="Stimmen",
 heartbeat="Effekte",monitor="Effekte",doorCreak="Effekte",flicker="Effekte",board="Effekte",stepTile="Effekte",stepMetal="Effekte",stepWater="Effekte"}
-- Lautstärke der eigenen Klänge (assets/audio), wenn IDs eingetragen sind
local REALVOL={rain=.4,hum=.25,vent=.3,thunder=.8,drip=.35,musicCalm=.5,musicTension=.5,musicFight=.5,musicBoss=.55,stinger=.7,
 zombieMoan=.8,zombieGrowl=.9,zombieScream=.9,runnerScream=.9,crawlerGurgle=.8,bossRoar=1,zombieDrag=.4,whisper=.5,
 heartbeat=.6,monitor=.4,doorCreak=.6,flicker=.45,board=.7,stepTile=.35,stepMetal=.4,stepWater=.4}
-- Hall je Raum (Enum.ReverbType); außerhalb: Flur
local ROOMREV={NOTAUFNAHME="StoneRoom",INTENSIV="Room",["OP 03"]="Bathroom",DIAGNOSTIK="Room",
 PATIENTENZIMMER="LivingRoom",PAUSENRAUM="Room",LEICHENHALLE="Bathroom",KELLER="Cave",WARTUNGSGANG="SewerPipe",TREPPENHAUS="ConcertHall"}
function R.mixer()
 if R.groups then return R.groups end
 local ok,g=pcall(function()
  local ss=game:GetService("SoundService")
  local master=ss:FindFirstChild("Master") or Instance.new("SoundGroup")
  master.Name="Master" master.Parent=ss
  local g={Master=master}
  for _,n in R.GROUPS do
   if n[1]~="Master" then
    local x=master:FindFirstChild(n[1]) or Instance.new("SoundGroup")
    x.Name=n[1] x.Parent=master g[n[1]]=x
   end
  end
  return g
 end)
 if ok then R.groups=g return g end
 return nil
end
function R.group(name) local g=R.mixer() return g and g[name] end
function R.setVolume(name,v) local x=R.group(name) if x then x.Volume=v end end
-- ID aus P.sounds: Zahl oder Liste von Zahlen (Varianten)
local function pickId(id)
 if type(id)=="table" then
  if #id==0 then return nil end
  return id[math.random(#id)]
 end
 return id
end
R.pickId=pickId
-- Spielt einen Klang: lizenzierte ID aus P.sounds, sonst eingebauter Ersatzklang.
-- Mit pos räumlich (3D) an einem Punkt in der Welt.
function R.play(key,volume,speed,pos,follow)
 local id=pickId(P.sounds[key])
 local f=FALLBACK[key]
 local real=id and id>0
 local src=if real then "rbxassetid://"..id elseif f then "rbxasset://sounds/"..f[1] else nil
 if not src then return nil end
 if real then
  -- Aufrufer stimmen Lautstärke/Tempo auf die Ersatzklänge ab: für echte Klänge nur das Verhältnis übernehmen
  local rel=if volume and f then math.clamp(volume/f[2],.3,2) else 1
  volume=(REALVOL[key] or .5)*rel
  speed=.94+math.random()*.12
 end
 local parent
 if pos then
  parent=Instance.new("Attachment")
  parent.Name="Klangpunkt"
  parent.WorldPosition=pos
  parent.Parent=workspace.Terrain
 else
  parent=state and state.ui or workspace
 end
 local s=Instance.new("Sound")
 s.SoundId=src
 s.Volume=(volume or (f and f[2]) or .3)
 s.PlaybackSpeed=(speed or (f and f[3]) or 1)
 s.RollOffMinDistance=8 s.RollOffMaxDistance=90
 s.RollOffMode=Enum.RollOffMode.InverseTapered
 local g=R.group(KEYGROUP[key] or "Effekte")
 if g then s.SoundGroup=g end
 s.Parent=parent
 s:Play()
 if pos and state then
  -- Verdeckung: Equalizer, den R.step je nach Sichtlinie absenkt
  local eq=Instance.new("EqualizerSoundEffect")
  eq.HighGain=0 eq.MidGain=0 eq.LowGain=0 eq.Parent=s
  table.insert(state.spatial,{sound=s,eq=eq,att=parent,pos=pos,follow=follow,block=0,die=os.clock()+8})
 end
 local junk=if pos then parent else s
 task.delay(8,function() junk:Destroy() end)
 return s
end

function R.start(opts)
 local w=R.scan(opts.map,opts.lighting)
 state={w=w,ui=opts.ui,nightfall=opts.nightfall,flash=opts.flash or 1,events={},nextStorm=now()+6,
  ambient=opts.lighting.OutdoorAmbient,figures={},rng=R.rng(os.clock()*1000)}
 R.apply(w,opts.tier or "HIGH")
 -- Dauerschleifen nur mit eingetragenen, lizenzierten IDs: Regen, Brummen, Musik je Lage
 state.loops={}
 state.spatial={} state.danger=0 state.mood="calm" state.voices=0 state.stride=0
 state.map=opts.map
 R.mixer()
 for _,key in {"rain","hum","vent","musicCalm","musicTension","musicFight","musicBoss"} do
  local id=pickId(P.sounds[key])
  if id and id>0 then
   local s=Instance.new("Sound")
   s.Name=key s.SoundId="rbxassetid://"..id s.Looped=true s.Volume=0
   local g=R.group(KEYGROUP[key])
   if g then s.SoundGroup=g end
   s.Parent=opts.ui
   s:Play()
   state.loops[key]={sound=s,goal=if key=="rain" then .32 elseif key=="hum" then .12 elseif key=="vent" then .18 else 0,max=if key=="rain" or key=="hum" or key=="vent" then 1 else .45}
  end
 end
 return w
end
-- Musiklage: "calm" (Lobby/Pause), "fight" (Welle), "boss" (Koloss-Welle), nil = still
-- Dynamische Musik: im Kampf blendet die Spannung je nach Nähe der Gegner in den Kampf-Loop über
function R.mood(kind)
 if not state then return end
 state.mood=kind
 local d=state.danger or 0
 for key,l in state.loops do
  if key=="musicCalm" then l.goal=if kind=="calm" then .35 else 0
  elseif key=="musicTension" then l.goal=if kind=="fight" then .32*(1-d)+.05 elseif kind=="boss" then .08 else 0
  elseif key=="musicFight" then l.goal=if kind=="fight" then .34*d else 0
  elseif key=="musicBoss" then l.goal=if kind=="boss" then .4 else 0 end
 end
end
-- Nähe des nächsten Gegners in Studs (für Musik und Herzschlag)
function R.danger(closest)
 if not state then return end
 local want=math.clamp((32-closest)/22,0,1)
 state.danger+=(want-state.danger)*(if want>state.danger then .2 else .02)
end
-- Gegnerstimme an einer Figur, folgt ihr. kind: 1 Normal, 2 Hetzer, 3 Pförtner, 4 Kriecher
local VOICE={[1]="zombieMoan",[2]="runnerScream",[3]="bossRoar",[4]="crawlerGurgle"}
function R.voice(kind,attacking,follow)
 if not state or state.voices>=6 then return nil end
 local key=if attacking and kind~=3 then "zombieGrowl" else VOICE[kind] or "zombieMoan"
 local p=follow()
 local s=R.play(key,nil,nil,p+V(0,if kind==4 then 1 else 4.6,0),function() return follow()+V(0,if kind==4 then 1 else 4.6,0) end)
 if s then
  state.voices+=1
  local done=false
  local function free() if not done then done=true state.voices-=1 end end
  s.Ended:Connect(free)
  task.delay(7,free)
 end
 return s
end
function R.setTier(id) if state then R.apply(state.w,id) end end
function R.setFlash(f) if state then state.flash=f end end

-- Schemenhafte Gestalt aus wenigen dunklen Teilen
local function figure(cf)
 local m=Instance.new("Model")
 m.Name="Schemen"
 local function part(size,off)
  local p=Instance.new("Part")
  p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CastShadow=true
  p.Size=size p.Color=Color3.fromHex("07080A") p.Material=Enum.Material.SmoothPlastic
  p.Shape=Enum.PartType.Ball p.CFrame=cf*off p.Parent=m
  return p
 end
 part(V(1.2,1.5,1.1),C(0,5.2,0))
 part(V(2,3,1.1),C(0,3.4,0)*A(.12,0,0))
 part(V(.5,2.8,.5),C(-1.1,3.1,-.4)*A(.5,0,.1))
 part(V(.5,2.8,.5),C(1.1,3.1,-.3)*A(.6,0,-.1))
 part(V(.7,3.2,.7),C(-.45,1.3,0))
 part(V(.7,3.2,.7),C(.45,1.3,0))
 m.Parent=workspace
 return m
end
local function moveModel(e,cf)
 if not e.offsets then
  e.offsets={}
  for _,p in e.model:GetChildren() do table.insert(e.offsets,{p,e.root:Inverse()*p.CFrame}) end
 end
 for _,o in e.offsets do o[1].CFrame=cf*o[2] end
end

-- Spukereignis starten. room: Raumnummer, seed: Zufallswert vom Server
function R.spook(kind,room,seed)
 if not state then return end
 local w=state.w
 local roll=R.rng(seed or 7)
 local r=P.rooms[room] or P.rooms[1]
 local center=V(r.x,0,r.z)
 local t=now()
 local slot=w.rooms[room] or w.rooms[1]
 if kind=="blackout" then
  if state.nightfall then state.nightfall() end
  R.play("hum",.12,.22)
  task.delay(.4,function() R.play("zombieScream",.12,.3,center+V(roll()*40-20,3,roll()*40-20)) end)
 elseif kind=="flicker" then
  table.insert(state.events,{kind="flicker",lamps=slot.lamps,ends=t+1.4+roll()*1.2,seed=seed})
  R.play("doorCreak",.18,1.6)
 elseif kind=="shadow" then
  local side=if roll()<.5 then -1 else 1
  local z=center.Z+side*26
  local from,to=V(center.X-25,0,z),V(center.X+25,0,z)
  if roll()<.5 then from,to=to,from end
  local cf=CFrame.lookAt(from,to)
  table.insert(state.events,{kind="shadow",model=figure(cf),root=cf,from=from,to=to,start=t,ends=t+1.6})
  R.play("whisper",.2,.3,from+V(0,4,0))
 elseif kind=="silhouette" then
  if #w.storm==0 then return end
  local light=w.storm[1+math.floor(roll()*#w.storm)]
  local sky=light.Parent.CFrame.Position
  local at=V(sky.X,0,sky.Z)
  local cf=CFrame.lookAt(at,center)
  table.insert(state.events,{kind="silhouette",model=figure(cf),ends=t+2.4})
  R.flash(1,light)
  R.play("stinger",.5)
 elseif kind=="monitor" then
  local list=if #slot.displays>0 then slot.displays else w.displays
  for i,d in list do
   local old=d.Color
   d.Color=Color3.fromHex("46F0D2") d.Material=Enum.Material.Neon
   task.delay(1.8+i*.2,function() d.Color=old d.Material=Enum.Material.SmoothPlastic end)
   if i<=2 then
    for n=0,2 do task.delay(n*.32,function() R.play("monitor",.3,.78,d.CFrame.Position) end) end
   end
  end
 elseif kind=="noise" then
  local pos=center+V(roll()*50-25,2,roll()*50-25)
  R.play("thunder",.32,1.6+roll(),pos)
  task.delay(.25,function() R.play("drip",.25,.9,pos) end)
 elseif kind=="gate" then
  local map=workspace:FindFirstChild("Klinik13")
  local gates=map and map:FindFirstChild("Schleusen")
  local list=gates and gates:GetChildren() or {}
  if #list>0 then
   local g=list[1+math.floor(roll()*#list)]
   local pos=g:GetPivot().Position
   for n=0,4 do task.delay(n*.11,function() R.play("doorCreak",.35,.36+n*.03,pos) end) end
  end
 elseif kind=="wheelchair" then
  local list=if #slot.chairs>0 then slot.chairs else w.chairs
  if #list==0 then return end
  local m=list[1+math.floor(roll()*#list)]
  local from=m:GetPivot()
  table.insert(state.events,{kind="roll",model=m,from=from,to=from*C(0,0,-3.4)*A(0,.35,0),start=t,ends=t+2.6})
  R.play("doorCreak",.2,.62,from.Position)
 end
end

-- Blitz: Licht draußen an den Fenstern, dann verzögerter Donner
function R.flash(power,only)
 if not state then return end
 local f=state.flash*(state.w.tier and state.w.tier.lightning or 1)*power
 local t=now()
 table.insert(state.events,{kind="flash",start=t,ends=t+.55,power=f,only=only})
 local delay=.5+state.rng()*2.2
 task.delay(delay,function() R.play("thunder",.18+.2*power,.26+state.rng()*.1) end)
end

-- Pro Frame aufrufen
function R.step(t,dt,cam)
 if not state then return end
 local w=state.w
 -- Gewitter
 if t>state.nextStorm then
  state.nextStorm=t+14+state.rng()*32
  R.flash(.5+state.rng()*.5)
 end
 local glow=0
 for i=#state.events,1,-1 do
  local e=state.events[i]
  local done=t>e.ends
  if e.kind=="flash" then
   local x=(t-e.start)/(e.ends-e.start)
   local pulse=if x<.12 then 1 elseif x<.22 then .2 elseif x<.34 then .85 else math.max(0,1-(x-.34)/.66)
   glow=math.max(glow,pulse*e.power)
  elseif e.kind=="flicker" then
   for n,q in e.lamps do
    q.light.Brightness=if done then q.base elseif math.sin(t*37+n*1.9+e.seed)>.15 then q.base else q.base*.05
   end
  elseif e.kind=="shadow" then
   local x=math.clamp((t-e.start)/(e.ends-e.start),0,1)
   local pos=e.from:Lerp(e.to,x)
   moveModel(e,CFrame.lookAt(pos,e.to+(e.to-e.from).Unit)*C(0,.15*math.abs(math.sin(x*18)),0))
   if done then e.model:Destroy() end
  elseif e.kind=="silhouette" then
   if done then e.model:Destroy() end
  elseif e.kind=="roll" then
   local x=math.clamp((t-e.start)/(e.ends-e.start),0,1)
   local s=x*x*(3-2*x)
   e.model:PivotTo(e.from:Lerp(e.to,s))
  end
  if done then table.remove(state.events,i) end
 end
 for _,l in w.storm do l.Brightness=glow*9 end
 -- Feuer flackert unruhig
 for _,f in w.flames do f.light.Brightness=f.base*(.72+.38*math.noise(t*6.3,f.seed)+.12*math.sin(t*23+f.seed)) end
 for _,l in state.loops do l.sound.Volume+=(math.min(l.goal,l.max)-l.sound.Volume)*(1-math.exp(-dt*1.5)) end
 if state.w.lighting then
  local a=state.ambient
  state.w.lighting.OutdoorAmbient=a:Lerp(Color3.fromHex("9FB4D6"),math.clamp(glow*.7,0,1))
 end
 R.listen(dt,cam)
 -- Vorhänge wehen im Luftzug der kaputten Fenster
 if w.tier and w.tier.curtains then
  for _,c in w.curtains do
   local sway=.06*math.sin(t*.9+c.seed)+.035*math.sin(t*2.3+c.seed*2.7)
   c.part.CFrame=c.base*C(0,5,0)*A(sway,0,.02*math.sin(t*1.3+c.seed))*C(0,-5,0)
  end
 end
end

-- Raumklang: Verdeckung, mitlaufende Quellen, Hall je Raum, Schritte je Untergrund
local rayParams=nil
function R.listen(dt,cam)
 if not state or not cam then return end
 local eye=cam.CFrame.Position
 if not rayParams and state.map then
  pcall(function()
   local rp=RaycastParams.new()
   rp.FilterType=Enum.RaycastFilterType.Include
   rp.FilterDescendantsInstances={state.map}
   rayParams=rp
  end)
 end
 for i=#state.spatial,1,-1 do
  local e=state.spatial[i]
  local playing=true
  pcall(function() playing=e.sound.IsPlaying end)
  if not e.sound.Parent or not playing or os.clock()>e.die then
   table.remove(state.spatial,i)
  else
   if e.follow then
    local ok,p=pcall(e.follow)
    if ok and p then e.pos=p e.att.WorldPosition=p end
   end
   local blocked=0
   if rayParams then
    local dir=e.pos-eye
    local ok,hit=pcall(function() return workspace:Raycast(eye,dir,rayParams) end)
    if ok and hit and (hit.Position-e.pos).Magnitude>1.5 then blocked=1 end
   end
   e.block+=(blocked-e.block)*(1-math.exp(-dt*8))
   e.eq.HighGain=-26*e.block e.eq.MidGain=-9*e.block
  end
 end
 -- Hall nach Raum der Kamera
 local rev="StoneCorridor"
 for _,r in P.rooms do
  if math.abs(eye.X-r.x)<21 and math.abs(eye.Z-r.z)<21 then rev=ROOMREV[r.name] or "Room" end
 end
 if rev~=state.reverb then
  state.reverb=rev
  pcall(function() game:GetService("SoundService").AmbientReverb=Enum.ReverbType[rev] end)
 end
 R.footsteps(dt)
end
-- Eigene Schritte je Untergrund (nur wenn Schritt-IDs eingetragen sind; sonst Roblox-Standard)
function R.footsteps(dt)
 local tile=pickId(P.sounds.stepTile)
 if not tile or tile==0 then return end
 local ok,char=pcall(function() return game:GetService("Players").LocalPlayer.Character end)
 if not ok or typeof(char)~="Instance" then return end
 local hum=char:FindFirstChildOfClass("Humanoid")
 local root=char:FindFirstChild("HumanoidRootPart")
 if not hum or not root then return end
 local run=root:FindFirstChild("Running")
 if run and run:IsA("Sound") then run.Volume=0 end
 if hum.FloorMaterial==Enum.Material.Air then return end
 local v=root.AssemblyLinearVelocity
 local speed=Vector3.new(v.X,0,v.Z).Magnitude
 state.stride+=speed*dt
 if state.stride<2.5 then return end
 state.stride=0
 local m=hum.FloorMaterial
 local key="stepTile"
 if m==Enum.Material.Metal or m==Enum.Material.DiamondPlate or m==Enum.Material.CorrodedMetal then key="stepMetal" end
 for _,p in state.w.puddles or {} do
  if (Vector3.new(root.Position.X,0,root.Position.Z)-p[1]).Magnitude<p[2] then key="stepWater" break end
 end
 R.play(key,nil,nil,root.Position-Vector3.new(0,2.6,0))
end
return R
