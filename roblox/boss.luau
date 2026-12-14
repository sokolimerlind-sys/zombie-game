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
-- Zufällige Power-ups würden Credits und Kills verfälschen; sie werden unten eigens geprüft
P.dropChance=0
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
 local scores={}
 function ev:FireClient(p,action,m) if action=="state" then current[p]=m elseif action=="score" then scores[p]=m end end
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
 local market={prompts=0,PromptGamePassPurchaseFinished=signal()}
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
 assert(#front==2 and #log.wood==4 and current[p].credits==100)
 tick(91)
 assert(current[p].phase=="fight" and current[p].left==8 and current[p].hp==100)
 local function fight()
  if current[p].mag==0 and current[p].res==0 then act("swap") end
  local b=packets.b
  if b and buffer.len(b)>0 then
   local closest,dir=math.huge,nil
   for off=0,buffer.len(b)-13,13 do
    local aim=V(buffer.readi16(b,off+4)/100,if buffer.readu8(b,off+11)==4 then 1.1 else 3.3,buffer.readi16(b,off+6)/100)
    local delta=aim-p.Character:FindFirstChild("Head").Position
    if delta.Magnitude<closest and not env.workspace:Raycast(p.Character:FindFirstChild("Head").Position,delta) then closest=delta.Magnitude dir=delta.Unit end
   end
   if dir then act("fire",dir) end
  end
  tick(4)
 end
 tick(110)
 assert(#log.wood>=8 and log.wood[5][2]==false)
 local function aimed(head)
  local b=packets.b
  local x,z=buffer.readi16(b,4)*.01,buffer.readi16(b,6)*.01
  local id=buffer.readu32(b,0)
  local kind=buffer.readu8(b,11)
  local yaw=buffer.readi16(b,8)*.001
  local torso,h=P.pose(id,kind,V(x,0,z),yaw,t,buffer.readu8(b,12),0)
  local goal=if head then h.Position else torso.Position
  act("fire",(goal-p.Character:FindFirstChild("Head").Position).Unit)
  local hit=shots[#shots]
  print("zone check",id,buffer.readu8(b,12),head,hit[7],hit[9],hit[10])
  assert(hit[7] and hit[9]==head and hit[10]==(head and 90 or 40))
 end
 aimed(false) assert(current[p].kills==0)
 tick(5) aimed(true) assert(current[p].kills==1)
 tick(4) aimed(true) assert(current[p].kills==2)
 assert(front[1].Enabled or front[2].Enabled)
 act("orb",V(0,0,10)) assert(not log.orb)
 act("orb",V(0,0,-1)) act("orb",V(0,0,1))
 assert(current[p].orbs==1 and #log.orb==1)
 tick(24)
 assert(#log.pulse==1)
 act("orb",V(0,0,1))
 assert(current[p].orbs==0)
 tick(25)
 act("orb",V(0,0,1))
 assert(#log.orb==2)
 for _=1,220 do if current[p].phase=="pause" then break end fight() end
 assert(current[p].phase=="pause" and current[p].kills==8 and current[p].credits==440,"first wave "..current[p].kills.." "..current[p].phase)
 assert(current[p].orbs==1)
 p.root.Position=V(27,3,0)
 triggers[1].Triggered.f(p)
 assert(current[p].credits==440 and not current[p].opened[1])
 p.root.Position=V(0,3.8,9)
 for _=1,35 do tick(20) if current[p].phase=="over" then break end end
 assert(current[p].phase=="over","AI never reached player")
 act("buy")
 if not demo then
  assert(market.prompts==1)
  for j=1,3 do assert(market.ProcessReceipt({PlayerId=1,ProductId=256,PurchaseId="r13"})==r.Enum.ProductPurchaseDecision.PurchaseGranted) end
 end
 assert(current[p].tokens==1)
 tick(21) act("use")
 assert(current[p].alive and current[p].hp==100 and current[p].wave==2 and current[p].tokens==0)
 p.hum.Died.f()
 tick(3)
 assert(current[p].phase=="over")
 act("start")
 assert(current[p].credits==100 and current[p].orbs==2 and not current[p].opened[1] and current[p].wave==0)
 print("Wave, kills, door, death, revive, reset passed",demo)
 if demo then
  local function at(v,j)
   p.root.Position=V(v.x,3.8,v.z)
   tick(10)
   triggers[j].Triggered.f(p)
   p.root.Position=V(0,3.8,9)
  end
  local crawlers=0
  for wave=1,8 do
   tick(1)
   while current[p].phase=="pause" do tick(3) end
   assert(current[p].wave==wave)
   local boss=false
   for j=1,390 do
    if current[p].phase~="fight" then break end
    local b=packets.b
    if b then for k=0,buffer.len(b)-13,13 do if buffer.readu8(b,k+11)==3 then boss=true end if buffer.readu8(b,k+11)==4 then crawlers+=1 end end end
    fight()
   end
   print(wave,current[p].phase,current[p].credits,current[p].hp,current[p].kills,current[p].level,boss)
   assert(current[p].phase=="pause","wave failed")
   if wave==1 then assert(current[p].credits==440) end
   if wave==2 then assert(current[p].credits==885) at(P.doors[1],1) assert(current[p].credits==285 and current[p].opened[1]) end
   if wave==3 then assert(current[p].orbs==4) end
   if wave==4 then
    at(P.machines[7],#P.doors+7) assert(current[p].owned[3] and current[p].gun==3 and current[p].mag==6 and current[p].res==48)
    -- Nachladen: Schuss für Schuss bis leer, dann automatisch nachladen
    for _=1,6 do act("fire",V(0,0,-1)) tick(11) end
    assert(current[p].mag==0 and current[p].reloading>0,"auto reload "..current[p].mag)
    tick(60)
    assert(current[p].mag==6 and current[p].res==42 and current[p].reloading==0)
    act("swap",1) assert(current[p].gun==1)
   end
   if wave==5 then assert(boss and current[p].level==1 and current[p].best==5) end
  end
  -- Kriecher ab Welle 4, Spukereignisse selten und nie zweimal gleich hintereinander
  assert(crawlers>0,"no crawler spawned")
  local spooks=log.spuk or {}
  assert(#spooks>=2,"no spook events "..#spooks)
  for k=2,#spooks do assert(spooks[k][1]~=spooks[k-1][1],"same spook twice") end
  for _,e in spooks do assert(type(e[1])=="string" and P.rooms[e[2]] and type(e[3])=="number") end
  print("Crawler frames",crawlers,"spook events",#spooks)
  local function at(v,j)
   p.root.Position=V(v.x,3.8,v.z)
   tick(10)
   triggers[j].Triggered.f(p)
  end
  at(P.machines[1],#P.doors+1) assert(current[p].max==180 and current[p].perks.vital)
  local amounts={}
  for k=1,100 do local d=P.draw(k) amounts[d]=(amounts[d] or 0)+1 end
  for _,q in P.draws do assert(amounts[q[1]]==q[2]) end
  for i=1,90 do assert(P.relocate(1,{true})==2) end
  P.draw=function() return 0 end
  local credits=current[p].credits
  at(P.boxes[1],#P.doors+#P.machines+1)
  assert(current[p].credits==credits)
  tick(72)
  local dest=current[p].boxIndex
  print("After box",dest,credits,current[p].credits) assert(dest~=1)
  P.draw=function() return 7 end
  at(P.boxes[dest],#P.doors+#P.machines+dest)
  assert(current[p].credits==credits-750 and current[p].gun==7 and current[p].owned[7])
  tick(72)
  at(P.boxes[dest],#P.doors+#P.machines+dest)
  assert(current[p].credits==credits-1125)
  print("Teddy refund, relocation, draw table, new & duplicate rewards passed")
  -- Power-ups
  p.root.Position=V(0,3.8,9)
  P.dropChance=1
  for _=1,80 do if current[p].phase=="fight" then break end tick(3) end
  for _=1,300 do if log.power then break end fight() end
  assert(log.power,"no power-up")
  P.dropChance=0
  local pw=log.power[1]
  local credits=current[p].credits
  p.root.Position=V(pw[3].X,3.8,pw[3].Z)
  tick(2)
  assert(log.unpower and log.unpower[1][1]==pw[1] and log.unpower[1][2]==true and log.unpower[1][3]==pw[2],"pickup")
  print("Power-up",pw[2],credits,current[p].credits,current[p].boosts.kill>t,current[p].boosts.cash>t)
  if pw[2]=="boards" then assert(current[p].credits==credits+200) end
  if pw[2]=="purge" then assert(current[p].credits>=credits+400) end
  if pw[2]=="kill" then assert(current[p].boosts.kill>t) end
  if pw[2]=="double" then assert(current[p].boosts.cash>t) end
  if pw[2]=="ammo" then assert(current[p].mag==current[p].cap) end
  p.root.Position=V(0,3.8,9)
  -- Messer
  local stabbed=false
  for _=1,200 do
   local b=packets.b
   if b then
    for off=0,buffer.len(b)-13,13 do
     if buffer.readu8(b,off+12)==0 then
      local z=V(buffer.readi16(b,off+4)/100,3.8,buffer.readi16(b,off+6)/100)
      p.root.Position=z+V(0,0,2.5)
      local kills=current[p].kills
      tick(25)
      act("stab",V(0,0,-1))
      assert(log.stab and log.stab[#log.stab][1]==1)
      stabbed=current[p].kills>kills and current[p].stabs>=1
      break
     end
    end
   end
   if stabbed then break end
   tick(5)
  end
  assert(stabbed,"knife")
  p.root.Position=V(0,3.8,9)
  -- Skins
  -- Alle Skins außer dem Werkszustand kosten Robux, auch nach Welle 8 und 100+ Kills
  assert(current[p].skins.std and not current[p].skins.rust and not current[p].skins.bone and not current[p].skins.gold)
  act("skin","rust") tick(3) assert(current[p].skin=="std")
  act("skinbuy","rust") tick(3) assert(current[p].skin=="rust" and current[p].skins.rust)
  act("skin","gold") tick(3) assert(current[p].skin=="rust")
  act("skinbuy","gold") tick(3) assert(current[p].skin=="gold" and current[p].skins.gold)
  act("skin","std") tick(3) assert(current[p].skin=="std")
  -- Bestenliste beim Tod
  p.hum.Died.f()
  tick(3)
  assert(current[p].phase=="over" and scores[p])
  local sc=scores[p]
  print("Score",sc.waves,sc.kills,sc.headshots,sc.stabs,sc.deaths,#sc.legit,#sc.bought)
  assert(sc.waves>=8 and sc.kills==current[p].kills and sc.legit[1].waves==sc.waves and sc.deaths>=2 and #sc.bought==1)
  print("Power-ups, knife, skins and leaderboard passed")
  return
 end
 local ally=join(2)
 tick(150)
 ally.hum.Died.f()
 tick(5)
 assert(current[ally].alive==false and current[p].phase=="fight")
 for _=1,200 do if current[p].phase=="pause" then break end fight() end
 assert(current[ally].alive and current[p].phase=="pause")
 print("Team respawn passed")
end
run(true)
run(false)
