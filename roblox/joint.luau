local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local d=r.deserializePlace(fs.readFile("Nachtschicht-3-Neubau.rbxl"))
local env=table.clone(r)
env.workspace=d.Workspace
r.implementMethod("Workspace","BulkMoveTo",function(_,parts,cf) for i,p in parts do p.CFrame=cf[i] end end)
local I=luau.load(d.ReplicatedStorage.Infizierte.Source,{environment=env})()
I.pose=luau.load(d.ReplicatedStorage.Plan.Source,{environment=env})().pose
for kind=1,3 do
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
 end
end
print("12 variants with 11 bodies and 10 aligned joints each; blast cuts limbs")
