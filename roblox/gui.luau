local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local d=r.deserializePlace(fs.readFile("Nachtschicht-3-Neubau.rbxl"))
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
r.implementMethod("Sound","Play",function() end)
r.implementMethod("Workspace","BulkMoveTo",function(_,parts,cf) assert(#parts==#cf) for i,p in parts do p.CFrame=cf[i] end end)
local ev={OnClientEvent=signal(),FireServer=function() end}
local mov={OnClientEvent=signal()}
local cam
local rep={Funk=ev,Bewegung=mov,Plan="Plan",Infizierte="Infizierte",WaitForChild=function(o,k) return o[k] end}
local char={Health=100}
local ply={Character={GetDescendants=function() return {} end,FindFirstChildOfClass=function() return char end,FindFirstChild=function() return {Position=r.Vector3.new(0,3,9)} end},WaitForChild=function() return gui end,UserId=1}
local services={ReplicatedStorage=rep,Players={LocalPlayer=ply,GetPlayerByUserId=function() return ply end},UserInputService={InputBegan=signal(),InputEnded=signal(),WindowFocusReleased=signal(),TouchEnabled=false,MouseEnabled=true},StarterGui={},TweenService={Create=function() return {Play=function() end} end},RunService={PreSimulation=signal(),BindToRenderStep=function(self,k,n,f) cam=f end},MarketplaceService={},Debris={AddItem=function() end}}
local env=table.clone(r)
env.game={GetService=function(_,key) return services[key] or d:GetService(key) end}
env.workspace=d.Workspace
env.TweenInfo={new=function() end}
env.task={spawn=function() end,delay=function() end,wait=function() error("paused") end}
env.sizeMock=function() return size end
env.cameramock={CFrame=r.CFrame.new(),Focus=r.CFrame.new()}
env.clk=function() return 100 end
local mods={}
for _,o in d.ReplicatedStorage:GetChildren() do if o:IsA("ModuleScript") then mods[o.Name]=luau.load(o.Source,{environment=env})() end end
env.require=function(n) return mods[n] end
local src=d.StarterPlayer.StarterPlayerScripts.Visite.Source:gsub("overlay.AbsoluteSize","sizeMock()"):gsub("workspace.CurrentCamera","cameramock"):gsub("workspace:GetServerTimeNow%(%)","clk()"):gsub("o.Position.Y","o.CFrame.Position.Y"):gsub("o.Position.X","o.CFrame.Position.X"):gsub("o.Position.Z","o.CFrame.Position.Z")
local run=luau.load(src,{environment=env})
local ok,why=pcall(run)
if ok or not tostring(why):find("paused") then error(why) end
local t=100
for _,dims in {{1200,720},{375,720},{320,568},{640,315},{840,360},{428,802}} do
 size=r.Vector2.new(dims[1],dims[2])
 sig.f()
 local m={phase="lobby",wave=0,ends=100,left=0,total=0,credits=250,kills=0,hp=100,max=100,alive=false,heat=0,hot=false,gun=1,owned={true,false,false},level=0,perks={},best=0,living=0,protect=0,demo=true,tokens=0}
 local function show()
  ev.OnClientEvent.f("state",m)
  cam(.1)
 end
 show()
 m.phase="pause" m.alive=true show()
 m.phase="fight" m.wave=1 m.left=8 m.total=8 show()
 local b=buffer.create(39)
 for i=0,2 do
  buffer.writeu8(b,i*13+12,i*100)
  buffer.writeu32(b,i*13,i+1)
  buffer.writeu8(b,i*13+10,160)
  buffer.writeu8(b,i*13+11,i+1)
 end
 t+=1 mov.OnClientEvent.f(b,t) cam(.1)
 for gun=1,7 do
  m.gun=gun m.level=gun m.best=gun*5
  show()
  ev.OnClientEvent.f("beam",1,r.Vector3.zero,r.Vector3.new(10,4,0),gun,gun,{r.Vector3.new(5,3,0)},true,35,true,90)
  cam(.1)
 end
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
 m.alive=false show()
 m.phase="over" m.tokens=2 show()
 ev.OnClientEvent.f("clear")
 print("Screen",size,"OK")
end
