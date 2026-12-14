-- Hülle: realistische Skinned-Mesh-Figur über der unsichtbaren Teile-Figur.
-- Die Teile-Figur rechnet wie bisher Gang, Klettern, Treffer und Ragdoll; die Hülle
-- liest daraus je Körperabschnitt die Drehung und setzt damit Bone.Transform.
-- Fehlt das Modell (ReplicatedStorage.ZombiePatient), bleibt alles wie vorher.
-- Richtungen werden nur aus Knochenpositionen bestimmt: Achsen und Ausrichtung
-- der importierten Knochen spielen keine Rolle.
local H={}
local CF,V=CFrame.new,Vector3.new
H.templateName="ZombiePatient"

-- Abschnitt der Teile-Figur je Knochen. axial: Rumpfknochen behalten ihre Lage zum Körper;
-- sonst zeigt der Knochen (von ihm zum Zielknochen) entlang der Abschnitts-Achse nach unten.
local MAP={
 {"root","Becken"},{"spine05","Becken"},{"spine04","Becken"},{"spine03","Becken","Rumpf"},
 {"spine02","Rumpf"},{"spine01","Rumpf"},{"neck01","Rumpf","Kopf"},{"neck02","Kopf"},{"neck03","Kopf"},
 {"head","Kopf"},{"jaw","Kiefer"},
}
for _,s in {{"L",-1},{"R",1}} do
 local n,i=s[1],s[2]
 table.insert(MAP,{"upperarm01."..n,"Arm"..i,nil,"lowerarm01."..n})
 table.insert(MAP,{"upperarm02."..n,"Arm"..i,nil,"lowerarm01."..n,"upperarm01."..n})
 table.insert(MAP,{"lowerarm01."..n,"Hand"..i,nil,"wrist."..n})
 table.insert(MAP,{"lowerarm02."..n,"Hand"..i,nil,"wrist."..n,"lowerarm01."..n})
 table.insert(MAP,{"wrist."..n,"Hand"..i,nil,"wrist."..n,"lowerarm01."..n})
 table.insert(MAP,{"upperleg01."..n,"Bein"..i,nil,"lowerleg01."..n})
 table.insert(MAP,{"upperleg02."..n,"Bein"..i,nil,"lowerleg01."..n,"upperleg01."..n})
 table.insert(MAP,{"lowerleg01."..n,"Fuss"..i,nil,"foot."..n})
 table.insert(MAP,{"lowerleg02."..n,"Fuss"..i,nil,"foot."..n,"lowerleg01."..n})
end
H.MAP=MAP

local function rot(c) return c-c.Position end
-- kürzeste Drehung, die Richtung a auf b legt
local function fromTo(a,b)
 local axis=a:Cross(b)
 local d=math.clamp(a:Dot(b),-1,1)
 if axis.Magnitude<1e-6 then
  if d>0 then return CF() end
  local o=if math.abs(a.X)<.9 then V(1,0,0) else V(0,1,0)
  return CFrame.fromAxisAngle(a:Cross(o).Unit,math.pi)
 end
 return CFrame.fromAxisAngle(axis.Unit,math.acos(d))
end

-- Pool: abgelegte Hüllen werden wiederverwendet statt neu geklont
local pool={}
function H.template()
 local ok,rs=pcall(function() return game:GetService("ReplicatedStorage") end)
 if not ok or not rs then return nil end
 local t=rs:FindFirstChild(H.templateName)
 if t and t:IsA("Model") then return t end
 return nil
end

-- Server: hochgeladenes Modell (P.zombieModel.model) per InsertService laden und als
-- ReplicatedStorage.ZombiePatient bereitstellen. Die Oberflächen (SurfaceAppearance) legt
-- das Build-Skript fertig in ReplicatedStorage.Oberflaechen ab, weil ihre Bild-Eigenschaften
-- im Spiel nicht per Skript gesetzt werden können; hier werden sie nur in die Teile kopiert.
function H.partLook(name)
 local n=string.lower(name)
 for _,k in {"Koerper","Hemd","Hose","Haare"} do
  if string.find(n,string.lower(k),1,true) then return k end
 end
 return nil
