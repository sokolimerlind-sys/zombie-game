-- Test der Hülle (Skinned Mesh) mit einem nachgebauten Skelett aus dem echten Export
-- (testdaten_knochen.json: Knochenpositionen aus blender/szenen/zombie_spiel.blend).
-- Die Knochen bekommen absichtlich zufällige eigene Achsen und das Modell eine fremde
-- Ausrichtung und Größe: die Hülle darf sich nur auf Positionen verlassen.
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local d=r.deserializePlace(fs.readFile("Nachtschicht-4-Blackout.rbxl"))
local env=table.clone(r)
env.workspace=d.Workspace
env.game=d
r.implementMethod("Workspace","BulkMoveTo",function(_,parts,cf) for i,p in parts do p.CFrame=cf[i] end end)
local V,C=r.Vector3.new,r.CFrame.new
local scales={}
r.implementMethod("Model","GetScale",function(m) return scales[m] or 1 end)
r.implementMethod("Model","ScaleTo",function(m,s)
 local f=s/(scales[m] or 1)
 scales[m]=s
 local root
 for _,o in m:GetDescendants() do if o:IsA("BasePart") then root=root or o end end
 for _,o in m:GetDescendants() do
  if o:IsA("Bone") then o.CFrame=o.CFrame-o.CFrame.Position+o.CFrame.Position*f
  elseif o:IsA("BasePart") and o~=root then
   local rel=root.CFrame:Inverse()*o.CFrame
   o.CFrame=root.CFrame*(rel-rel.Position+rel.Position*f)
  end
 end
end)
local H=luau.load(d.ReplicatedStorage.Huelle.Source,{environment=env})()
local I=luau.load(d.ReplicatedStorage.Infizierte.Source,{environment=env})()
I.pose=luau.load(d.ReplicatedStorage.Plan.Source,{environment=env})().pose
I.Huelle=H
assert(d.ReplicatedStorage.Huelle,"module in place")

-- Modell bauen: Wurzelteil + Knochen, fremde Ausrichtung (90° gedreht, 3,1-fach)
local data=serde.decode("json",fs.readFile("testdaten_knochen.json"))
local function template()
 local m=r.Instance.new("Model") m.Name="ZombiePatient"
 local root=r.Instance.new("Part") root.Name="Koerper" root.Parent=m
 root.CFrame=C(40,3,-7)*r.CFrame.Angles(0,math.pi/2,0)
 local hair=r.Instance.new("Part") hair.Name="Haare" hair.Parent=m hair.CFrame=root.CFrame*C(0,1,0)
 local byName,world={},{}
 local seed=1
 for _,b in data do
  seed=(seed*16807)%2147483647
  local rnd=r.CFrame.Angles(seed%7,seed%5*.9,seed%11*.3)
  local w=C(V(b.h[1],b.h[2],b.h[3])*3.1)*rnd
  local bone=r.Instance.new("Bone") bone.Name=b.n
  local parent=if b.p then byName[b.p] else root
  bone.CFrame=(if b.p then world[b.p] else C()):Inverse()*w
  bone.Parent=parent
  byName[b.n]=bone world[b.n]=w
 end
 return m
end
local T=template()
T.Parent=d.ReplicatedStorage

local function pos(c,name)
 -- Weltposition eines Knochens nach Transform (eigene Rechnung über die Kette)
 local b=c.data.model:FindFirstChild(name,true)
 local chain={}
 local o=b
 while o:IsA("Bone") do table.insert(chain,1,o) o=o.Parent end
 local w=o.CFrame
 for _,x in chain do w=w*x.CFrame*x.Transform end
 return w
end
local function check(c,a,label)
 local pose=a.bones
 local function dir(x,y) return (pos(c,y).Position-pos(c,x).Position).Unit end
 for _,s in {{"L",-1},{"R",1}} do
  local n,i=s[1],s[2]
  local pairs_={{"upperarm01."..n,"lowerarm01."..n,"Arm"..i},{"lowerarm01."..n,"wrist."..n,"Hand"..i},
   {"upperleg01."..n,"lowerleg01."..n,"Bein"..i},{"lowerleg01."..n,"foot."..n,"Fuss"..i}}
  for _,q in pairs_ do
   local want=-pose[q[3]].UpVector
   local got=dir(q[1],q[2])
   assert(got:Dot(want)>.995,("%s %s folgt %s nicht: %.3f"):format(label,q[1],q[3],got:Dot(want)))
  end
 end
 local up=dir("neck03","head")
 assert(up:Dot(pose.Kopf.UpVector)>.9,label.." Kopf "..up:Dot(pose.Kopf.UpVector))
 -- linke Schulter liegt links vom Körper (Seiten nicht vertauscht)
 local side=(pos(c,"upperarm01.R").Position-pos(c,"upperarm01.L").Position):Dot(pose.Rumpf.RightVector)
 assert(side>0,label.." Seiten vertauscht")
 -- Hüfte sitzt an der Hüfte der Teile-Figur
 local hipMesh=(pos(c,"upperleg01.L").Position+pos(c,"upperleg01.R").Position)/2
 local hipPart=(pose.Becken*C(0,I.J.hipY*a.k,0)).Position
 assert((hipMesh-hipPart).Magnitude<.05,label.." Hüfte "..(hipMesh-hipPart).Magnitude)
end

