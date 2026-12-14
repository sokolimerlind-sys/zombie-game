local r=require("@lune/roblox")
local d=r.deserializePlace(require("@lune/fs").readFile("Nachtschicht-4-Blackout.rbxl"))
local m=d.Workspace.Klinik13
local plan=require("./Plan")
local nav=require("./Wege").new(m)
print("walls",#nav.walls)
-- Türkombinationen: alle zu, jede Tür einzeln, alle offen, jede Tür einzeln geschlossen und eine feste Zufallsauswahl
local D=#plan.doors
local masks={0,2^D-1}
for i=1,D do table.insert(masks,2^(i-1)) table.insert(masks,2^D-1-2^(i-1)) end
math.randomseed(13)
for _=1,24 do table.insert(masks,math.random(0,2^D-1)) end
print("rooms",#plan.rooms,"doors",D,"grid",nav.SX,nav.SZ)
for _,mask in masks do
 local open={}
 for i=1,D do open[i]=bit32.btest(mask,2^(i-1)) end
 nav:build(open)
 local flow=nav:flow(nav:nearest(0,15))
 local access={[1]=true}
 for j=1,#plan.rooms do for i,v in plan.doors do if open[i] and (access[v.a] or access[v.b]) then access[v.a]=true access[v.b]=true end end end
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
-- jeder Raum hat zwei Isolationsschächte, jede Raummitte liegt im eigenen Raum
local count={}
for _,a in m.Zugaenge:GetChildren() do local r=a:GetAttribute("Room") count[r]=(count[r] or 0)+1 end
for i,r in plan.rooms do
 assert(count[i]==2,"Schächte in Raum "..i)
 assert(plan.room(r.x,r.z)==i and plan.room(r.x+24,r.z-24)==i,"P.room "..i)
end
print("All "..#masks.." door configurations passed")
