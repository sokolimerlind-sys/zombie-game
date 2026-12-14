math.randomseed(13)
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local d=r.deserializePlace(fs.readFile("Nachtschicht-4-Blackout.rbxl"))
local mods={}
for _,o in d:GetDescendants() do
 if o:IsA("LuaSourceContainer") then
  assert(fs.readFile(o.Name..".luau")==o.Source)
  print(o.Name,#luau.compile(o.Source))
  if o.ClassName=="ModuleScript" and o.Name~="Infizierte" and o.Name~="Regie" then mods[o.Name]=luau.load(o.Source,{environment=table.clone(r)})() end
 end
end
do
 local renv=table.clone(r)
 renv.game={GetService=function() return {Plan="Plan"} end}
 renv.require=function(k) return mods[k] end
 renv.workspace=d.Workspace
 mods.Regie=luau.load(d.ReplicatedStorage.Regie.Source,{environment=renv})()
end
assert(d.StarterPlayer.StarterPlayerScripts.Visite.Disabled==false and d.ServerScriptService.Dienst.Disabled==false)
local P=mods.Plan
local a,b=0,0
for i=1,10000 do
 local n,h=P.wave(i,1)
 assert(n>a and h>b)
 a=n b=h
end
local DB={}
function DB:GetAsync(k) return self[k] end
function DB:UpdateAsync(k,cb) self[k]=cb(self[k]) return self[k] end
local shop=mods.Kasse.new(DB,false)
for n=1,12 do assert(shop:credit(42,"demo").tokens==1) end
assert(shop:credit(42,"next").tokens==2)
for n=1,10 do assert(shop:redeem(42,"abc").tokens==1) end
assert(shop:redeem(42,"ab").tokens==0)
assert(shop:redeem(42,"a").last=="ab")
assert(shop:save(42,25).best==25 and shop:save(42,2).best==25)
assert(shop:credit(42,"demo").tokens==0)
assert(mods.Kasse.resolve({GetDeveloperProductsAsync=function() return {IsFinished=true,GetCurrentPage=function() return {{Name=P.product.name,ProductId=42321}} end} end},P.product)==42321)
local function signal()
 return {Connect=function(self,f) self.f=f end}
end
local t=1000
local V=r.Vector3.new
local function run(demo)
 local db={}
 function db:GetAsync(k) return self[k] end
 function db:UpdateAsync(k,cb) self[k]=cb(self[k]) return self[k] end
 local current,shots,packets,ev,seen={},{},{},{OnServerEvent=signal()},{}
 function ev:FireClient(p,action,m) if action=="state" then current[p]=m end end
 local log={}
 function ev:FireAllClients(action,...)
  log[action]=log[action] or {}
  table.insert(log[action],{...})
  if action=="beam" then table.insert(shots,{...}) end
 end
 local move={}
 function move:FireAllClients(b,tm) packets.b=b assert(buffer.len(b)<=520) end
 local runService={IsStudio=function() return demo end,Heartbeat=signal()}
 local people={PlayerAdded=signal(),PlayerRemoving=signal(),list={}}
 function people:GetPlayers() return self.list end
 function people:GetPlayerByUserId(id) return self.list[id] end
 local market={prompts=0}
 function market:GetDeveloperProductsAsync() return {IsFinished=true,GetCurrentPage=function() return {{Name=P.product.name,ProductId=256}} end} end
 function market:PromptProductPurchase(p,id) self.prompts+=1 assert(id==256) end
 local services={Players=people,RunService=runService,PhysicsService={IsCollisionGroupRegistered=function() return true end,CollisionGroupSetCollidable=function() end},MarketplaceService=market,DataStoreService={GetDataStore=function() return db end},HttpService={GenerateGUID=function() return tostring(math.random()) end},ReplicatedStorage={Plan="Plan",Regie="Regie",Funk=ev,Bewegung=move}}
 local map=d.Workspace.Klinik13
 local function proxy(child)
  local t={Position=child.CFrame.Position,CFrame=child.CFrame,Name=child.Name}
  for _,o in child:GetChildren() do if o:IsA("BasePart") then t[o.Name]=o end end
  function t:GetAttribute(k) return child:GetAttribute(k) end
  return t
 end
 local triggers={}
 local clinic={Zugaenge={GetChildren=function()
  local out={} for _,o in map.Zugaenge:GetChildren() do table.insert(out,proxy(o)) end return out
 end},Automaten={},Schleusen={},GetDescendants=function() return map:GetDescendants() end}
 for _,m in P.machines do clinic.Automaten[m.id]={Kern=proxy(map.Automaten[m.id].Kern)} end
 for i in P.doors do
  local q=map.Schleusen[tostring(i)]
  clinic.Schleusen[tostring(i)]={Tor=proxy(q.Tor),GetDescendants=function() return q:GetDescendants() end}
 end
 clinic.Fundstellen={}
 for i,v in P.boxes do
  local m=map.Fundstellen[tostring(i)].Truhe
  clinic.Fundstellen[tostring(i)]={Truhe={Kern=proxy(m.Kern),GetDescendants=function() return m:GetDescendants() end}}
 end
 local env=table.clone(r)
 env.Instance={new=function(class) local o={Triggered=signal()} if class=="ProximityPrompt" then table.insert(triggers,o) end return o end}
 env.script={Parent={Kasse="Kasse",Wege="Wege"}}
 env.require=function(key) return mods[key] end
 env.game={GetService=function(_,k) return services[k] end,BindToClose=function() end}
 local blockers={}
 for _,o in map:GetDescendants() do if o:IsA("BasePart") and (o:GetAttribute("Block") or o.Name=="Boden") then table.insert(blockers,o) end end
 env.workspace={Blockcast=function() return nil end,GetServerTimeNow=function() return t end,Klinik13=clinic}
 local simWalls=true
 function env.workspace:Raycast(origin,delta)
  if delta.Y==-5 and delta.X==0 and delta.Z==0 then return {Distance=3.8} end
  if not simWalls then return nil end
  local closest=math.huge
  for _,o in blockers do
   if not o.CanCollide then continue end
   local p=o.CFrame:PointToObjectSpace(origin)
   local q=o.CFrame:VectorToObjectSpace(delta)
   local ext=o.Size*.5
   local lo,hi=0,1
   for _,k in {"X","Y","Z"} do
    if math.abs(q[k])<.00001 then
     if math.abs(p[k])>ext[k] then hi=-1 break end
    else
     local a=(-ext[k]-p[k])/q[k] local b=(ext[k]-p[k])/q[k]
     lo=math.max(lo,math.min(a,b)) hi=math.min(hi,math.max(a,b))
     if hi<lo then break end
    end
   end
   if lo<=hi then closest=math.min(closest,lo*delta.Magnitude) end
  end
  return if closest<math.huge then {Distance=closest} else nil
 end
 env.RaycastParams={new=function() return {} end}
 env.task={spawn=function(fn,...) fn(...) end,wait=function() error("unexpected wait") end}
 luau.load(d.ServerScriptService.Dienst.Source,{environment=env})()
 local function join(id)
  local p={UserId=id,DisplayName="Test",CharacterAdded=signal()}
  function p:LoadCharacterAsync()
   local root={Position=V(0,3.8,9),AssemblyLinearVelocity=V(0,0,24),Parent=true}
   local h={Health=100,Died=signal()}
   local c={DescendantAdded=signal(),GetDescendants=function() return {} end,WaitForChild=function(_,key) return if key=="Humanoid" then h else root end,FindFirstChild=function() return {Position=root.Position+V(0,1.35,0)} end}
   self.Character=c
   p.root=root p.hum=h
   self.CharacterAdded.f(c)
  end
  people.list[id]=p people.PlayerAdded.f(p)
  return p
 end
 local p=join(1)
 local function act(k,x)
  ev.OnServerEvent.f(p,k,x,t)
 end
 local function tick(n)
  for _=1,n do t+=.05 runService.Heartbeat.f(.05) end
 end
 assert(current[p].phase=="lobby")
 act("start")
 act("sprint",true) assert(p.hum.WalkSpeed==25)
 act("dive") assert(current[p].nextDive>t)
 local timeout=current[p].nextDive
 tick(6) act("dive") assert(current[p].nextDive==timeout)
 act("sprint",false) assert(p.hum.WalkSpeed==17)
 assert(current[p].orbs==2)
 act("orb",V(0,0,1))
 assert(not log.orb)
 local front={}
 for _,pr in triggers do
  if pr.Parent and (pr.Parent.Name=="1A" or pr.Parent.Name=="1B") then
   tick(10)
   table.insert(front,pr)
   pr.Triggered.f(p) assert(pr.Enabled and pr.Parent.Brett3.Transparency==1)
   p.root.Position=pr.Parent.Position+V(0,2,-3)
   pr.Triggered.f(p)
   assert(pr.Parent.Brett3.Transparency==0)
   pr.Triggered.f(p) assert(pr.Enabled)
   tick(15)
   pr.Triggered.f(p)
   assert(not pr.Enabled and pr.Parent.Brett4.Transparency==0)
   p.root.Position=V(0,3.8,9)
  end
 end
 assert(#front==2 and #log.wood==4 and current[p].credits==100,("front %d wood %d cr %d"):format(#front,log.wood and #log.wood or -1,current[p].credits))
 tick(91)
 assert(current[p].phase=="fight" and current[p].left==8 and current[p].hp==100)
 local function fight()
  local b=packets.b
  if b and buffer.len(b)>0 then
   local closest,dir=math.huge,nil
   for off=0,buffer.len(b)-13,13 do
    local aim=V(buffer.readi16(b,off+4)/100,3.3,buffer.readi16(b,off+6)/100)
    local delta=aim-p.Character:FindFirstChild("Head").Position
    if delta.Magnitude<closest and not env.workspace:Raycast(p.Character:FindFirstChild("Head").Position,delta) then closest=delta.Magnitude dir=delta.Unit end
   end
   if dir then act("fire",dir) end
  end
  tick(4)
 end
 tick(126)
 local function info()
  local data=packets.b
  local stage=buffer.readu8(data,12)
  return V(buffer.readi16(data,4)/100,3,buffer.readi16(data,6)/100),stage
 end
 local pos,stage=info()
 print("After vault",pos,stage)
 assert(stage==0 and pos.Z<27 and pos.Z>18)
 local pr=front[if pos.X>0 then 1 else 2]
 assert(pr.Enabled and pr.Parent.Brett1.Transparency==1)
 p.root.Position=pr.Parent.Position+V(0,2,-3)
 pr.Triggered.f(p)
 assert(pr.Parent.Brett1.Transparency==0 and current[p].credits==100)
 print("Repair after exit OK")
 p.root.Position=V(0,3.8,9)
 local head=p.Character:FindFirstChild("Head").Position
 local dir=(pos-head-V(0,4,0)).Unit
 act("orb",dir) tick(22)
 assert(#log.pulse==1)
 print("Orb hit",table.unpack(log.pulse[1]))
 assert(log.pulse[1][3]>=1 and current[p].credits==100+35*current[p].kills and current[p].kills>=1)
end
run(true)
