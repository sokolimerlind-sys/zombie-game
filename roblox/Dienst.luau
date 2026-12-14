local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Market=game:GetService("MarketplaceService")
local Http=game:GetService("HttpService")
local Rep=game:GetService("ReplicatedStorage")
local Physics=game:GetService("PhysicsService")
local P=require(Rep.Plan)
-- Realistische Hülle: hochgeladenes Modell laden, falls eingetragen (sonst nichts)
task.spawn(function()
 local ok,H=pcall(function() return require(Rep:WaitForChild("Huelle",10)) end)
 if ok and type(H)=="table" and H.loadServer then H.loadServer(P) end
end)
local Regie=require(Rep.Regie)
local Store=require(script.Parent.Kasse)
local map=workspace.Klinik13
local nav=require(script.Parent.Wege).new(map)
local event,move=Rep.Funk,Rep.Bewegung
local demo=Run:IsStudio()
local db=if demo then nil else game:GetService("DataStoreService"):GetDataStore("Klinik13_Konto_1")
local store=Store.new(db,demo)
local V=Vector3.new
local function clock() return workspace:GetServerTimeNow() end
local function tell(s,action,...)
 if s.live then event:FireClient(s.p,action,...) end
end
local function all(action,...) event:FireAllClients(action,...) end
local haunt
local function toast(s,text) tell(s,"note",text) end
local sessions,infected,gates,opened,available={},{},{},{},{[1]=true}
-- Power-ups wirken für das ganze Team
local boosts={kill=0,cash=0}
local drops,dropSerial,sinceDrop={},0,0
local phase,wave,untilTime="lobby",0,0
-- Horror-Regie: eigener Zufall, nächstes Ereignis nach P.spookGap Sekunden
local spookRoll=Regie.rng(os.time())
local spookAt,lastSpook=0,nil
local remaining,total,count,serial=0,0,0,0
local spawnTimer,hpBase,speedBase,cycle=0,0,0,0
local product,loading,transactions=nil,true,0
local hitFilter=RaycastParams.new()
hitFilter.FilterType=Enum.RaycastFilterType.Include
hitFilter.FilterDescendantsInstances={map}
hitFilter.IgnoreWater=true
local function clear(a,b)
 return not workspace:Raycast(a,b-a,hitFilter)
end
local function balance(s,w)
 if not w or (s.wallet and s.wallet.revision>w.revision) then return end
 s.wallet=w
 s.best=math.max(w.best,s.best)
end
local function save(s)
 local reached=s.best
 if reached<1 or (s.wallet and reached<=s.wallet.best) then return end
 balance(s,store:save(s.p.UserId,reached))