end
function H.dress(model,looks)
 if not looks then return 0 end
 local n=0
 for _,p in model:GetDescendants() do
  if p:IsA("MeshPart") and not p:FindFirstChildOfClass("SurfaceAppearance") then
   local k=H.partLook(p.Name)
   local sa=k and looks:FindFirstChild(k)
   if sa then sa:Clone().Parent=p n+=1 end
  end
 end
 return n
end
function H.loadServer(P,insert)
 local cfg=P.zombieModel
 local id=cfg and cfg.model or 0
 if id<=0 then return nil end
 local rs=game:GetService("ReplicatedStorage")
 local have=rs:FindFirstChild(H.templateName)
 if have then return have end
 insert=insert or game:GetService("InsertService")
 local ok,box=pcall(function() return insert:LoadAsset(id) end)
 if not ok or not box then
  warn("Hülle: Modell "..id.." nicht ladbar ("..tostring(box).."), Teile-Figuren bleiben")
  return nil
 end
 local m=box
 local kids=box:GetChildren()
 if #kids==1 and kids[1]:IsA("Model") then m=kids[1] end
 H.dress(m,rs:FindFirstChild("Oberflaechen"))
 m.Name=H.templateName
 m.Parent=rs
 if m~=box then box:Destroy() end
 return m
end

-- Ruhelage aller Knochen relativ zum Wurzelteil (eigene Rechnung, keine WorldCFrame nötig)
local function restFrames(root,bones)
 local rest={}
 for _,b in bones do
  local p=b.Parent
  local base=if p==root then CF() elseif rest[p] then rest[p] else nil
  if base then rest[b]=base*b.CFrame end
 end
 return rest
end

local function build(model,k,J)
 local bones,byName,parts={},{},{}
 for _,o in model:GetDescendants() do
  if o:IsA("Bone") then table.insert(bones,o) byName[o.Name]=o
  elseif o:IsA("BasePart") then table.insert(parts,o) end
 end
 local rootBone=byName.root
 if not rootBone or #parts==0 then return nil end
 local root=rootBone.Parent
 while root and not root:IsA("BasePart") do root=root.Parent end
 if not root then return nil end
 for _,need in {"neck01","upperarm01.L","upperarm01.R","upperleg01.L","upperleg01.R","lowerleg01.L","foot.L"} do
  if not byName[need] then return nil end
 end
 local rest=restFrames(root,bones)
 local function pos(n) return rest[byName[n]].Position end
 -- Größe an die Beinlänge der Teile-Figur angleichen
 local leg=(pos("upperleg01.L")-pos("lowerleg01.L")).Magnitude+(pos("lowerleg01.L")-pos("foot.L")).Magnitude
 local want=(J.thigh+J.shin)*k
 if math.abs(want/leg-1)>.01 then
  local ok=pcall(function() model:ScaleTo(model:GetScale()*want/leg) end)
  if ok then rest=restFrames(root,bones) end
 end
 -- Körperrahmen des Modells: rechts, oben, hinten; Ursprung in der Hüftmitte
 local up=(pos("neck01")-pos("root")).Unit
 local r0=pos("upperarm01.R")-pos("upperarm01.L")
 local right=(r0-up*r0:Dot(up)).Unit
 local back=right:Cross(up)
 local hip=(pos("upperleg01.L")+pos("upperleg01.R"))/2
 local F=CFrame.fromMatrix(hip,right,up,back)
 local Finv=rot(F):Inverse()
 local drive={}
 for _,m in MAP do
  local b=byName[m[1]]
  if b and rest[b] then
   local Brest=rot(rest[b])
   local G
   if m[4] and byName[m[4]] then
    local from=byName[m[5] or m[1]]
    local d=(rest[byName[m[4]]].Position-rest[from].Position).Unit
    local a=F:VectorToWorldSpace(V(0,-1,0))
    G=Finv*fromTo(a,d):Inverse()*Brest
   else
    G=Finv*Brest
   end
   drive[b]={seg=m[2],mix=m[3],G=G}
  end
 end
 local offs={}
 for _,p in parts do offs[p]=root.CFrame:Inverse()*p.CFrame end
 return {model=model,root=root,bones=bones,parts=parts,offs=offs,drive=drive,Finv=F:Inverse(),hipY=J.hipY*k,
  transparency=(function() local t={} for _,p in parts do t[p]=p.Transparency end return t end)()}
end

local Ctrl={}
Ctrl.__index=Ctrl