for _,kind in {1,4} do
 for id=1,6 do
  local a=I.new(id,kind,V(12,0,9))
  a:skin(true)
  assert(a.huelle and a.huelle.shown,"hülle fehlt")
  -- Größe passt zur Teile-Figur
  local c=a.huelle
  for _,p in a.parts do assert(p.Transparency==1,"teile sichtbar") end
  for step=1,30 do a.goal=V(12,0,9+step*.2) a:animate(.05,V(12,4,30),step*.05) end
  local leg=(pos(c,"upperleg01.L").Position-pos(c,"lowerleg01.L").Position).Magnitude+(pos(c,"lowerleg01.L").Position-pos(c,"foot.L").Position).Magnitude
  assert(math.abs(leg-(I.J.thigh+I.J.shin)*a.k)<.02,"bein "..leg)
  check(c,a,"gang "..kind.."/"..id)
  -- Klettern und Barrikade
  a.stage=50 for step=1,20 do a:animate(.05,V(12,4,30),step*.05) end check(c,a,"klettern "..kind.."/"..id)
  a.stage=0 a.flinch=1 a.flinchSide=-1 a:animate(.016,V(12,4,30),2) check(c,a,"treffer "..kind.."/"..id)
  -- Ausblenden: Teile wieder sichtbar
  a:skin(false)
  local visible=0 for _,p in a.parts do if p.Transparency<1 then visible+=1 end end
  assert(visible>10,"teile bleiben unsichtbar")
  a:skin(true)
  -- Tod ohne abgetrennte Glieder: Hülle folgt der Ragdoll
  local rig,wounds=I.collapse(a,V(0,0,-3),{power=.2})
  if #wounds==0 then
   assert(a.huelle and a.huelle.roots,"ragdoll nicht verbunden")
   for _,p in rig:GetChildren() do if p:IsA("BasePart") then p.CFrame=p.CFrame*r.CFrame.Angles(.3,0,0)+V(0,-1,0) end end
   H.step()
   local hip=(pos(c,"upperleg01.L").Position+pos(c,"upperleg01.R").Position)/2
   local want=(a.huelle.roots.Becken.CFrame*a.huelle.offsets.Becken:Inverse()*C(0,I.J.hipY*a.k,0)).Position
   assert((hip-want).Magnitude<.05,"ragdoll hüfte "..(hip-want).Magnitude)
  end
  rig:Destroy()
 end
end
print("Hülle: 12 Figuren (Gang, Klettern, Treffer, Ragdoll) folgen der Teile-Figur")

-- Abgetrennte Glieder: Hülle weg, Gore-Teile sichtbar
local b=I.new(21,1,V(0,0,0)) b:skin(true) b:animate(.05,V(30,4,30))
local rig,wounds=I.collapse(b,V(1,1,-4),{blast=true,power=3})
assert(#wounds>0 and not b.huelle,"hülle bei gore nicht entfernt")
local visible=0 for _,p in rig:GetChildren() do if p:IsA("BasePart") and p.Transparency<1 then visible+=1 end end
assert(visible>10,"gore-teile unsichtbar")
assert(not rig:FindFirstChild("Huelle"),"hülle hängt noch dran")
-- Pool: freigegebene Hülle wird wiederverwendet
local e=I.new(30,1,V(0,0,0)) e:skin(true)
local m1=e.huelle.data.model
e.huelle:release() e.rig:Destroy()
local f=I.new(31,1,V(0,0,0)) f:skin(true)
assert(f.huelle.data.model==m1,"pool nicht benutzt")
-- Ohne Modell: alte Figur, keine Fehler
local g=I.new(32,1,V(0,0,0))
H.templateName="GibtEsNicht"
g:skin(true) assert(not g.huelle and not g.meshable,"ohne modell")
print("Gore-Rückfall, Pool und fehlendes Modell OK")

-- Laden vom Server: InsertService-Ersatz liefert das Modell verpackt, Oberflächen werden kopiert
H.templateName="ZombiePatient"
T.Parent=nil
local looks=r.Instance.new("Folder") looks.Name="Oberflaechen" looks.Parent=d.ReplicatedStorage
for _,k in {"Koerper","Haare"} do local sa=r.Instance.new("SurfaceAppearance") sa.Name=k sa.Parent=looks end
local mp=r.Instance.new("MeshPart") mp.Name="Koerper_Mesh" mp.Parent=T
local box=r.Instance.new("Model") T.Parent=box
local asked
local fake={LoadAsset=function(_,id) asked=id return box end}
assert(H.loadServer({zombieModel={model=0}},fake)==nil and asked==nil,"ohne ID nichts laden")
local got=H.loadServer({zombieModel={model=4242}},fake)
assert(asked==4242 and got==T and T.Parent==d.ReplicatedStorage and T.Name=="ZombiePatient","laden")
assert(mp:FindFirstChildOfClass("SurfaceAppearance"),"oberfläche nicht kopiert")
assert(H.loadServer({zombieModel={model=4242}},{LoadAsset=function() error("zweimal") end})==T,"nicht doppelt laden")
local bad=H.loadServer
H.templateName="Fehlt"
assert(bad({zombieModel={model=7}},{LoadAsset=function() error("kein Zugriff") end})==nil,"fehler abgefangen")
H.templateName="ZombiePatient"
print("Laden per InsertService und Oberflächen OK")
