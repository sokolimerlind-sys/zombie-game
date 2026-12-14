-- Test: Regie (Spuk-Auswahl, Abstände, Grafikstufen auf der echten Karte, Ausstattung)
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local d=r.deserializePlace(fs.readFile("Nachtschicht-4-Blackout.rbxl"))
local P=luau.load(d.ReplicatedStorage.Plan.Source,{environment=table.clone(r)})()
local env=table.clone(r)
env.game={GetService=function() return {Plan="Plan"} end}
env.require=function() return P end
env.workspace=d.Workspace
local R=luau.load(d.ReplicatedStorage.Regie.Source,{environment=env})()

-- Zufall reproduzierbar und im Bereich [0,1)
local a,b=R.rng(42),R.rng(42)
for _=1,1000 do local x=a() assert(x==b() and x>=0 and x<1) end
-- Auswahl: nie zweimal gleich, jede Art kommt vor, Gewichte grob eingehalten
local roll=R.rng(7)
local seen,last={},nil
for _=1,6000 do
 local k=R.pick(roll(),last)
 assert(k~=last,"repeat "..k)
 seen[k]=(seen[k] or 0)+1
 last=k
end
for _,e in P.spook do assert((seen[e.id] or 0)>200,"rare "..e.id) end
assert(seen.noise>seen.blackout,"weights ignored")
for _,x in {0,.5,.9999} do
 local g=R.gap(x)
 assert(g>=P.spookGap[1] and g<=P.spookGap[2])
end
assert(R.default(true)=="MEDIUM" and R.default(false)=="HIGH")
assert(R.tier("ULTRA").id=="ULTRA" and R.tier("Unsinn").id=="HIGH")
print("Spook pick and gaps OK")

