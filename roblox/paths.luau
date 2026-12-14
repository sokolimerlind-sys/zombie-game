local r=require("@lune/roblox")
local d=r.deserializePlace(require("@lune/fs").readFile("Nachtschicht-4-Blackout.rbxl"))
local m=d.Workspace.Klinik13
local plan=require("./Plan")
local nav=require("./Wege").new(m)
print("walls",#nav.walls)
for mask=0,15 do
 local open={}
 for i=1,4 do open[i]=bit32.btest(mask,2^(i-1)) end
 nav:build(open)
 local flow=nav:flow(nav:nearest(0,15))
 local access={[1]=true}
 for j=1,4 do for i,v in plan.doors do if open[i] and (access[v.a] or access[v.b]) then access[v.a]=true access[v.b]=true end end end
 for _,a in m.Zugaenge:GetChildren() do
  local pos=a.CFrame.Position
  local id=nav:nearest(pos.X,pos.Z)
  assert((flow.d[id]~=nil)==(access[a:GetAttribute("Room")]==true),"vent "..mask.." "..a:GetAttribute("Room"))
 end
 local fixtures=table.clone(plan.machines) for _,v in plan.boxes do table.insert(fixtures,v) end
 for _,a in fixtures do
  local id=nav:nearest(a.x,a.z)
  assert(id and (flow.d[id]~=nil)==(access[a.room]==true),(a.name or "box")..mask)
  assert((nav.points[id].x-a.x)^2+(nav.points[id].z-a.z)^2<7^2)
 end
end
print("All 16 door configurations passed")
