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
 local w={lamps={},dust={},beams={},curtains={},displays={},chairs={},storm={},rooms={},lighting=lighting}
 local stations=map:FindFirstChild("Stationen")
 for i,room in P.rooms do
  local m=stations and stations:FindFirstChild(room.name)
  w.rooms[i]={model=m,lamps={},displays={},chairs={}}
 end
 local function roomOf(o)
  for i,r in w.rooms do if r.model and o:IsDescendantOf(r.model) then return i end end
  return nil
 end
 for _,o in map:GetDescendants() do
  local c=o.ClassName
  if (c=="SurfaceLight" or c=="SpotLight" or c=="PointLight") and o:GetAttribute("Rang") then
   local entry={light=o,rank=o:GetAttribute("Rang"),base=o.Brightness,part=o.Parent}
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
}
-- Spielt einen Klang: lizenzierte ID aus P.sounds, sonst eingebauter Ersatzklang.
-- Mit pos räumlich (3D) an einem Punkt in der Welt.
function R.play(key,volume,speed,pos)
 local id=P.sounds[key]
 local f=FALLBACK[key]
 local src=if id and id>0 then "rbxassetid://"..id elseif f then "rbxasset://sounds/"..f[1] else nil
 if not src then return nil end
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
 s.Parent=parent
 s:Play()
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
 for _,key in {"rain","hum","musicCalm","musicFight","musicBoss"} do
  local id=P.sounds[key]
  if id and id>0 then
   local s=Instance.new("Sound")
   s.Name=key s.SoundId="rbxassetid://"..id s.Looped=true s.Volume=0
   s.Parent=opts.ui
   s:Play()
   state.loops[key]={sound=s,goal=if key=="rain" then .32 elseif key=="hum" then .12 else 0,max=if key=="rain" or key=="hum" then 1 else .4}
  end
 end
 return w
end
-- Musiklage: "calm" (Lobby/Pause), "fight" (Welle), "boss" (Koloss-Welle), nil = still
function R.mood(kind)
 if not state then return end
 for key,l in state.loops do
  if key=="musicCalm" then l.goal=if kind=="calm" then .35 else 0
  elseif key=="musicFight" then l.goal=if kind=="fight" then .3 else 0
  elseif key=="musicBoss" then l.goal=if kind=="boss" then .38 else 0 end
 end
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
 for _,l in state.loops do l.sound.Volume+=(math.min(l.goal,l.max)-l.sound.Volume)*(1-math.exp(-dt*1.5)) end
 if state.w.lighting then
  local a=state.ambient
  state.w.lighting.OutdoorAmbient=a:Lerp(Color3.fromHex("9FB4D6"),math.clamp(glow*.7,0,1))
 end
 -- Vorhänge wehen im Luftzug der kaputten Fenster
 if w.tier and w.tier.curtains then
  for _,c in w.curtains do
   local sway=.06*math.sin(t*.9+c.seed)+.035*math.sin(t*2.3+c.seed*2.7)
   c.part.CFrame=c.base*C(0,5,0)*A(sway,0,.02*math.sin(t*1.3+c.seed))*C(0,-5,0)
  end
 end
end
return R