end
local function reset(s)
 s.orbs=P.stock s.nextOrb=0 s.credits=P.startCredits s.kills=0 s.perks={} s.owned=table.create(#P.guns,false) s.owned[1]=true
 s.running=false s.diving=0 s.nextDive=0
 s.gun=1 s.level=0 s.hp=100 s.max=100
 s.ammo={} for i,g in P.guns do s.ammo[i]={mag=g.mag,res=g.reserve} end
 s.reloading=0 s.reloadGun=0 s.nextStab=0
 s.headshots=0 s.stabs=0 s.earned=0 s.paid=false s.deaths=0
 s.lastHit=0 s.lastShot=0 s.nextFire=0
end
local function population()
 local n,living=0,0
 for _,s in sessions do n+=1 if s.alive then living+=1 end end
 return n,living
end
local boxIndex=1
local unlocked
local function state(s)
 local _,living=population()
 local am=s.ammo[s.gun]
 tell(s,"state",{mag=am.mag,res=am.res,cap=P.guns[s.gun].mag,reloading=s.reloading,reloadGun=s.reloadGun,boosts=boosts,
  skin=s.skin or "std",skins=unlocked(s),headshots=s.headshots,stabs=s.stabs,earned=s.earned,paid=s.paid,phase=phase,wave=wave,ends=untilTime,left=count+remaining,total=total,credits=s.credits,orbs=s.orbs,nextOrb=s.nextOrb,kills=s.kills,
  hp=math.ceil(s.hp),max=s.max,alive=s.alive,gun=s.gun,owned=s.owned,level=s.level,
  perks=s.perks,best=s.best,living=living,protect=s.protect or 0,demo=demo,product=product,ready=s.wallet~=nil,
  tokens=s.wallet and s.wallet.tokens or 0,busy=s.busy,loading=s.spawning==true,opened=opened,boxIndex=boxIndex,running=s.running,nextDive=s.nextDive})
end
local function broadcast() for _,s in sessions do state(s) end end
-- Bestenlisten: weltweit über OrderedDataStores, getrennt nach Läufen ohne und mit gekaufter Wiederbelebung.
-- Im Studio bleiben sie im Speicher des Servers.
local boardStores=nil
if not demo then
 local ok,a,b=pcall(function()
  local DS=game:GetService("DataStoreService")
  return DS:GetOrderedDataStore("Klinik13_Legit_1"),DS:GetOrderedDataStore("Klinik13_Kauf_1")
 end)
 if ok and a and b then boardStores={legit=a,paid=b} end
end
local boardMemory,names={legit={},paid={}},{}
local function nameOf(id)
 if names[id] then return names[id] end
 local ok,n=pcall(function() return Players:GetNameFromUserIdAsync(id) end)
 names[id]=if ok and n then n else "Spieler"
 return names[id]
end
local function record(s)
 local waves=math.max(0,wave-1)
 local fresh=s.kills-(s.tallied or 0)
 s.tallied=s.kills
 if fresh>0 then task.spawn(function() balance(s,store:tally(s.p.UserId,fresh)) end) end
 if waves==0 and s.kills==0 then return end
 local key=if s.paid then "paid" else "legit"
 local value=waves*100000+math.min(99999,s.kills)
 local id=s.p.UserId
 names[id]=s.p.DisplayName
 boardMemory[key][id]=math.max(boardMemory[key][id] or 0,value)
 if boardStores then
  pcall(function() boardStores[key]:UpdateAsync(tostring(id),function(old) return math.max(old or 0,value) end) end)
 end
end
local function top(key)
 local out={}
 if boardStores then
  local ok,pages=pcall(function() return boardStores[key]:GetSortedAsync(false,10) end)
  if ok and pages then
   for _,row in pages:GetCurrentPage() do
    local id=tonumber(row.key)
    table.insert(out,{name=if id then nameOf(id) else "?",waves=row.value//100000,kills=row.value%100000,id=id})
   end
   return out
  end
 end
 local list={}
 for id,v in boardMemory[key] do table.insert(list,{id=id,v=v}) end
 table.sort(list,function(a,b) return a.v>b.v end)
 for i=1,math.min(10,#list) do
  local r=list[i]
  table.insert(out,{name=names[r.id] or "Spieler",waves=r.v//100000,kills=r.v%100000,id=r.id})
 end
 return out
end
local function score()
 local legit,paid=top("legit"),top("paid")
 for _,s in sessions do
  tell(s,"score",{waves=math.max(0,wave-1),kills=s.kills,headshots=s.headshots,stabs=s.stabs,earned=s.earned,
   deaths=(if s.wallet then s.wallet.deaths or 0 else 0),paid=s.paid,legit=legit,bought=paid})
 end
end
-- Skins: freigespielt (Wellen, Kills) oder per Game Pass gekauft
function unlocked(s)
 local list={}
 local w=s.wallet
 for _,k in P.skins do
  local ok=true
  if k.need then
   if k.need.waves then ok=math.max(w and w.best or 0,s.best)>=k.need.waves
   elseif k.need.kills then ok=(w and w.kills or 0)+s.kills-(s.tallied or 0)>=k.need.kills end
  elseif k.robux then ok=s.passes~=nil and s.passes[k.id]==true end
  if ok then list[k.id]=true end
 end
 return list
end
local function access()
 available={[1]=true}
 for j=1,#P.rooms do
  for i,v in P.doors do
   if opened[i] and (available[v.a] or available[v.b]) then available[v.a]=true available[v.b]=true end
  end
 end
 nav:build(opened)
 for _,s in sessions do s.flow=nil end
end
local function gate(i,yes)
 opened[i]=yes
 local g=gates[i]
 for _,o in g.model:GetDescendants() do
  if o:IsA("BasePart") then
   o.Transparency=yes and 1 or 0
   if o.Name=="Tor" then o.CanCollide=not yes o.CanQuery=not yes end
  elseif o:IsA("SurfaceGui") then o.Enabled=not yes end
 end
 g.prompt.Enabled=not yes
end
local function active(s)
 return s and s.live and s.alive and (phase=="fight" or phase=="pause")
end
local function permitted(s,o)
 if not active(s) or not s.root or (s.root.Position-o.Position).Magnitude>11 then return false end
 if clock()-(s.purchase or 0)<.42 then return false end
 s.purchase=clock()
 return true
end
local function spend(s,c)
 if s.credits<c then toast(s,"Dir fehlen "..(c-s.credits).." CR") return false end
 s.credits-=c
 return true
end
local function prompt(o,title,text)
 local pr=Instance.new("ProximityPrompt")
 pr.ObjectText=title
 pr.ActionText=text
 pr.RequiresLineOfSight=false
 pr.HoldDuration=.28
 pr.MaxActivationDistance=9
 pr.KeyboardKeyCode=Enum.KeyCode.E
 pr.GamepadKeyCode=Enum.KeyCode.ButtonX
 pr.Parent=o
 return pr
end
for i,v in P.doors do
 local g=map.Schleusen[tostring(i)]
 local pr=prompt(g.Tor,"Schleuse "..i,"Öffnen  ·  "..v.price.." CR")
 gates[i]={model=g,prompt=pr}
 pr.Triggered:Connect(function(p)
  local s=sessions[p]
  if opened[i] or not permitted(s,g.Tor) or not spend(s,v.price) then return end
  gate(i,true) access()
  all("note","Schleuse "..i.." geöffnet  ·  "..p.DisplayName)
  broadcast()
 end)
end
for _,m in P.machines do
 local o=map.Automaten[m.id].Kern
 local pr=prompt(o,m.name.."  /  "..m.desc,if m.id=="forge" then "Verstärken" else m.price.." CR")
 pr.Triggered:Connect(function(p)
  local s=sessions[p]
  if not permitted(s,o) or not available[m.room] then return end
  local info=m.name
  if m.gun then
   local am=s.ammo[m.gun]
   if s.owned[m.gun] then
    -- Munition nachkaufen: halber Preis
    if am.mag>=P.guns[m.gun].mag and am.res>=P.guns[m.gun].reserve then toast(s,"Munition ist voll") return end
    if not spend(s,math.floor(m.price/2)) then return end
    info=m.name.."  ·  Munition aufgefüllt"
   elseif not spend(s,m.price) then return end
   s.owned[m.gun]=true s.gun=m.gun s.reloading=0
   am.mag=P.guns[m.gun].mag am.res=P.guns[m.gun].reserve
  elseif m.id=="forge" then
   local cost=P.price(s.level)
   if not spend(s,cost) then return end
   s.level+=1
   info="Resonanz "..s.level.."  ·  Alle Waffen verstärkt"
  else
   if s.perks[m.id] then toast(s,m.name.." ist schon aktiv") return end
   if not spend(s,m.price) then return end
   s.perks[m.id]=true
   if m.id=="vital" then s.max=180 s.hp=180 end
   if m.id=="sprint" then s.hum.WalkSpeed=if s.running then 31 else 23 end
  end
  tell(s,"reward",info) state(s)
 end)
end
-- Die Fundsache nutzt ausschließlich erspielte Credits. Ein Team teilt eine aktive Truhe.

local pads={}
local roll=nil
local nextBoxAt=0
local function relocate(index)
 boxIndex=index
 for i,pad in pads do
  local visible=i==index
  pad.pr.Enabled=visible and not roll
  for _,o in pad.model:GetDescendants() do
   if o:IsA("BasePart") then o.Transparency=if visible then 0 else 1
   elseif o:IsA("SurfaceGui") or o:IsA("Light") then o.Enabled=visible end
  end
 end
end
local function finishBox(t)
 if not roll or t<roll.ends then return end
 local r=roll
 roll=nil
 if r.result==0 then
  local dest=P.relocate(r.index,available)
  relocate(dest)
  broadcast()
  all("note","Flick verschwindet  /  Kiste jetzt in "..P.rooms[P.boxes[dest].room].name)
 else pads[boxIndex].pr.Enabled=true end
end
for i,b in P.boxes do
 local model=map.Fundstellen[tostring(i)].Truhe
 local o=model.Kern
 local pr=prompt(o,"Fundsache 13  ·  12 % Bär","Ziehen  /  "..P.boxCost.." CR")
 pr.MaxActivationDistance=7
 pr.HoldDuration=.42
 pads[i]={model=model,pr=pr}
 pr.Triggered:Connect(function(player)
  local s=sessions[player]
  local t=clock()
  if i~=boxIndex or roll or t<nextBoxAt or not permitted(s,o) then return end
  if (s.root.Position-o.Position).Magnitude>8 or P.room(s.root.Position.X,s.root.Position.Z)~=b.room then return end
  if not spend(s,P.boxCost) then return end
  local result=P.draw(math.random(100))
  local duplicate=result>0 and s.owned[result]
  local payout=if result==0 then P.boxCost elseif duplicate then 375 else 0
  s.credits+=payout
  pr.Enabled=false
  roll={index=i,result=result,ends=t+3.45,reveal=t+1.4}
  nextBoxAt=roll.ends+.2
  all("draw",i,result,t,player.UserId,payout)
  if result~=0 then
   s.owned[result]=true
   s.gun=result s.reloading=0
   s.ammo[result]={mag=P.guns[result].mag,res=P.guns[result].reserve}
  end
  state(s)
 end)
end
relocate(1)
local windows={}
for _,name in {"Sperrgitter","Sichtstrahl"} do
 if not Physics:IsCollisionGroupRegistered(name) then Physics:RegisterCollisionGroup(name) end
end
Physics:CollisionGroupSetCollidable("Sperrgitter","Sichtstrahl",false)
hitFilter.CollisionGroup="Sichtstrahl"
local function boards(w,n)
 w.amount=n
 for i=1,P.planks do
  local board=w.obj["Brett"..i]
  local transparency=if i<=n then 0 else 1
  board.Transparency=transparency
  for _,o in board:GetChildren() do o.Transparency=transparency end
 end
 w.prompt.ObjectText="Isolation "..w.obj.Name.."   /   "..n.." von "..P.planks
 w.prompt.Enabled=n<P.planks and w.busy==nil
end
local function resetWindows()
 for _,w in windows do
  w.busy=nil w.touch=0 w.freeAt=0
  boards(w,2)
 end
end
for _,o in map.Zugaenge:GetChildren() do
 local pr=prompt(o,"","Brett anbringen")
 pr.HoldDuration=.72 pr.MaxActivationDistance=7
 local w={obj=o,prompt=pr,room=o:GetAttribute("Room"),dir=-o.CFrame.LookVector}
 table.insert(windows,w)
 local guard=Instance.new("Part")
 guard.Name="Spielergrenze" guard.Anchored=true guard.Transparency=1
 guard.Size=V(7.7,7,.35) guard.CFrame=o.CFrame*CFrame.new(0,4.55,-.95)
 guard.CollisionGroup="Sperrgitter" guard.Parent=o
 pr.Triggered:Connect(function(player)
  local s=sessions[player]
  if w.busy or w.amount>=P.planks or not available[w.room] or clock()<w.touch then return end
  if not s or not s.root or (s.root.Position-o.Position).Magnitude>8 or not permitted(s,o) then return end
  w.touch=clock()+.68
  w.freeAt=math.max(w.freeAt,w.touch+.06)
  boards(w,w.amount+1)
  all("wood",o["Brett"..w.amount].CFrame,true)
 end)
end
resetWindows()
local function release(e)
 if e.window then
  local w=e.window
  w.busy=nil e.window=nil e.stage=0 w.freeAt=clock()+1.12
  boards(w,w.amount)
 end
end
local orbs={}
local function setSpeed(s)
 if not s.hum or not s.alive then return end
 local speed=if s.perks.sprint then 23 else 17
 s.hum.WalkSpeed=if s.running then speed+8 else speed
end
local function dive(s)
 local root=s.root
 local t=clock()
 if not root or not s.running or not active(s) or s.spawning or t<s.nextDive then return end
 local h=root.AssemblyLinearVelocity
 local motion=V(h.X,0,h.Z)
 if motion.Magnitude<8 or math.abs(h.Y)>6 then return end
 local ahead=motion.Unit
 if not workspace:Raycast(root.Position,V(0,-5,0),hitFilter) then return end
 local obstruction=workspace:Blockcast(CFrame.new(root.Position),V(2.4,3.8,2.4),ahead*14,hitFilter)
 local room=if obstruction then math.max(0,obstruction.Distance-1.6) else 14
 if room<4 then toast(s,"Zu wenig Platz für den Sprung") return end
 s.nextDive=t+3.2
 s.diving=t+.68
 s.nextFire=math.max(s.nextFire,t+.68)
 all("dive",s.p.UserId,t,ahead*math.min(39,room/.29)+V(0,28,0))
 state(s)
end

access()
Players.CharacterAutoLoads=false
if not Physics:IsCollisionGroupRegistered("KlinikTeam") then Physics:RegisterCollisionGroup("KlinikTeam") end
Physics:CollisionGroupSetCollidable("KlinikTeam","KlinikTeam",false)
if not Physics:IsCollisionGroupRegistered("Sturz") then Physics:RegisterCollisionGroup("Sturz") end
Physics:CollisionGroupSetCollidable("Sturz","Sturz",false)
Physics:CollisionGroupSetCollidable("Sturz","KlinikTeam",false)
local function down(s)
 if not s.alive then return end
 task.spawn(function() balance(s,store:died(s.p.UserId)) end)
 s.running=false s.alive=false s.hp=0 s.flow=nil
 if s.hum and s.hum.Health>0 then s.hum.Health=0 end
 state(s)
end
local function place(s,protect)
 s.hp=s.max s.reloading=0 s.flow=nil s.running=false s.diving=0
 s.protect=clock()+protect
 s.lastHit=0
 if s.root and s.root.Parent and s.hum and s.hum.Health>0 then
  s.root.CFrame=CFrame.new(0,3.8,9)*CFrame.Angles(0,math.pi,0)
  s.hum.WalkSpeed=if s.perks.sprint then 23 else 17
 end
end
local function spawnPlayer(s,protect,spent)
 if not s.live or s.spawning then return end
 s.spawning=true
 s.alive=true
 place(s,protect)
 task.spawn(function()
  local ok,err=pcall(function() s.p:LoadCharacterAsync() end)
  s.spawning=false
  if not s.live then return end
  if not ok then
   warn(err) s.alive=false
   if spent then balance(s,store:credit(s.p.UserId,"refund-"..spent)) end
   toast(s,"Figur konnte nicht geladen werden.")
  else
   place(s,protect)
  end
  state(s)
 end)
end
local function start()
 if transactions>0 then return end
 cycle+=1
 orbs={} resetWindows()
 boosts={kill=0,cash=0} drops={} sinceDrop=0
 roll=nil nextBoxAt=0 relocate(1)
 wave=0 phase="pause" untilTime=clock()+7
 infected={} count=0 remaining=0 total=0
 for i in P.doors do gate(i,false) end
 access()
 for _,s in sessions do
  reset(s)
  if s.root and s.root.Parent and s.hum.Health>0 then
   s.alive=true place(s,8)
  else spawnPlayer(s,8) end
 end
 all("clear") broadcast()
end
local function join(p)
 if sessions[p] then return end
 local s={live=true,p=p,alive=false,best=0,passes={},skin="std"}
 sessions[p]=s
 reset(s)
 if not demo then
  task.spawn(function()
   for _,k in P.skins do
    if k.pass and k.pass>0 then
     local ok,has=pcall(function() return Market:UserOwnsGamePassAsync(p.UserId,k.pass) end)
     if ok and has then s.passes[k.id]=true end
    end
   end
   state(s)
  end)
 end
 p.CharacterAdded:Connect(function(c)
  local h=c:WaitForChild("Humanoid",12)
  local r=c:WaitForChild("HumanoidRootPart",12)
  if not s.live or not h or not r or c~=p.Character then return end
  s.root=r s.hum=h
  h.JumpHeight=0 h.JumpPower=0 h.WalkSpeed=if phase=="lobby" then 0 elseif s.perks.sprint then 23 else 17
  local function collision(o) if o:IsA("BasePart") then o.CollisionGroup="KlinikTeam" end end
  for _,o in c:GetDescendants() do collision(o) end
  c.DescendantAdded:Connect(collision)
  h.Died:Connect(function() if s.hum==h and s.live and not s.spawning then down(s) end end)
 end)
 task.spawn(function() balance(s,store:update(p.UserId)) state(s) end)
 if phase=="lobby" or phase=="over" then
  s.spawning=true
  task.spawn(function()
   pcall(function() p:LoadCharacterAsync() end)
   s.spawning=false
   if s.live then
    if phase=="pause" or phase=="fight" then s.alive=true place(s,6)
    elseif s.hum then s.hum.WalkSpeed=0 end
    state(s)
   end
  end)
 else
  s.credits+=math.min(1200,110*wave)
  spawnPlayer(s,7)
 end
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(p)
 local s=sessions[p]
 if not s then return end
 s.live=false sessions[p]=nil
 if phase=="fight" or phase=="pause" then record(s) end
 if not next(sessions) then
  resetWindows() orbs={} drops={}
  phase="lobby" wave=0 count=0 infected={} remaining=0 spookAt=0
  for i in P.doors do gate(i,false) end
  access()
 end
 save(s)
end)
for _,p in Players:GetPlayers() do join(p) end
game:BindToClose(function()
 local pending=0
 for _,s in sessions do pending+=1 task.spawn(function() save(s) pending-=1 end) end
 local stop=clock()+18
 while pending>0 and clock()<stop do task.wait(.1) end
end)
if not demo then
 Market.ProcessReceipt=function(receipt)
  for _=1,60 do if not loading then break end task.wait(.1) end
  if not product or receipt.ProductId~=product then return Enum.ProductPurchaseDecision.NotProcessedYet end
  local result=store:credit(receipt.PlayerId,tostring(receipt.PurchaseId))
  if not result then return Enum.ProductPurchaseDecision.NotProcessedYet end
  local s=sessions[Players:GetPlayerByUserId(receipt.PlayerId)]
  if s then balance(s,result) state(s) toast(s,"Wiederbelebung gutgeschrieben") end
  return Enum.ProductPurchaseDecision.PurchaseGranted
 end
 Market.PromptGamePassPurchaseFinished:Connect(function(p,pass,bought)
  local s=sessions[p]
  if not s or not bought then return end
  for _,k in P.skins do
   if k.pass==pass then s.passes[k.id]=true s.skin=k.id toast(s,"Skin freigeschaltet  ·  "..k.name) end
  end
  state(s)
 end)
 task.spawn(function()
  repeat
   local ok,id=pcall(Store.resolve,Market,P.product)
   loading=false
   if ok and id then product=id broadcast() break end
   task.wait(90)
  until false
 end)
end
local function revive(s,action)
 if s.alive or s.spawning or phase=="lobby" or s.busy or (action=="buy" and clock()-(s.shopTime or 0)<.8) then return end
 s.shopTime=clock()
 if not s.wallet then balance(s,store:update(s.p.UserId)) state(s) return end
 if action=="buy" then
  if s.wallet.tokens>0 then return end
  if demo then
   balance(s,store:credit(s.p.UserId,Http:GenerateGUID(false)))
   toast(s,"Studio-Test  ·  0 Robux")
  elseif product then
   local ok=pcall(function() Market:PromptProductPurchase(s.p,product) end)
   if not ok then toast(s,"Shop derzeit nicht erreichbar") end
  end
  state(s)
  return
 end
 if s.wallet.tokens<1 then return end
 transactions+=1 s.busy=true state(s)
 local guid=Http:GenerateGUID(false)
 local result=store:redeem(s.p.UserId,guid)
 if not result then task.wait(.7) result=store:redeem(s.p.UserId,guid) end
 transactions-=1 s.busy=false
 balance(s,result)
 if not result or result.last~=guid then toast(s,"Bitte erneut versuchen") state(s) return end
 if not s.live or s.alive then
  store:credit(s.p.UserId,"refund-"..guid)
  return
 end
 -- Ab jetzt zählt der Lauf für die Bestenliste "Mit Käufen"
 s.paid=true
 if phase=="over" then phase=if count+remaining>0 then "fight" else "pause" untilTime=clock()+6 end
 spawnPlayer(s,7,guid)
 broadcast()
end
-- Power-ups: schweben am Ort des Abschusses und verschwinden nach 27 Sekunden
local function spawnDrop(x,z)
 dropSerial+=1 sinceDrop=0
 local d=P.drops[math.random(#P.drops)]
 local o={id=dropSerial,kind=d.id,pos=V(x,2.6,z),ends=clock()+27}
 table.insert(drops,o)
 all("power",o.id,d.id,o.pos,o.ends)
end
-- opts: head (Kopftreffer), blast (Granate), power (Wucht) – die Clients reißen damit Gliedmaßen ab
local function damage(s,e,amount,dir,opts)
 if not infected[e.id] then return 0 end
 e.hp-=amount
 if e.hp>0 then return 0 end
 local outside=e.window~=nil and e.stage<101
 release(e)
 infected[e.id]=nil count-=1
 s.kills+=1
 local cash=P.rewards[e.kind]*(if clock()<boosts.cash then 2 else 1)
 s.credits+=cash s.earned+=cash
 if s.perks.heal and s.alive then s.hp=math.min(s.max,s.hp+12) end
 sinceDrop+=1
 if P.dropChance>0 and not outside and phase=="fight" and #drops<P.dropLimit and (sinceDrop>34 or math.random()<P.dropChance) then spawnDrop(e.x,e.z) end
 all("drop",e.id,V(e.x,3,e.z),e.kind,dir,opts or {})
 return cash
end
local function collect(s,o)
 local t=clock()
 local d=P.drops[1]
 for _,x in P.drops do if x.id==o.kind then d=x end end
 all("unpower",o.id,true,d.id,s.p.DisplayName)
 if d.id=="ammo" then
  for _,q in sessions do
   for i,g in P.guns do if q.owned[i] then q.ammo[i].mag=g.mag q.ammo[i].res=g.reserve end end
   q.reloading=0 q.orbs=P.limit
  end
 elseif d.id=="boards" then
  for _,w in windows do
   if not w.busy and w.amount<P.planks and available[w.room] then boards(w,P.planks) end
  end
  for _,q in sessions do q.credits+=200 q.earned+=200 end
 elseif d.id=="kill" then boosts.kill=t+P.boostTime
 elseif d.id=="double" then boosts.cash=t+P.boostTime
 elseif d.id=="purge" then
  local list={}
  for _,e in infected do table.insert(list,e) end
  local here=s.root and s.root.Position or V()
  for _,e in list do
   local off=V(e.x-here.X,0,e.z-here.Z)
   damage(s,e,1e9,if off.Magnitude>.01 then off.Unit else V(0,0,1),{blast=math.random()<.5,power=1.4})
  end
  for _,q in sessions do q.credits+=400 q.earned+=400 end
 end
 broadcast()
end
local function pickup(t)
 for i=#drops,1,-1 do
  local o=drops[i]
  if t>o.ends then table.remove(drops,i) all("unpower",o.id,false) continue end
  for _,s in sessions do
   if s.alive and s.root then
    local q=s.root.Position
    if (V(q.X,0,q.Z)-V(o.pos.X,0,o.pos.Z)).Magnitude<3.8 then
     table.remove(drops,i)
     collect(s,o)
     break
    end
   end
  end
 end
end
local function center(e)
 local u=math.clamp((e.stage-101)/154,0,1)
 return V(e.x,3+2.39*math.sin(math.pi*u)^2,e.z)
end
local function castOrb(s,dir)
 local t=clock()
 if phase~="fight" or not active(s) or s.spawning or not s.root or s.orbs<=0 or t<s.nextOrb or t<s.diving then return end
 if typeof(dir)~="Vector3" or not (math.abs(dir.Magnitude-1)<.01) then return end
 local head=s.p.Character and s.p.Character:FindFirstChild("Head")
 if not head then return end
 s.orbs-=1 s.nextOrb=t+1.1
 local start=head.Position
 local forward=dir.Unit
 local endpoint=start
 local points={start}
 for i=1,16 do
  local q=i/16
  local p=start+forward*36*q+V(0,6*q-14*q*q,0)
  local v=p-endpoint
  local wall=workspace:Raycast(endpoint,v,hitFilter)
  endpoint=if wall then endpoint+v.Unit*math.max(0,wall.Distance-.24) else p
  table.insert(points,endpoint)
  if wall then break end
 end
 local duration=(#points-1)*.043
 table.insert(orbs,{endTime=t+duration+.25,pos=endpoint,s=s})
 all("orb",points,t,duration)
 state(s)
end
local function pulse(t)
 for i=#orbs,1,-1 do
  local o=orbs[i]
  if t<o.endTime then continue end
  table.remove(orbs,i)
  local s=o.s
  local cash,hits=0,0
  if s.live then
   for _,e in infected do
    local offset=center(e)-o.pos
    if offset.Magnitude<13 and clear(o.pos,center(e)) then
     hits+=1
     cash+=damage(s,e,math.floor(150*P.power(s.level)),if offset.Magnitude>.01 then offset.Unit else V(0,1,0),{blast=true,power=2.5})
    end
   end
   state(s)
  end
  all("pulse",o.pos,s.p.UserId,hits,cash)
 end
end
local function intersection(origin,ray,point,r)
 local delta=point-origin
 local dot=delta:Dot(ray)
 local disc=r*r-delta:Dot(delta)+dot*dot
 if disc<0 or dot<0 then return math.huge end
 return math.max(.02,dot-math.sqrt(disc))
end
local function zone(e,origin,ray,t,stamp)
 local pos,yaw,stage=V(e.x,0,e.z),e.yaw,e.stage
 if type(stamp)=="number" and stamp>=t-.28 and stamp<=t then
  for _,snap in e.history do
   if math.abs(stamp-snap.t)<.002 then
    pos=snap.pos yaw=snap.yaw stage=snap.stage break
   end
  end
 end
 local k=if e.kind==3 then 1.32 else 1
 local reach=if stage>0 then 0 else math.clamp((6.3-(pos-origin).Magnitude)/2.3,0,1)*math.max(0,math.sin(t*5.7+e.id))^2
 local torso,head,body=P.pose(e.id,e.kind,pos,yaw,t,stage,reach)
 local top=intersection(origin,ray,head.Position+head.UpVector*.05*k,.5*k)
 local chest=intersection(origin,ray,torso.Position+torso.UpVector*.85*k,.66*k)
 local belly=intersection(origin,ray,torso.Position+torso.UpVector*.2*k,.58*k)
 local legs=if e.kind==4 then body*CFrame.new(0,-.55,.6) else body*CFrame.new(0,-.9*k,0)
 local feet=if e.kind==4 then body*CFrame.new(0,-.7,1.75) else body*CFrame.new(0,-2*k,0)
 local thighs=intersection(origin,ray,legs.Position,.62*k)
 local shins=intersection(origin,ray,feet.Position,.6*k)
 local normal=math.min(chest,belly,thighs,shins)
 if top<normal then return top,true end
 return normal,false
end
-- Nachladen: Magazin aus der Reserve auffüllen; Schnellhand halbiert die Zeit
local function reload(s)
 if not active(s) or s.spawning or s.reloading>0 then return end
 local am,g=s.ammo[s.gun],P.guns[s.gun]
 if am.mag>=g.mag or am.res<=0 then return end
 s.reloadGun=s.gun
 s.reloading=clock()+g.reload*(if s.perks.frost then .5 else 1)
 state(s)
end
local function reloaded(s,t)
 if s.reloading<=0 or t<s.reloading then return end
 local am,g=s.ammo[s.reloadGun],P.guns[s.reloadGun]
 local take=math.min(g.mag-am.mag,am.res)
 am.mag+=take am.res-=take
 s.reloading=0
 state(s)
end
-- Messer: kurzer Stich in einem Kegel vor dem Spieler
local function stab(s,dir)
 local t=clock()
 if not active(s) or s.spawning or not s.root or t<s.nextStab or t<s.diving then return end
 if typeof(dir)~="Vector3" or dir.Magnitude<.01 then return end
 local fwd=V(dir.X,0,dir.Z)
 if fwd.Magnitude<.01 then return end
 fwd=fwd.Unit
 s.nextStab=t+P.knife.cooldown
 s.nextFire=math.max(s.nextFire,t+.35)
 s.reloading=0
 local here=s.root.Position
 local best,bd=nil,P.knife.range
 for _,e in infected do
  if e.window and e.stage<101 then continue end
  local off=V(e.x-here.X,0,e.z-here.Z)
  local d=off.Magnitude
  if d<bd and d>.01 and off.Unit:Dot(fwd)>.55 then best=e bd=d end
 end
 all("stab",s.p.UserId,if best then center(best) else nil)
 if not best then state(s) return end
 local dmg=math.floor(P.knife.damage*P.power(s.level))*(if t<boosts.kill then 100 else 1)
 s.credits+=10 s.earned+=10
 if damage(s,best,dmg,fwd,{power=1.2})>0 then s.stabs+=1 end
 state(s)
end
local function emit(s,dir,stamp)
 if not active(s) or s.spawning or not s.root or typeof(dir)~="Vector3" or not (math.abs(dir.Magnitude-1)<.01) then return end
 local t=clock()
 if s.reloading>0 or t<s.nextFire then return end
 local am=s.ammo[s.gun]
 if am.mag<=0 then s.nextFire=t+.3 reload(s) return end
 local head=s.p.Character and s.p.Character:FindFirstChild("Head")
 if not head then return end
 local gun=P.guns[s.gun]
 local interval=gun.interval*(if s.perks.storm then .74 else 1)
 s.nextFire=math.max(t-.025,s.nextFire)+interval
 s.lastShot=t
 am.mag-=1
 local origin=head.Position
 local ray=dir.Unit
 local wall=workspace:Raycast(origin,ray*140,hitFilter)
 local dist=if wall then wall.Distance else 140
 local target=nil
 local endPoint=origin+ray*dist
 local critical=false
 for _,e in infected do
  local entry,headHit=zone(e,origin,ray,t,stamp)
  if entry<dist then
   dist=entry target=e endPoint=origin+ray*entry critical=headHit
  end
 end
 local dmg=math.floor(gun.damage*P.power(s.level))*(if t<boosts.kill then 1000 else 1)
 local direct=math.floor(dmg*(if critical then P.headMultiplier else 1))
 local cash=0
 local jumps={}
 if target then
  if critical then s.headshots+=1 end
  cash+=damage(s,target,direct,ray,{head=critical,power=if s.gun==3 then 2.2 elseif s.gun==6 then 1.8 elseif s.gun==1 or s.gun==4 then .9 else 1.3})
  if s.gun==2 or s.gun==3 or s.gun==7 then
   local source=center(target)
   for _,e in infected do
    if e~=target then
     local point=center(e)
     if (point-source).Magnitude<(if s.gun==2 then 13 elseif s.gun==7 then 6 else 9) and clear(source,point) then
      table.insert(jumps,point)
      cash+=damage(s,e,math.floor(dmg*.72),ray)
      if #jumps>=(if s.gun==2 then 2 elseif s.gun==7 then 3 else 7) then break end
     end
    end
   end
  end
 end
 all("beam",s.p.UserId,origin,endPoint,s.gun,s.level,jumps,target~=nil,cash,critical,direct,target and target.id)
 if am.mag==0 then reload(s) end
 state(s)
end
event.OnServerEvent:Connect(function(p,action,v,stamp)
 local s=sessions[p]
 if not s or type(action)~="string" then return end
 if action=="fire" then emit(s,v,stamp) return end
 if action=="orb" then castOrb(s,v) return end
 if action=="reload" then reload(s) return end
 if action=="stab" then stab(s,v) return end
 if action=="sprint" then
  if active(s) and type(v)=="boolean" and s.running~=v then s.running=v setSpeed(s) end
  return
 elseif action=="dive" then
  if clock()-(s.tryDive or 0)>.22 then s.tryDive=clock() dive(s) end
  return
 end
 if clock()-(s.last or 0)<.09 then return end
 s.last=clock()
 if action=="sync" then state(s)
 elseif action=="start" and (phase=="lobby" or phase=="over") and not s.spawning then start()
 elseif action=="swap" and active(s) then
  if type(v)=="number" and s.owned[v] then s.gun=v
  else
   for i=1,#P.guns do local k=(s.gun+i-1)%#P.guns+1 if s.owned[k] then s.gun=k break end end
  end
  s.reloading=0
  state(s)
 elseif action=="skin" then
  if type(v)=="string" and unlocked(s)[v] then s.skin=v state(s) end
 elseif action=="skinbuy" then
  local k=nil
  for _,x in P.skins do if x.id==v and x.robux then k=x end end
  if not k or s.passes[k.id] then return end
  if demo then
   s.passes[k.id]=true s.skin=k.id
   toast(s,"Studio-Test  ·  "..k.name.." für 0 Robux")
  elseif k.pass and k.pass>0 then
   local ok=pcall(function() Market:PromptGamePassPurchase(s.p,k.pass) end)
   if not ok then toast(s,"Shop derzeit nicht erreichbar") end
  else
   toast(s,"Dieser Skin ist im Shop noch nicht eingerichtet")
  end
  state(s)
 elseif action=="buy" or action=="use" then revive(s,action) end
end)
local function waveStart()
 wave+=1
 local n=population()
 local oldTotal=total
 total,hpBase,speedBase=P.wave(wave,n)
 total=math.max(total,oldTotal+3)
 remaining=total
 phase="fight" spawnTimer=0
 all("round",wave)
 broadcast()
end
local function cleared()
 phase="pause" untilTime=clock()+11
 for _,s in sessions do
  local old=P.rank(s.best)
  s.best=math.max(s.best,wave)
  local rank=P.rank(s.best)
  local bonus=P.bonus(wave)
  s.orbs=math.min(P.limit,s.orbs+1)
  s.credits+=bonus
  if wave%5==0 then s.level+=1 end
  if not s.alive and not s.busy then spawnPlayer(s,14) end
  s.hp=s.max
  -- Notration: die Pistole hat nach jeder Welle wieder volle Reserve
  s.ammo[1].res=math.max(s.ammo[1].res,P.guns[1].reserve)
  if rank>old or wave%5==0 then task.spawn(save,s) end
  tell(s,"reward",if rank>old then "Abzeichen  ·  "..P.medals[rank][2].."  /  +1 Resonanz" elseif wave%5==0 then "+1 Resonanz  /  +250 CR" else "Welle geschafft  /  +60 CR")
 end
 broadcast()
end
local function addEnemy()
 local points,safe={},{}
 for _,w in windows do
  if available[w.room] and not w.busy and clock()>=w.freeAt then
   table.insert(points,w)
   local ok=true
   for _,s in sessions do if s.alive and s.root and (s.root.Position-w.obj.Position).Magnitude<15 then ok=false break end end
   if ok then table.insert(safe,w) end
  end
 end
 if #safe>0 then points=safe end
 if #points==0 then return false end
 local w=points[math.random(#points)]
 local roll=math.random()
 local kind=if wave%5==0 and remaining==total then 3 elseif wave>=3 and roll<.24 then 2 elseif wave>=4 and roll<.36 then 4 else 1
 local hp=math.floor(hpBase*(if kind==3 then 5 elseif kind==2 then .78 elseif kind==4 then .9 else 1))
 serial+=1
 local pos=w.obj.Position-w.dir*6.45
 local e={id=serial,x=pos.X,z=pos.Z,yaw=math.atan2(-w.dir.X,-w.dir.Z),hp=hp,max=hp,kind=kind,cool=0,
  speed=speedBase*(if kind==2 then 1.32 elseif kind==3 then .86 elseif kind==4 then .6 else 1),
  window=w,stage=1,enter=0,history={}}
 w.busy=serial w.prompt.Enabled=false
 infected[serial]=e
 count+=1 remaining-=1
 return true
end
local function enter(e,dt,t)
 local w=e.window
 local base=w.obj.Position-w.dir*.95
 local z
 e.enter+=dt
 if e.enter<.82 then
  e.stage=0
  z=-5.5+3.85*(e.enter/.82)
 elseif w.amount>0 then
  local period=if e.kind==3 then .46 elseif e.kind==2 then .76 else .96
  local progress=math.min(1,(e.enter-.82)/period)
  e.stage=1+math.floor(99*progress)
  z=-1.65+.61*progress^3
  if progress>=1 then
   local board=w.obj["Brett"..w.amount]
   boards(w,w.amount-1)
   all("wood",board.CFrame,false)
   e.enter=.82
  end
 else
  local u=math.clamp((e.enter-.82)/(e.kind==2 and .85 or 1.18),0,1)
  e.stage=101+math.floor(154*u)
  z=-1.65+5.25*u^1.52
  if u>=1 then
   release(e)
   e.cool=t+.44
  end
 end
 local v=base+w.dir*z
 e.x=v.X e.z=v.Z
end
local function hurt(s,e,t)
 if t<s.protect or t<e.cool then return end
 e.cool=t+1.15
 s.hp=math.max(0,s.hp-(if e.kind==3 then 33 elseif e.kind==4 then 14 else 18))
 s.lastHit=t
 tell(s,"hurt",V(e.x,3,e.z))
 if s.hp<=0 then down(s) else state(s) end
end
local function think(dt,t)
 local targets={}
 for _,s in sessions do
  if active(s) and not s.spawning and s.root and s.root.Parent then
   local v=s.root.Position
   local key=nav:nearest(v.X,v.Z)
   if not key or v.Y< -2 or v.Y>12 or not available[P.room(v.X,v.Z)] then
    s.root.CFrame=CFrame.new(0,3.8,9)*CFrame.Angles(0,math.pi,0)
    v=s.root.Position key=nav:nearest(v.X,v.Z)
   end
   if not s.flow or (s.flow.goal~=key and t>=(s.updateFlow or 0)) then
    s.flow=nav:flow(key) s.updateFlow=t+.28
   end
   table.insert(targets,s)
  end
 end
 for _,e in infected do
  if e.window then enter(e,dt,t) continue end
  local k=nav:nearest(e.x,e.z)
  local best,target=math.huge,nil
  for _,s in targets do
   local d=s.alive and s.flow and s.flow.d[k]
   if d and d<best then best=d target=s end
  end
  if target then
   -- Jeder Infizierte hat seine eigene Bahn: seitlicher Versatz, Schlenker, Tempo und kurze Aussetzer
   if not e.lane then
    e.lane=((e.id*.6180339)%1-.5)*2
    e.pace=.85+((e.id*.7548777)%1)*.3
    e.sway=.6+((e.id*.5698403)%1)*.9
   end
   local flow=target.flow
   local pos=target.root.Position
   local dx,dz=pos.X-e.x,pos.Z-e.z
   local dist=math.sqrt(dx*dx+dz*dz)
   local direct=dist<16 and clear(V(e.x,1.25,e.z),V(pos.X,1.25,pos.Z))
   if not direct then
    -- ein paar Felder vorausschauen, statt Feld für Feld zu laufen
    if t>(e.aimT or 0) or e.aimFrom~=k or e.aimFlow~=flow then
     local n=k
     for _=1,3 do
      local nx=flow.next[n]
      if not nx or nx==n then break end
      local q=nav.points[nx]
      if not clear(V(e.x,1.25,e.z),V(q.x,1.25,q.z)) then break end
      n=nx
     end
     e.aimN=if n==k then flow.next[k] else n
     e.aimFrom=k e.aimFlow=flow e.aimT=t+.3
    end
    local step=nav.points[e.aimN]
    dx,dz=step.x-e.x,step.z-e.z
   end
   local length=math.sqrt(dx*dx+dz*dz)
   if length>.01 then
    local px,pz=-dz/length,dx/length
    local weave=e.lane*2.2*math.clamp((dist-3)/10,0,1)+math.sin(t*e.sway+e.id*1.7)*(if e.kind==2 then .6 else 1.4)
    dx+=px*weave dz+=pz*weave
    length=math.sqrt(dx*dx+dz*dz)
    e.yaw=math.atan2(-dx,-dz)
   end
   if dist<3.8 and direct then hurt(target,e,t) end
   local stalled=e.kind~=2 and dist>8 and math.sin(t*.41+e.id*2.3)>.94
   if not stalled and length>.04 and (not direct or dist>2.65) then
    local travel=math.min(e.speed*e.pace*dt,length)
    local ax,az=dx/length*travel,dz/length*travel
    local rx,rz=0,0
    for _,other in infected do
     if e~=other then
      local x,z=e.x-other.x,e.z-other.z
      local a=x*x+z*z
      if a<5.4 then
       if a<.0001 then x=math.cos(e.id) z=math.sin(e.id) a=1 end
       local w=(2.33-math.sqrt(a))*dt*2.7/math.sqrt(a)
       rx+=x*w rz+=z*w
      end
     end
    end
    local r=math.sqrt(rx*rx+rz*rz)
    if r>travel*.48 then rx*=travel*.48/r rz*=travel*.48/r end
    local function walkable(x,z)
     local cell=nav.points[nav:nearest(x,z)]
     return cell~=nil and math.abs(cell.x-x)<1 and math.abs(cell.z-z)<1
    end
    if walkable(e.x+ax+rx,e.z+az+rz) then ax+=rx az+=rz
    elseif not walkable(e.x+ax,e.z+az) then
     -- Der Schlenker würde in die Wand führen: dem Flussfeld folgen
     local st=nav.points[flow.next[k]]
     local fx,fz=st.x-e.x,st.z-e.z
     local fl=math.sqrt(fx*fx+fz*fz)
     if fl<.001 then fl=1 end
     ax=fx/fl*travel az=fz/fl*travel
    end
    e.x+=ax e.z+=az
   end
  end
 end
end
local function snapshot()
 local tm=clock()
 local b=buffer.create(count*13)
 local i=0
 for _,e in infected do
  buffer.writeu32(b,i,e.id)
  buffer.writei16(b,i+4,math.round(e.x*100))
  buffer.writei16(b,i+6,math.round(e.z*100))
  buffer.writei16(b,i+8,math.round(e.yaw*1000))
  buffer.writeu8(b,i+10,math.ceil(255*e.hp/e.max))
  buffer.writeu8(b,i+11,e.kind)
  buffer.writeu8(b,i+12,e.stage)
  table.insert(e.history,{t=tm,pos=V(e.x,0,e.z),yaw=e.yaw,stage=e.stage})
  if #e.history>4 then table.remove(e.history,1) end
  i+=13
 end
 move:FireAllClients(b,tm)
end
local acc,net,hud=0,0,0
-- Seltene, zufällige Spukereignisse im Raum eines lebenden Spielers
function haunt(t)
 if spookAt==0 then spookAt=t+Regie.gap(spookRoll())*.5 return end
 if t<spookAt then return end
 spookAt=t+Regie.gap(spookRoll())
 local alive={}
 for _,s in sessions do if s.alive and s.root then table.insert(alive,s) end end
 if #alive==0 then return end
 local s=alive[1+math.floor(spookRoll()*#alive)]
 local kind=Regie.pick(spookRoll(),lastSpook)
 lastSpook=kind
 all("spuk",kind,P.room(s.root.Position.X,s.root.Position.Z),math.floor(spookRoll()*1e6))
end
Run.Heartbeat:Connect(function(dt)
 if roll then finishBox(clock()) end
 if phase=="lobby" or phase=="over" then return end
 local t=clock()
 local n,living=population()
 if living==0 then
  if transactions>0 then return end
  phase="over" broadcast()
  for _,s in sessions do task.spawn(save,s) record(s) end
  task.spawn(score)
  return
 end
 for _,s in sessions do
  if s.alive then
   reloaded(s,t)
   if t-s.lastHit>5 then s.hp=math.min(s.max,s.hp+dt*9) end
  end
 end
 pulse(t)
 pickup(t)
 haunt(t)
 if phase=="pause" and t>=untilTime then waveStart() end
 if phase=="fight" then
  if remaining+count==0 and transactions==0 then cleared() return end
  spawnTimer-=dt
  if remaining>0 and count<math.min(40,14+2*wave+n*2) and spawnTimer<=0 then
   spawnTimer=if addEnemy() then math.max(.33,1.47-wave*.076)/math.sqrt(n) else .14
  end
  acc+=dt net+=dt
  if acc>=.05 then think(math.min(acc,.095),t) acc=0 end
  if net>=.08 then snapshot() net=0 end
 end
 hud+=dt
 if hud>.18 then broadcast() hud=0 end
end)
