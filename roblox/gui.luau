local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local d=r.deserializePlace(fs.readFile("Nachtschicht-4-Blackout.rbxl"))
local user=r.Instance.new("Player")
user.Name="Tester"
local gui=r.Instance.new("PlayerGui")
gui.Parent=user
local size=r.Vector2.new(1200,720)
local function signal() return {Connect=function(self,f) self.f=f end} end
local sig=signal()
r.implementMethod("Instance","WaitForChild",function(o,k) return o[k] end)
r.implementMethod("Instance","GetPropertyChangedSignal",function() return sig end)
r.implementProperty("GuiObject","InputBegan",function() return signal() end)
r.implementProperty("GuiButton","Activated",function() return signal() end)
r.implementProperty("GuiObject","MouseEnter",function() return signal() end)
r.implementProperty("GuiObject","MouseLeave",function() return signal() end)
r.implementMethod("Sound","Play",function() end)
r.implementMethod("Workspace","GetServerTimeNow",function() return 100 end)
-- Lune kennt GetPivot/PivotTo nicht: Drehpunkt = erstes Teil
local function pivotPart(m) for _,o in m:GetDescendants() do if o:IsA("BasePart") then return o end end end
r.implementMethod("Model","GetPivot",function(m) local o=pivotPart(m) return if o then o.CFrame else r.CFrame.new() end)
r.implementMethod("Model","PivotTo",function(m,cf)
 local o=pivotPart(m) if not o then return end
 local base=o.CFrame
 for _,x in m:GetDescendants() do if x:IsA("BasePart") then x.CFrame=cf*base:Inverse()*x.CFrame end end
end)
r.implementMethod("Workspace","BulkMoveTo",function(_,parts,cf) assert(#parts==#cf) for i,p in parts do p.CFrame=cf[i] end end)
local ev={OnClientEvent=signal(),FireServer=function() end}
local mov={OnClientEvent=signal()}
local cam
local rep={Funk=ev,Bewegung=mov,Plan="Plan",Infizierte="Infizierte",Regie="Regie",WaitForChild=function(o,k) return o[k] end}
local char={Health=100}
local ply={Character={GetDescendants=function() return {} end,FindFirstChildOfClass=function() return char end,FindFirstChild=function() return {Position=r.Vector3.new(0,3,9)} end},WaitForChild=function() return gui end,UserId=1}
local services={ReplicatedStorage=rep,Players={LocalPlayer=ply,GetPlayerByUserId=function() return ply end},UserInputService={InputBegan=signal(),InputEnded=signal(),WindowFocusReleased=signal(),TouchEnabled=false,MouseEnabled=true},StarterGui={},TweenService={Create=function() return {Play=function() end} end},RunService={PreSimulation=signal(),BindToRenderStep=function(self,k,n,f) cam=f end},MarketplaceService={},Debris={AddItem=function() end}}
local env=table.clone(r)
-- Roblox rundet Pixel-Versätze selbst, Lune verlangt ganze Zahlen
env.UDim2=setmetatable({fromOffset=function(x,y) return r.UDim2.fromOffset(math.round(x),math.round(y)) end,
 new=function(a,b,c,d) return r.UDim2.new(a,math.round(b),c,math.round(d)) end},{__index=r.UDim2})
env.game={GetService=function(_,key) return services[key] or d:GetService(key) end}
env.workspace=d.Workspace
env.TweenInfo={new=function() end}
env.task={spawn=function() end,delay=function() end,wait=function() error("paused") end}
env.sizeMock=function() return size end
env.cameramock={CFrame=r.CFrame.new(),Focus=r.CFrame.new()}
env.clk=function() return 100 end
local mods={}
env.require=function(n) return mods[n] end
mods.Plan=luau.load(d.ReplicatedStorage.Plan.Source,{environment=env})()
for _,o in d.ReplicatedStorage:GetChildren() do if o:IsA("ModuleScript") and o.Name~="Plan" then mods[o.Name]=luau.load(o.Source,{environment=env})() end end
local P=mods.Plan
local src=d.StarterPlayer.StarterPlayerScripts.Visite.Source:gsub("overlay.AbsoluteSize","sizeMock()"):gsub("workspace.CurrentCamera","cameramock"):gsub("workspace:GetServerTimeNow%(%)","clk()"):gsub("o.Position.Y","o.CFrame.Position.Y"):gsub("o.Position.X","o.CFrame.Position.X"):gsub("o.Position.Z","o.CFrame.Position.Z")
local run=luau.load(src,{environment=env})
local ok,why=pcall(run)
if ok or not tostring(why):find("paused") then error(why) end
local t=100
for _,dims in {{1200,720},{375,720},{320,568},{640,315},{840,360},{428,802}} do
 size=r.Vector2.new(dims[1],dims[2])
 sig.f()
 local m={phase="lobby",wave=0,ends=100,left=0,total=0,credits=250,kills=0,hp=100,max=100,alive=false,mag=12,res=96,cap=12,reloading=0,reloadGun=1,skin="std",skins={std=true},boosts={kill=0,cash=0},headshots=0,stabs=0,earned=0,paid=false,gun=1,owned={true,false,false},level=0,perks={},best=0,living=0,protect=0,demo=true,tokens=0}
 local function show()
  ev.OnClientEvent.f("state",m)
  cam(.1)
 end
 show()
 m.phase="pause" m.alive=true show()
 m.phase="fight" m.wave=1 m.left=8 m.total=8 show()
 local b=buffer.create(52)
 for i=0,3 do
  buffer.writeu8(b,i*13+12,i*100)
  buffer.writeu32(b,i*13,i+1)
  buffer.writeu8(b,i*13+10,160)
  buffer.writeu8(b,i*13+11,i+1)
 end
 t+=1 mov.OnClientEvent.f(b,t) cam(.1)
 for gun=1,7 do
  m.gun=gun m.level=gun m.best=gun*5
  m.skin=P.skins[gun].id m.mag=P.guns[gun].mag m.cap=P.guns[gun].mag
  m.reloading=if gun%2==0 then t+1 else 0
  show()
  ev.OnClientEvent.f("beam",1,r.Vector3.zero,r.Vector3.new(10,4,0),gun,gun,{r.Vector3.new(5,3,0)},true,35,true,90)
  cam(.1)
 end
 -- THE BLACKOUT: Treffer mit Ziel-ID, Spukereignisse, wenig Leben
 ev.OnClientEvent.f("beam",1,r.Vector3.zero,r.Vector3.new(10,4,0),1,1,{},true,35,false,40,2)
 for k,e in P.spook do ev.OnClientEvent.f("spuk",e.id,(k-1)%4+1,1000+k) cam(.1) end
 for _=1,30 do t+=.1 cam(.1) end
 m.hp=12 show() cam(.1) cam(.1)
 m.hp=100
 ev.OnClientEvent.f("wood",r.CFrame.new(),false)
 ev.OnClientEvent.f("orb",{r.Vector3.zero,r.Vector3.new(12,2,1)},100,.56)
 ev.OnClientEvent.f("pulse",r.Vector3.zero,1,2,70)
 ev.OnClientEvent.f("draw",1,0,98.5,1,750)
 cam(.1)
 ev.OnClientEvent.f("draw",2,4,98.5,1,0)
 cam(.1)
 ev.OnClientEvent.f("dive",1,100,r.Vector3.new(0,28,30))
 cam(.1)
 ev.OnClientEvent.f("reward","Test")
 ev.OnClientEvent.f("hurt")
 ev.OnClientEvent.f("drop",1,r.Vector3.zero,1)
 ev.OnClientEvent.f("drop",2,r.Vector3.new(4,3,2),2,r.Vector3.new(0,0,1),{blast=true,power=2.5})
 ev.OnClientEvent.f("drop",3,r.Vector3.new(2,3,6),3,r.Vector3.new(1,0,0),{head=true,power=2.2})
 for i,d in P.drops do ev.OnClientEvent.f("power",i,d.id,r.Vector3.new(i*3,2.6,0),t+20) end
 cam(.1)
 ev.OnClientEvent.f("unpower",1,true,"ammo","Tester")
 ev.OnClientEvent.f("unpower",2,false)
 ev.OnClientEvent.f("stab",1,r.Vector3.new(0,3,4))
 m.boosts={kill=t+10,cash=t+5} show()
 m.alive=false show()
 m.phase="over" m.tokens=2 show()
 ev.OnClientEvent.f("score",{waves=7,kills=88,headshots=20,stabs=3,earned=4200,deaths=4,paid=false,
  legit={{name="Tester",waves=7,kills=88,id=1},{name="Ana",waves=5,kills=60,id=2}},bought={}})
 m.skins={std=true,coal=true,gold=true} m.skin="gold" show()
 ev.OnClientEvent.f("clear")
 print("Screen",size,"OK")
end
