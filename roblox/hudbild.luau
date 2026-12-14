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
-- Zeichnet die HUD-Elemente aus dem echten GUI-Baum als JSON (für ein Vorschaubild außerhalb von Roblox)

local serde=require("@lune/serde")
size=r.Vector2.new(1280,720)
sig.f()
local m={phase="fight",wave=3,ends=112,left=5,total=14,credits=1240,kills=23,hp=80,max=100,alive=true,mag=27,res=150,cap=30,reloading=0,reloadGun=1,skin="std",skins={std=true},boosts={kill=0,cash=0},headshots=0,stabs=0,earned=0,paid=false,gun=1,owned={true,false,false},level=2,perks={vital=true},best=5,living=1,protect=0,demo=true,tokens=0,orbs=2}
env.cameramock.CFrame=r.CFrame.lookAt(r.Vector3.new(0,5,10),r.Vector3.new(4,5,0))
local mode=require("@lune/process").args[1] or "fight"
if mode=="pause" then m.phase="pause" m.left=0 end
ev.OnClientEvent.f("state",m) cam(.1)
if mode=="pause" then m.phase="fight" ev.OnClientEvent.f("state",m) m.phase="pause" ev.OnClientEvent.f("state",m) cam(.1) end
local out={}
local function walk(o,x,y,w,h,k,clip)
 for _,c in o:GetChildren() do
  if c:IsA("GuiObject") and c.Visible then
   local sc=k
   local us=c:FindFirstChildOfClass("UIScale")
   local s,p,a=c.Size,c.Position,c.AnchorPoint
   local cw,ch=s.X.Scale*w+s.X.Offset*k,s.Y.Scale*h+s.Y.Offset*k
   if us then cw*=us.Scale ch*=us.Scale sc=k*us.Scale end
   local cx=x+p.X.Scale*w+p.X.Offset*k-a.X*cw
   local cy=y+p.Y.Scale*h+p.Y.Offset*k-a.Y*ch
   local e={x=cx,y=cy,w=cw,h=ch,clip=clip}
   if c:IsA("TextLabel") or c:IsA("TextButton") then
    local con=c:FindFirstChildOfClass("UITextSizeConstraint")
    e.text=c.Text e.size=math.min((con and con.MaxTextSize or 30)*sc,ch*.92)
    e.color={c.TextColor3.R,c.TextColor3.G,c.TextColor3.B} e.align=c.TextXAlignment.Name
    e.stroke=c.TextStrokeTransparency e.font=c.FontFace.Family
   end
   if c.BackgroundTransparency<1 and not c:IsA("TextLabel") then e.bg={c.BackgroundColor3.R,c.BackgroundColor3.G,c.BackgroundColor3.B,1-c.BackgroundTransparency} end
   table.insert(out,e)
   walk(c,cx,cy,cw,ch,sc,if c.ClipsDescendants then {cx,cy,cw,ch} else clip)
  end
 end
end
local root=gui:FindFirstChild("Nachtschicht")
walk(root,0,0,1280,720,1,nil)
print(serde.encode("json",out))
