local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local d=r.deserializePlace(fs.readFile("Nachtschicht-4-Blackout.rbxl"))
local env=table.clone(r)
env.workspace=d.Workspace
r.implementMethod("Workspace","BulkMoveTo",function(_,parts,cf) for i,p in parts do p.CFrame=cf[i] end end)
local I=luau.load(d.ReplicatedStorage.Infizierte.Source,{environment=env})()
I.pose=luau.load(d.ReplicatedStorage.Plan.Source,{environment=env})().pose
for kind=1,4 do
 for v=1,4 do
  local a=I.new(v,kind,r.Vector3.new(12,0,9))
  a:animate(.055,r.Vector3.new(12,4,10))
  local rig=I.collapse(a,r.Vector3.new(1,1,-4))
  local parts,collide,joints,welds=0,0,0,0
  for _,o in rig:GetDescendants() do
   if o:IsA("BasePart") then
    parts+=1 assert(not o.Anchored)
    if o.CanCollide then collide+=1 end
   elseif o.ClassName=="BallSocketConstraint" then
    local x,y=o.Attachment0,o.Attachment1
    assert(((x.Parent.CFrame*x.CFrame).Position-(y.Parent.CFrame*y.CFrame).Position).Magnitude<.002)
    joints+=1
   elseif o.ClassName=="WeldConstraint" then
    assert(o.Part0 and o.Part1)
    welds+=1
   end
  end
  assert(joints==10 and collide==11 and welds==parts-11,("%d %d %d %d"):format(joints,collide,welds,parts))
  rig:Destroy()
  -- Granate: abgerissene Glieder hängen an keinem Gelenk mehr, der Stumpf sitzt am Elternteil
  local b=I.new(v+20,kind,r.Vector3.new(12,0,9))
  b:animate(.055,r.Vector3.new(12,4,10))
  local cuts=I.cuts(v+20,{blast=true,power=3})
  local rig2,wounds=I.collapse(b,r.Vector3.new(1,1,-4),{blast=true,power=3})
  local n=0
  for _,o in rig2:GetDescendants() do if o.ClassName=="BallSocketConstraint" then n+=1 end end
  assert(#cuts>0 and #wounds==#cuts and n==10-#cuts,("cuts %d wounds %d joints %d"):format(#cuts,#wounds,n))
  rig2:Destroy()
  -- Kopfschuss mit großer Wucht: Kopf platzt, Halsstumpf bleibt
  local c=I.new(v+40,kind,r.Vector3.new(12,0,9))
  c:animate(.055,r.Vector3.new(12,4,10))
  local rig3,wounds3,head=I.collapse(c,r.Vector3.new(0,0,-6),{head=true,power=2.2})
  assert(head and #wounds3==1 and wounds3[1].name=="Kopf","head burst")
  for _,o in rig3:GetChildren() do assert(o.Name~="Kopf") end
  rig3:Destroy()
 end
end
print("16 variants with 11 bodies and 10 aligned joints each; blast cuts limbs")
-- Schrittphase hängt an der Strecke, nicht an der Zeit
do
 local V=r.Vector3.new
 local function walk(dist,steps)
  local z=I.new(7,1,V(0,0,0))
  for i=1,steps do z.goal=V(0,0,dist*i/steps) z:animate(.05,V(30,4,30)) end
  for i=1,40 do z:animate(.05,V(30,4,30)) end
  return z.gait,z
 end
 local a,b=walk(4,20),walk(4,60)
 local c=walk(8,20)
 assert(math.abs(a-b)<1.2,("gait not distance based %.2f %.2f"):format(a,b))
 assert(c-a>4,("gait does not follow distance %.2f %.2f"):format(a,c))
 -- Kriecher liegt flach, Kopf vorne unten
 local k=I.new(9,4,V(0,0,0))
 k:animate(.05,V(30,4,30))
 local hip=k.bones.Becken.Position.Y
 assert(hip<1.6,("crawler hip %.2f"):format(hip))
 assert(k.bones.Kopf.Position.Y<2.6,("crawler head %.2f"):format(k.bones.Kopf.Position.Y))
 -- Trefferreaktion kippt den Rumpf und klingt ab
 local z=I.new(11,1,V(0,0,0))
 z:animate(.05,V(30,4,30))
 local up=z.bones.Rumpf.UpVector
 z.flinch=1 z.flinchSide=1
 z:animate(.016,V(30,4,30))
 assert(z.bones.Rumpf.UpVector:Dot(up)<.97,"flinch has no effect")
 for i=1,40 do z:animate(.05,V(30,4,30)) end
 assert(z.flinch<.01,"flinch does not decay")
 print("gait by distance, crawler pose and flinch OK")
end
-- Waffen in Ego-Ansicht und Auslage, mit jedem Skin; Messer
local P=luau.load(d.ReplicatedStorage.Plan.Source,{environment=env})()
local cam=r.CFrame.new(0,5,0)
for gun=1,7 do
 for _,k in P.skins do
  local dev=I.device(gun,P.guns[gun].color,3,"FFCC66",2,false,k)
  dev:animate(cam,1,.5,.3,0,.4,.2)
  local n=0
  for _,o in dev.rig:GetChildren() do
   n+=1
   assert((o.CFrame.Position-cam.Position).Magnitude<9,"part far away "..gun.." "..o.Name)
  end
  assert(n>40,"gun "..gun.." parts "..n)
  dev.rig:Destroy()
 end
 local show=I.device(gun,P.guns[gun].color,0,nil,0,true)
 show:move({Basis=r.CFrame.new(10,3,0)})
 show.rig:Destroy()
end
local kn=I.knife()
kn:animate(cam,.3)
kn.rig:Destroy()
print("7 guns x "..#P.skins.." skins and knife built")