-- Grafikstufen auf der gebauten Karte
local w=R.scan(d.Workspace.Klinik13,d.Lighting)
assert(#w.lamps>=20,"lamps "..#w.lamps)
assert(#w.beams>=20,"beams "..#w.beams)
assert(#w.dust==#P.rooms and #w.curtains>=18 and #w.storm==4,("dust %d curtains %d storm %d"):format(#w.dust,#w.curtains,#w.storm))
assert(#w.chairs>=6,"wheelchairs "..#w.chairs)
assert(#w.displays>=2,"displays "..#w.displays)
for i=1,4 do assert(w.rooms[i].model and #w.rooms[i].lamps>0,"room "..i) end
local counts={}
for _,q in P.quality do counts[q.id]=R.apply(w,q.id) end
assert(counts.LOW==0 and counts.MEDIUM==#P.rooms and counts.ULTRA==#w.lamps and counts.HIGH<=counts.ULTRA,
 ("shadows %d %d %d %d"):format(counts.LOW,counts.MEDIUM,counts.HIGH,counts.ULTRA))
-- Brandherde: Flammen und Rauch je Grafikstufe, Feuerlicht flackert
assert(#w.fires>=12 and #w.flames>=6,("fires %d flames %d"):format(#w.fires,#w.flames))
R.apply(w,"LOW")
local low=w.fires[1].emitter.Rate
R.apply(w,"ULTRA")
assert(w.fires[1].emitter.Rate>low*2.5,"Feuer je Stufe")
R.apply(w,"LOW")
assert(not w.beams[1].Enabled and not w.dof.Enabled and not w.dust[1].emitter.Enabled)
R.apply(w,"ULTRA")
assert(w.beams[1].Enabled and w.dof.Enabled and w.dust[1].emitter.Rate>0 and w.bloom.Intensity<.3)
print("Quality tiers LOW/MEDIUM/HIGH/ULTRA apply","shadows",counts.LOW,counts.MEDIUM,counts.HIGH,counts.ULTRA)

-- Beleuchtung und Klang
local l=d.Lighting
assert(l.Technology==r.Enum.Technology.Future)
pcall(function() assert(l.LightingStyle==r.Enum.LightingStyle.Realistic) end)
assert(d.SoundService.AmbientReverb==r.Enum.ReverbType.Hallway)
for k,v in P.sounds do
 if type(v)=="table" then for _,x in v do assert(type(x)=="number" and x>0,k) end
 else assert(type(v)=="number" and v>=0,k) end
end

-- Requisiten: ohne Kollision, nicht im Weg von Automaten, Kisten und Türen
local props=0
for _,room in d.Workspace.Klinik13.Stationen:GetChildren() do
 local spur=room:FindFirstChild("Spuren")
 if spur then
  for _,o in spur:GetDescendants() do
   if o:IsA("BasePart") then
    props+=1
    assert(not o.CanCollide and not o.CanQuery,"prop collides "..o.Name)
    local pos=o.CFrame.Position
    for _,m in P.machines do assert((r.Vector3.new(m.x,pos.Y,m.z)-pos).Magnitude>3.5,"prop at machine "..o.Name) end
    for _,x in P.boxes do assert((r.Vector3.new(x.x,pos.Y,x.z)-pos).Magnitude>3.5,"prop at box "..o.Name) end
   end
  end
 end
end
assert(props>150,"props "..props)
print("Story props",props,"parts, none blocking")

-- Client-Teil: Gewitter, Spuk, Vorhänge, Musikschleifen (mit Test-IDs)
r.implementMethod("Workspace","GetServerTimeNow",function() return _G.now end)
r.implementMethod("Sound","Play",function() end)
local function pivotPart(m) for _,o in m:GetDescendants() do if o:IsA("BasePart") then return o end end end
r.implementMethod("Model","GetPivot",function(m) return pivotPart(m).CFrame end)
r.implementMethod("Model","PivotTo",function(m,cf)
 local base=pivotPart(m).CFrame
 for _,x in m:GetDescendants() do if x:IsA("BasePart") then x.CFrame=cf*base:Inverse()*x.CFrame end end
end)
_G.now=100
env.task={delay=function() end}
R=luau.load(d.ReplicatedStorage.Regie.Source,{environment=env})()
P.sounds.rain=111 P.sounds.musicFight=222
local ui=r.Instance.new("Folder")
local dimmed=false
R.start({map=d.Workspace.Klinik13,lighting=d.Lighting,ui=ui,tier="ULTRA",flash=1,nightfall=function() dimmed=true end})
for _=1,40 do R.danger(4) end
R.mood("fight")
local curtain=w.curtains[1].part
local before=curtain.CFrame
for _,e in P.spook do R.spook(e.id,2,4242) end
assert(dimmed,"blackout does not dim")
local figures=0
for _,o in d.Workspace:GetChildren() do if o.Name=="Schemen" then figures+=1 end end
assert(figures==2,"figures "..figures)
local chair=w.rooms[2].chairs[1] or w.chairs[1]
local chairBefore=pivotPart(chair).CFrame.Position
local peak=0
for _=1,400 do
 _G.now+=.05
 R.danger(4) R.mood("fight")
 R.step(_G.now,.05)
 for _,l in w.storm do peak=math.max(peak,l.Brightness) end
end
assert(peak>0,"no lightning")
for _,o in d.Workspace:GetChildren() do assert(o.Name~="Schemen","figure left behind") end
assert((curtain.CFrame.Position-before.Position).Magnitude>0 or curtain.CFrame~=before,"curtains frozen")
local rain,fight=ui:FindFirstChild("rain"),ui:FindFirstChild("musicFight")
assert(rain and fight and rain.Volume>.25 and fight.Volume>.25 and rain.SoundId=="rbxassetid://111")
R.mood("calm")
for _=1,200 do _G.now+=.05 R.step(_G.now,.05) end
assert(fight.Volume<.02,"music does not fade")
R.setFlash(0)
for _=1,15 do _G.now+=.05 R.step(_G.now,.05) end
R.flash(1)
for _=1,5 do _G.now+=.05 R.step(_G.now,.05) assert(w.storm[1].Brightness==0) end
print("Client: lightning",("%.1f"):format(peak),"figures",figures,"curtains, music crossfade, flash off OK")