-- a: Figur aus Infizierte.new; J: Gelenkmaße; template optional (Tests)
function H.attach(a,J,template)
 template=template or H.template()
 if not template then return nil end
 local data=table.remove(pool)
 if data and data.k~=a.k then data.model:Destroy() data=nil end
 data=data or build(template:Clone(),a.k,J)
 if not data then return nil end
 data.k=a.k
 local m=data.model
 m.Name="Huelle"
 for _,p in data.parts do
  p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false
 end
 m.Parent=a.rig
 local c=setmetatable({data=data,a=a,shown=false},Ctrl)
 c:show(true)
 return c
end

-- Sichtbarkeit umschalten: entweder Hülle oder Teile-Figur
function Ctrl:show(on)
 if self.shown==on then return end
 self.shown=on
 local d=self.data
 for _,p in d.parts do p.Transparency=if on then d.transparency[p] else 1 end
 local a=self.a
 a.partAlpha=a.partAlpha or {}
 for _,p in a.parts do
  if p.Parent then
   if a.partAlpha[p]==nil then a.partAlpha[p]=p.Transparency end
   p.Transparency=if on then 1 else a.partAlpha[p]
  end
 end
 for _,o in a.rig:GetDescendants() do
  if o:IsA("Decal") then o.Transparency=if on then 1 else 0 end
 end
end

-- segs: Weltlage je Abschnitt (Becken, Rumpf, Kopf, Kiefer, Arm±1, Hand±1, Bein±1, Fuss±1)
function Ctrl:update(segs)
 if not self.shown then return end
 local d=self.data
 local body=segs.Becken
 if not body then return end
 local rootCF=body*CF(0,d.hipY,0)*d.Finv
 local moving,cfs={},{}
 local world={}
 for i,p in d.parts do
  local c=rootCF*d.offs[p]
  world[p]=c moving[i]=p cfs[i]=c
 end
 pcall(function() workspace:BulkMoveTo(moving,cfs,Enum.BulkMoveMode.FireCFrameChanged) end)
 local head=segs.Kopf
 for _,b in d.bones do
  local parent=world[b.Parent] or rootCF
  local base=parent*b.CFrame
  local dr=d.drive[b]
  local T=CF()
  if dr then
   local s=segs[dr.seg]
   if dr.seg=="Kiefer" and s and head then
    -- nur die Öffnung über die Ruhehaltung der Teile-Figur hinaus
    s=rot(head)*(rot(head):Inverse()*rot(s))*CFrame.Angles(-.08,0,.04):Inverse()
   end
   if dr.mix and s and segs[dr.mix] then s=s:Lerp(segs[dr.mix],.5) end
   if s then T=rot(base):Inverse()*rot(s)*dr.G end
  end
  b.Transform=T
  world[b]=base*T
 end
end

-- Tod: Hülle folgt den physikalischen Teilen. roots[Abschnitt]=Teil, offsets[Abschnitt]=Lage des Teils im Abschnitt
local ragdolls={}
local stepping=false
function Ctrl:ragdoll(roots,offsets)
 self.roots=roots self.offsets=offsets
 ragdolls[self]=true
 if not stepping then
  stepping=true
  pcall(function()
   game:GetService("RunService").Heartbeat:Connect(function() H.step() end)
  end)
 end
end
function H.step()
 for c in ragdolls do
  if not c.data.model.Parent or not c.roots.Becken or not c.roots.Becken.Parent then
   ragdolls[c]=nil
  else
   local segs={}
   for name,p in c.roots do segs[name]=p.CFrame*c.offsets[name]:Inverse() end
   segs.Kiefer=nil
   c:update(segs)
  end
 end
end
-- Hülle entfernen (z. B. bei abgetrennten Gliedern), Teile-Figur wieder zeigen
function Ctrl:off()
 self:show(false)
 ragdolls[self]=nil
 self.data.model:Destroy()
end
-- Zurück in den Pool (beim Entfernen eines lebenden Gegners)
function Ctrl:release()
 ragdolls[self]=nil
 local d=self.data
 if not d.model.Parent then return end
 for _,b in d.bones do b.Transform=CF() end
 d.model.Parent=nil
 if #pool<24 then table.insert(pool,d) else d.model:Destroy() end
end
return H
