local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local Gui=game:GetService("StarterGui")
local Market=game:GetService("MarketplaceService")
local me=Players.LocalPlayer
local event,move=Rep:WaitForChild("Funk"),Rep:WaitForChild("Bewegung")
local P=require(Rep:WaitForChild("Plan"))
local I=require(Rep:WaitForChild("Infizierte"))
I.pose=P.pose
local Regie=require(Rep:WaitForChild("Regie"))
-- Einstellungen: Grafikstufe, Kamerawackeln, Lichtblitze (0 / .5 / 1)
local settings={tier="HIGH",shake=true,flash=1,volumes={Master=1,Musik=.8,Ambiente=1,Gegner=1,Stimmen=1,Effekte=1,Oberflaeche=.8}}
-- Kino-Zustand: Herzschlag, Rütteln, Kopfbewegung, Vignette
local cine={beat=0,beatAt=-10,shake=-10,phase=0,amp=0,vignette={}}
local map=workspace:WaitForChild("Klinik13")
local V,C,V2=Vector3.new,CFrame.new,Vector2.new
local col=Color3.fromHex
local off,scale=UDim2.fromOffset,UDim2.fromScale
local ink,slate,mint,white,gray,red,gold=col("0D1014"),col("2C3639"),col("A2C0B4"),col("F0F6F4"),col("AFC1CC"),col("FF6B60"),col("FFCB72")
local function now() return workspace:GetServerTimeNow() end
local function new(kind,p,props)
 local o=Instance.new(kind)
 for k,v in props do o[k]=v end
 o.Parent=p
 return o
end
local function ease(o,t,props)
 local a=Tween:Create(o,TweenInfo.new(t,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props)
 a:Play() return a
end
local function round(o,r) new("UICorner",o,{CornerRadius=UDim.new(0,r)}) end
local function stroke(o,c,alpha)
 return new("UIStroke",o,{Color=c,Thickness=1.2,Transparency=alpha or .35,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function box(o,x,y,w,h,c,r)
 local f=new("Frame",o,{Position=off(x,y),Size=off(w,h),BackgroundColor3=c,BorderSizePixel=0})
 if r then round(f,r) end
 return f
end
local function text(o,str,x,y,w,h,sz,c,align)
 local t=new("TextLabel",o,{Text=str,Position=off(x,y),Size=off(w,h),TextScaled=true,TextWrapped=true,TextXAlignment=align or Enum.TextXAlignment.Left,BackgroundTransparency=1,Font=Enum.Font.GothamBold,TextColor3=c})
 new("UITextSizeConstraint",t,{MaxTextSize=sz,MinTextSize=8})
 return t
end
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function button(p,str,x,y,w,h,bg,fg)
 local b=new("TextButton",p,{Text="",Position=off(x,y),Size=off(w,h),BackgroundColor3=bg,BorderSizePixel=0,Selectable=false})
 round(b,7)
 stroke(b,fg,.72)
 return b,text(b,str,6,2,w-12,h-4,17,fg,center)
end
local ui=new("ScreenGui",me:WaitForChild("PlayerGui"),{Name="Nachtschicht",ResetOnSpawn=false,ScreenInsets=Enum.ScreenInsets.None,DisplayOrder=12,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local full=scale(1,1)
local overlay=new("Frame",ui,{Size=full,BackgroundTransparency=1})
local hud=new("Frame",overlay,{Size=full,BackgroundTransparency=1,Visible=false})
local sound
-- Hauptmenü: dunkler Verlauf von links, rechts bleibt die Klinik sichtbar
local OSWALD=Font.fromName("Oswald",Enum.FontWeight.Bold)
local OSWALD_L=Font.fromName("Oswald",Enum.FontWeight.Regular)
local TYPE=Font.fromName("SpecialElite")
local blood=col("B01E16")
local function face(t,f) t.FontFace=f return t end
local menu=new("Frame",overlay,{Size=full,BackgroundColor3=col("020304"),BackgroundTransparency=0})
do
local kp=NumberSequenceKeypoint.new
new("UIGradient",menu,{Transparency=NumberSequence.new({kp(0,.03),kp(.34,.18),kp(.62,.8),kp(1,.97)})})
local floorShade=new("Frame",menu,{Size=full,BackgroundColor3=col("020304"),BorderSizePixel=0})
new("UIGradient",floorShade,{Rotation=90,Transparency=NumberSequence.new({kp(0,1),kp(.55,1),kp(1,.25)})})
local redGlow=new("Frame",menu,{Size=full,BackgroundColor3=col("3A0705"),BorderSizePixel=0})
new("UIGradient",redGlow,{Rotation=-40,Transparency=NumberSequence.new({kp(0,.5),kp(.4,.9),kp(.65,1),kp(1,1)})})
end
local version=face(text(menu,"VERSION 4.0 THE BLACKOUT   ·   KOOP BIS 4 SPIELER",0,0,420,18,13,col("59605F"),Enum.TextXAlignment.Right),TYPE)
version.AnchorPoint=V2(1,1) version.Position=UDim2.new(1,-24,1,-16)
local flash=new("Frame",overlay,{Size=full,BackgroundColor3=red,BackgroundTransparency=1})
local function dock(parent,ax,ay,x,y,w,h,c)
 local f=box(parent,0,0,w,h,c or ink,10)
 f.AnchorPoint=V2(ax,ay) f.Position=UDim2.new(ax,x,ay,y)
 f.BackgroundTransparency=.11
 stroke(f,slate,.06)
 return f,new("UIScale",f,{Scale=1})
end
local intro=new("Frame",menu,{Size=off(540,640),AnchorPoint=V2(0,.5),Position=UDim2.new(0,64,.5,0),BackgroundColor3=col("050709"),BackgroundTransparency=1,BorderSizePixel=0})
round(intro,12)
local is=new("UIScale",intro,{Scale=1})
box(intro,0,30,3,112,blood)
local tag=face(text(intro,"KLINIK 13   ·   STATION FÜR INFEKTIONSKRANKHEITEN",20,24,500,20,15,col("8E9A9C")),TYPE)
local ghost=face(text(intro,"NACHTSCHICHT",23,47,510,100,96,blood),OSWALD)
ghost.TextTransparency=.4
local title=face(text(intro,"NACHTSCHICHT",18,42,510,100,96,col("ECEFEA")),OSWALD)
local caption=face(text(intro,"",20,150,480,48,17,col("A9B3B4")),TYPE)
local record=face(text(intro,"",20,206,480,24,19,gold),OSWALD)
local sub=face(text(intro,"",20,232,480,22,16,col("7FA69A")),OSWALD_L)
box(intro,20,268,420,1,col("2C3336"))
-- Menüpunkte als Leisten: roter Balken links, wächst beim Darüberfahren
local function menuButton(str,h,hot)
 local b=new("TextButton",intro,{Text="",Size=off(420,h),BackgroundColor3=if hot then col("74100B") else col("0B0E12"),BackgroundTransparency=if hot then .04 else .28,BorderSizePixel=0,AutoButtonColor=false,Selectable=false})
 local bar=box(b,0,0,3,h,if hot then col("FF5A45") else blood)
 local label=face(text(b,str,22,0,350,h,if hot then 27 else 21,if hot then col("FFF1EA") else col("D9DFDD")),OSWALD)
 face(text(b,"›",370,0,36,h,30,if hot then col("FFF1EA") else col("6D777A"),Enum.TextXAlignment.Right),OSWALD)
 local rest=b.BackgroundTransparency
 b.MouseEnter:Connect(function()
  ease(b,.14,{BackgroundTransparency=if hot then 0 else .06}) ease(bar,.14,{Size=off(9,h)}) ease(label,.14,{Position=off(32,0)})
  sound("clickfast.wav",.08,1.6)
 end)
 b.MouseLeave:Connect(function() ease(b,.2,{BackgroundTransparency=rest}) ease(bar,.2,{Size=off(3,h)}) ease(label,.2,{Position=off(22,0)}) end)
 return b,label
end
local primary,primaryText=menuButton("SCHICHT BEGINNEN",58,true)
local second,secondText=menuButton("",46,false)
second.Visible=false
local lockerButton=menuButton("WAFFENSKINS",46,false)
local boardButton=menuButton("BESTENLISTE",46,false)
cine.button=menuButton("EINSTELLUNGEN",46,false)
local keys=face(text(intro,"",20,0,440,40,14,col("6F7A7C")),TYPE)
local function stack()
 local y=284
 for _,b in {primary,second,lockerButton,boardButton,cine.button} do
  if b.Visible then b.Position=off(20,y) y+=b.Size.Y.Offset+8 end
 end
 keys.Position=off(20,y+10)
end
stack()
-- Seitenfenster für Score-Bildschirm und Skin-Spind
-- Skalierer der Docks und Beschriftungen in Tabellen: die oberste Ebene darf höchstens 200 lokale Namen haben
local fit={}
local side side,fit.side=dock(menu,.5,.5,0,8,520,436)
side.Visible=false
local sideTitle=face(text(side,"",24,12,360,34,28,col("ECEFEA")),OSWALD)
box(side,10,16,3,26,blood)
side.BackgroundColor3=col("07090C") side.BackgroundTransparency=.06
local sideClose=button(side,"Schließen",398,14,104,30,slate,white)
local sideBody=new("Frame",side,{Position=off(0,52),Size=off(520,384),BackgroundTransparency=1})
local sideMode=nil
-- THE BLACKOUT HUD: keine Kästen, nur Schrift mit Schatten wie bei großen Shootern.
-- Welle oben links, Kompass oben mittig, Leben unten links, Munition unten rechts.
local look={accent=col("E5483A"),segs={}}
function look.bare(f)
 f.BackgroundTransparency=1
 for _,o in f:GetChildren() do if o:IsA("UIStroke") or o:IsA("UICorner") then o:Destroy() end end
 return f
end
function look.shade(t,f) t.TextStrokeTransparency=.55 t.TextStrokeColor3=col("000000") if f then t.FontFace=f end return t end
local top,ts=dock(hud,0,0,18,60,300,64)
look.bare(top)
box(top,0,6,4,44,look.accent)
local waveText=look.shade(text(top,"",14,0,280,34,30,white),OSWALD)
local detail=look.shade(text(top,"",14,36,280,20,15,col("FF9A8C")),OSWALD_L)
local stats stats,fit.stats=dock(hud,0,1,18,-20,300,95)
look.bare(stats)
look.cross=look.shade(text(stats,"+",8,2,30,44,40,look.accent,center),OSWALD)
local life=look.shade(text(stats,"",40,2,120,44,40,white),OSWALD)
local money=look.shade(text(stats,"",160,14,128,26,20,gold,right),OSWALD)
box(stats,14,50,0,8,white).Visible=false
for k=1,5 do
 local back=box(stats,14+(k-1)*38,52,34,7,col("000000"))
 back.BackgroundTransparency=.55
 look.segs[k]=box(back,0,0,34,7,white)
end
local perks=look.shade(text(stats,"",14,66,280,22,14,col("C8D2D0")),OSWALD_L)
local gear gear,fit.gear=dock(hud,1,1,-18,-20,300,95)
look.bare(gear)
look.ammoIcon=new("Frame",gear,{Position=off(16,14),Size=off(24,26),BackgroundTransparency=1})
for k=0,2 do box(look.ammoIcon,k*8,0,4,26,look.accent) end
local weapon=look.shade(text(gear,"",44,0,244,50,46,white,right),OSWALD)
box(gear,12,40,0,8,gold).Visible=false
local thermal=look.shade(text(gear,"",12,54,276,22,15,col("C8D2D0"),right),OSWALD_L)
look.mode=look.shade(text(gear,"",12,74,276,18,12,gray,right),OSWALD_L)
-- Kompass: Himmelsrichtungen laufen mit der Blickrichtung (Norden = -Z)
look.compass=new("Frame",hud,{Size=off(360,30),AnchorPoint=V2(.5,0),Position=UDim2.new(.5,0,0,12),BackgroundTransparency=1,ClipsDescendants=true})
look.cs=new("UIScale",look.compass,{Scale=1})
look.strip=new("Frame",look.compass,{Size=off(3*1080,30),BackgroundTransparency=1})
do
 local names={[0]="N",[45]="NO",[90]="O",[135]="SO",[180]="S",[225]="SW",[270]="W",[315]="NW"}
 for d=0,1080-15,15 do
  local n=names[d%360]
  if n then
   look.shade(text(look.strip,n,d*3-20,0,40,18,if #n==1 then 17 else 13,if n=="N" then look.accent else white,center),OSWALD)
  else
   local tk=box(look.strip,d*3,6,2,7,white) tk.BackgroundTransparency=.45
  end
 end
 local mark=box(look.compass,179,20,2,9,look.accent)
end
-- Mitteltext oben (Countdown) und Nachlade-Hinweis neben dem Fadenkreuz
look.center=look.shade(text(hud,"",0,0,420,28,22,white,center),OSWALD)
look.center.AnchorPoint=V2(.5,0)
look.reload=look.shade(text(hud,"",0,0,200,20,15,white,center),OSWALD)
look.reload.AnchorPoint=V2(.5,.5) look.reload.Position=UDim2.new(.5,-120,.5,70)
-- Kein Radar mehr: nur der Raumname oben rechts
local roomDock roomDock,fit.room=dock(hud,1,0,-18,14,190,30)
local room=look.shade(text(roomDock,"",8,3,174,24,16,white,right),OSWALD)
look.bare(roomDock)
-- Aktive Power-ups
local boostLine=text(hud,"",0,0,420,24,16,gold,center)
boostLine.AnchorPoint=V2(.5,0) boostLine.TextStrokeTransparency=.35
local aim=new("Frame",hud,{Size=off(2,2),Position=scale(.5,.5),AnchorPoint=V2(.5,.5),BackgroundColor3=white,BorderSizePixel=0})
local ticks={}
for i=0,3 do
 local a=i*math.pi/2
 local f=box(aim,math.round(1+math.cos(a)*10),math.round(1+math.sin(a)*10),7,2,white)
 f.AnchorPoint=V2(.5,.5) f.Rotation=i*90 table.insert(ticks,f)
end
local critical=false
local damageText=text(hud,"",0,0,215,25,16,gold,center)
damageText.AnchorPoint=V2(.5,.5) damageText.Position=UDim2.new(.5,0,.5,-37)
local moneyPop=text(hud,"",0,0,132,28,17,gold,center)
moneyPop.AnchorPoint=V2(.5,.5) moneyPop.Position=UDim2.new(.5,0,.5,34)
moneyPop.TextStrokeTransparency=.4
local alert alert,fit.alert=dock(overlay,.5,0,0,91,460,40)
local note=look.shade(text(alert,"",6,2,448,36,22,white,center),OSWALD)
look.bare(alert)
alert.Visible=false
local helper helper,fit.helper=dock(hud,.5,1,0,-16,355,36)
local hint=look.shade(text(helper,"",7,1,341,34,16,mint,center),OSWALD_L)
look.bare(helper)
local shoot shoot,look.shootText=button(hud,"PULS",0,0,86,86,mint,ink)
shoot.AnchorPoint=V2(1,.5) shoot.Position=UDim2.new(1,-22,.57,0)
round(shoot,43)
local swap=button(hud,"Wechsel",0,0,88,41,slate,white)
swap.AnchorPoint=V2(1,.5) swap.Position=UDim2.new(1,-116,.57,0)
local touch=Input.TouchEnabled and not Input.MouseEnabled
settings.tier=Regie.default(touch)
shoot.Visible=touch swap.Visible=touch
local function layout()
 local size=overlay.AbsoluteSize
 local k=math.clamp(math.min(size.X/1000,size.Y/680),.59,1.14)
 ts.Scale=k fit.stats.Scale=k fit.gear.Scale=k fit.room.Scale=k fit.alert.Scale=math.min(k,(size.X-24)/460) fit.helper.Scale=k look.cs.Scale=k
 local wide=size.X>=1000
 fit.side.Scale=math.clamp(math.min((size.X-26)/520,(size.Y-74)/436,if wide then size.X*.4/520 else 9),.44,1.15)
 side.Position=UDim2.new(if wide then .76 else .5,0,.5,16)
 intro.Visible=wide or not side.Visible
 -- Breit: Menü links wie bei großen Shootern; schmal: mittig auf dunkler Karte
 local roomy=size.X>=760
 intro.AnchorPoint=if roomy then V2(0,.5) else V2(.5,.5)
 intro.Position=if roomy then UDim2.new(0,math.floor(math.clamp(size.X*.05,24,90)),.5,0) else UDim2.new(.5,0,.5,0)
 intro.BackgroundTransparency=if roomy then 1 else .12
 is.Scale=math.clamp(math.min((size.Y-40)/640,(if roomy then (if wide then size.X*.44 else size.X*.6) else size.X-20)/540),.4,1.2)
 version.Visible=size.Y>420
 local cy=if size.X<760 then 47 else 12
 look.compass.Position=UDim2.new(.5,0,0,cy)
 look.center.Position=UDim2.new(.5,0,0,math.floor(cy+38*k))
 boostLine.Position=UDim2.new(.5,0,0,math.floor(cy+68*k))
 top.Position=UDim2.new(0,14,0,if size.X<760 then 84 else 60)
 alert.Position=UDim2.new(.5,0,0,math.floor(cy+92*k))
 roomDock.Position=UDim2.new(1,-12,0,if size.X<760 then 47 else 13)
 stats.Position=UDim2.new(0,12,1,-13)
 gear.Position=UDim2.new(1,-12,1,-13)
 helper.Position=UDim2.new(.5,0,1,if size.X<980 then -86 else -20)
end
overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
new("Sound",ui,{SoundId="rbxasset://sounds/action_falling.mp3",Volume=.043,PlaybackSpeed=.62,Looped=true}):Play()
local msgId=0
local function show(str,c,duration)
 msgId+=1
 local n=msgId
 note.Text=str note.TextColor3=c or white
 alert.Visible=true
 task.delay(duration or 2.4,function() if msgId==n then alert.Visible=false end end)
end
sound=function(file,volume,speed)
 local s=new("Sound",ui,{SoundId="rbxasset://sounds/"..file,Volume=volume,PlaybackSpeed=speed,SoundGroup=Regie.group("Oberflaeche")})
 s:Play() game:GetService("Debris"):AddItem(s,3)
end
local data,device,devkey,price,requested=nil,nil,nil,nil,nil
local reloadStart,reloadEnd=0,0
local knife,knifeAt=nil,-10
local held=false
local firingTouch=nil
local kick,nextFire,hitAt=0,0,0
local enemies,fallen={},{}
local lastPacket=0
local function playing() return data and data.alive and (data.phase=="fight" or data.phase=="pause") end
-- Nahes Arbeitslicht, Notstrom und sanfte Randabdunklung.
local torchPart=new("Part",workspace,{Name="Arbeitslicht",Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,Transparency=1,Size=V(.1,.1,.1)})
local torch=new("SpotLight",torchPart,{Angle=66,Range=48,Brightness=2.35,Shadows=true,Color=col("FFE9CC"),Face=Enum.NormalId.Front})
local bounce=new("PointLight",torchPart,{Brightness=.45,Range=10,Color=col("8BB6BD")})
local lightOn=true
local running=false
local speedBlend=0
local diveStart=-100
local dives={}
local debris={}
local reveal=nil
local pads={}
do
local shroud=new("Frame",overlay,{Size=full,BackgroundTransparency=1,ZIndex=0})
for _,a in {0,90,180,270} do
 local edge=new("Frame",shroud,{Size=full,BackgroundColor3=col("020409"),BorderSizePixel=0})
 new("UIGradient",edge,{Rotation=a,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.69),NumberSequenceKeypoint.new(.16,1),NumberSequenceKeypoint.new(1,1)})})
end
end
for i,b in P.boxes do
 local chest=map.Fundstellen[tostring(i)].Truhe
 local f=C(b.x,0,b.z)*CFrame.Angles(0,math.rad(b.yaw),0)
 local pad={f=f,hinge=f*C(0,3.54,-1.79),lid={}}
 for _,p in chest.Deckel:GetChildren() do table.insert(pad.lid,{p,pad.hinge:ToObjectSpace(p.CFrame)}) end
 pads[i]=pad
end
local function lid(pad,alpha)
 local f=pad.hinge*CFrame.Angles(-1.64*alpha,0,0)
 for _,v in pad.lid do v[1].CFrame=f*v[2] end
end
local function endDraw()
 if reveal then
  lid(pads[reveal.index],0)
  if reveal.model then reveal.model.rig:Destroy() end
  reveal=nil
 end
end
local function beginDraw(i,result,start,uid,payout)
 endDraw()
 reveal={index=i,result=result,start=start,uid=uid,payout=payout}
end
local function showDraw(t)
 local r=reveal
 if not r then return end
 local dt=math.max(0,t-r.start)
 if dt>=3.44 then endDraw() return end
 local pad=pads[r.index]
 local alpha=math.clamp(math.min(dt/.42,(3.4-dt)/.38),0,1)
 lid(pad,1-(1-alpha)^3)
 local winner=dt>1.4
 local n=if winner then r.result else 2+(math.floor(dt*5)%6)
 if n~=r.which then
  if r.model then r.model.rig:Destroy() end
  r.which=n
  r.model=if n==0 then I.bear() else I.device(n,P.guns[n].color,0,nil,0,true)
 end
 if winner and not r.announced then
  r.announced=true
  if r.uid==me.UserId then
   show(if n==0 then "Flick!   /   +750 CR zurück" else P.guns[n].name..(r.payout>0 and "  /  Doppelt  ·  +375 CR" or "  /  Ausgerüstet"),gold,1.88)
   sound(if n==0 then "ouch.ogg" else "volume_slider.ogg",.23,if n==0 then .55 else 1.36)
  end
 end
 local pos=pad.f*C(0,3.42+alpha*(2.44+.09*math.sin(4*dt)),0)
 if n==0 then
  pos=pos*CFrame.Angles(0,.43*math.sin(dt*4),-.14)
 else
  pos=pos*CFrame.Angles(0,math.pi*.5+.35*math.sin(4*dt),0)*C(0,.12,1.1)
 end
 r.model:move({Basis=pos})
end
-- Blut: Partikelstoß, Lachen am Boden, spritzende Stümpfe
local pools={}
local function emitter(parent,rate)
 return new("ParticleEmitter",parent,{Color=ColorSequence.new(col("6A0707"),col("2A0202")),LightEmission=0,LightInfluence=1,Texture="rbxasset://textures/particles/sparkles_main.dds",
  Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(1,.06)}),
  Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(1,.6)}),
  Lifetime=NumberRange.new(.45,.9),Speed=NumberRange.new(5,13),SpreadAngle=V2(32,32),Acceleration=V(0,-55,0),Drag=1.2,
  Rate=rate or 0,Enabled=(rate or 0)>0,EmissionDirection=Enum.NormalId.Front})
end
local function burst(pos,dir,n)
 local cam=workspace.CurrentCamera
 if not cam or (cam.CFrame.Position-pos).Magnitude>80 then return end
 local holder=new("Part",workspace,{Name="Blutstoss",Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Transparency=1,Size=V(.1,.1,.1),
  CFrame=CFrame.lookAt(pos,pos+(if dir and dir.Magnitude>.01 then dir else V(0,1,0)))})
 local pe=emitter(holder)
 pcall(function() pe:Emit(math.max(1,math.floor(n*Regie.tier(settings.tier).blood))) end)
 game:GetService("Debris"):AddItem(holder,1.6)
end
local function pool(x,z,size)
 local p=new("Part",workspace,{Name="Blutlache",Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Shape=Enum.PartType.Cylinder,
  Material=Enum.Material.Glass,Color=col("2E0303"),Transparency=.08,Reflectance=.12,Size=V(.03,.3,.3),CFrame=C(x,.04+#pools*.0004,z)*CFrame.Angles(0,0,math.pi/2)})
 ease(p,2.4,{Size=V(.03,size,size*(.75+math.random()*.4))})
 table.insert(pools,p)
 while #pools>Regie.tier(settings.tier).pools do table.remove(pools,1):Destroy() end
end
local function chunks(pos,n)
 for i=1,n do
  local bone=i%3==0
  local p=new("Part",workspace,{Name="Fetzen",Anchored=false,CanCollide=true,CanTouch=false,CanQuery=false,CollisionGroup="Sturz",
   Material=if bone then Enum.Material.SmoothPlastic else Enum.Material.Glass,Color=col(if bone then "B5A88C" elseif i%2==0 then "4A0606" else "7A1410"),
   Size=V(.18+math.random()*.25,.14+math.random()*.2,.18+math.random()*.25),CFrame=C(pos+V(math.random()-.5,math.random()-.5,math.random()-.5)*.4)})
  p.AssemblyLinearVelocity=V(math.random(-12,12),8+math.random()*12,math.random(-12,12))
  p.AssemblyAngularVelocity=V(math.random(-9,9),math.random(-9,9),math.random(-9,9))
  game:GetService("Debris"):AddItem(p,9)
 end
end
local function fall(id,pos,kind,ray,opts)
 opts=opts or {}
 local a=enemies[id]
 if a then
  enemies[id]=nil
 else
  a=I.new(id,kind,V(pos.X,0,pos.Z))
 end
 local vec=ray or V(0,0,1)
 local power=opts.power or 1
 local push=vec*(if kind==3 then 5 else 9)*(.7+.3*power)+V(math.sin(id)*2,2+(if opts.blast then 6 else 0),0)
 local rag,wounds,head=I.collapse(a,push,opts)
 local mid=V(pos.X,3,pos.Z)
 burst(mid,vec,if kind==3 then 60 else 30)
 if head then burst(head,V(0,1,0)+vec,70) chunks(head,9) end
 for _,w in wounds or {} do
  -- Der Strahl zeigt aus dem Stumpf heraus: beim Hals nach oben, sonst entlang des Glieds
  local att=new("Attachment",w.part,{CFrame=w.offset*CFrame.Angles(if w.name=="Kopf" then math.pi/2 else -math.pi/2,0,0)})
  local pe=emitter(att,55)
  task.delay(1.8+math.random(),function() pe.Enabled=false end)
 end
 if opts.blast then chunks(mid,6) end
 task.delay(.65,function() pool(pos.X+vec.X*2.5,pos.Z+vec.Z*2.5,if kind==3 then 5.5 else 3.5) end)
 table.insert(debris,rag)
 if #debris>9 then table.remove(debris,1):Destroy() end
 task.delay(9,function()
  if not rag.Parent then return end
  for _,o in rag:GetDescendants() do if o:IsA("BasePart") then ease(o,.9,{Transparency=1}) end end
  task.delay(1,function() rag:Destroy() end)
 end)
end
-- Power-ups: schwebende Leuchtkugel mit Symbol
local powers={}
local function power(id,kind,pos,ends)
 local d=P.drops[1]
 for _,x in P.drops do if x.id==kind then d=x end end
 local c=col(d.color)
 local p=new("Part",workspace,{Name="Powerup",Shape=Enum.PartType.Ball,Size=V(1.2,1.2,1.2),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,
  Material=Enum.Material.Neon,Color=c,Transparency=.45,CFrame=C(pos)})
 new("PointLight",p,{Range=13,Brightness=2.4,Color=c})
 local bb=new("BillboardGui",p,{Size=UDim2.new(3.4,0,3.4,0),LightInfluence=0,AlwaysOnTop=false,MaxDistance=90})
 local label=new("TextLabel",bb,{Size=full,BackgroundTransparency=1,Text=d.icon,TextScaled=true,Font=Enum.Font.GothamBlack,TextColor3=c,TextStrokeTransparency=.2,TextStrokeColor3=col("000000")})
 local name=new("TextLabel",bb,{Size=UDim2.new(2,0,.32,0),Position=UDim2.new(-.5,0,1,0),BackgroundTransparency=1,Text=d.name,TextScaled=true,Font=Enum.Font.GothamBold,TextColor3=white,TextStrokeTransparency=.3})
 powers[id]={p=p,pos=pos,ends=ends,label=label,name=name,d=d}
 sound("electronicpingshort.wav",.4,.6)
end
local function unpower(id,taken,kind,who)
 local o=powers[id]
 if o then o.p:Destroy() powers[id]=nil end
 if taken then
  local d=P.drops[1]
  for _,x in P.drops do if x.id==kind then d=x end end
  show(string.upper(d.name).."   /   "..tostring(who),col(d.color),3)
  sound("electronicpingshort.wav",.55,1.3)
  if kind=="purge" then
   flash.BackgroundColor3=white flash.BackgroundTransparency=.35
   ease(flash,.6,{BackgroundTransparency=1})
   task.delay(.62,function() flash.BackgroundColor3=red end)
  end
 end
end
local function animatePowers(t)
 for _,o in powers do
  local left=o.ends-t
  local visible=left>7 or math.floor(left*(if left<3 then 10 else 5))%2==0
  o.p.Transparency=if visible then .45 else 1
  o.label.Visible=visible o.name.Visible=visible
  o.p.CFrame=C(o.pos+V(0,.35*math.sin(t*2.4+o.pos.X),0))
 end
end
-- Messer
local function stab()
 if not playing() or now()-knifeAt<P.knife.cooldown then return end
 knifeAt=now()
 if knife then knife.rig:Destroy() end
 knife=I.knife()
 sound("swoosh.wav",.4,.9)
 event:FireServer("stab",workspace.CurrentCamera.CFrame.LookVector)
end
local function reload()
 if not playing() or not data or (data.reloading or 0)>0 then return end
 if (data.mag or 0)>=(data.cap or 0) or (data.res or 0)<=0 then return end
 event:FireServer("reload")
end
local function sprint(yes)
 if yes==running or not playing() then return end
 running=yes
 event:FireServer("sprint",yes)
end
local function dive()
 if not playing() then return end
 if not running then show("Erst sprinten, dann hechten",gold,1.5) return end
 if now()<(data.nextDive or 0) then return end
 event:FireServer("dive")
end
local function beginDive(uid,t,v)
 local p=Players:GetPlayerByUserId(uid)
 local c=p and p.Character
 local root=c and c:FindFirstChild("HumanoidRootPart")
 if not root then return end
 if uid==me.UserId then
  diveStart=now()
  root.AssemblyLinearVelocity=v
  sound("action_jump.mp3",.32,.68)
  task.delay(.32,function() if playing() then sound("action_jump_land.mp3",.46,.57) end end)
 end
 local joints={}
 for _,joint in c:GetDescendants() do
  if joint:IsA("Motor6D") then
   local n=joint.Name:gsub(" ","")
   if n=="RootJoint" or n=="Root" or n=="LeftShoulder" or n=="RightShoulder" or n=="Neck" or n=="Waist" then
    table.insert(joints,{joint,n})
   end
  end
 end
 dives[uid]={t=now(),joints=joints}
end
Run.PreSimulation:Connect(function()
 for uid,v in dives do
  local t=(now()-v.t)/.68
  local dip=math.clamp(math.min(t*3,(1-t)*2.8),0,1)
  dip=dip*dip*(3-2*dip)
  for _,entry in v.joints do
   local joint,name=entry[1],entry[2]
   if joint.Parent then
    local ang=if name=="Root" or name=="RootJoint" then -1.32 elseif name=="Neck" then .74 elseif name=="Waist" then .08 else 2.44
    local delta=if name=="Root" or name=="RootJoint" then math.max(0,t-.33)*3.1 else 0
    local basis=joint.C0.Rotation
    joint.Transform=basis:Inverse()*C(0,-delta*dip,0)*CFrame.Angles(ang*dip,0,0)*basis
   end
  end
  if t>=1 then dives[uid]=nil end
 end
end)
local grenade grenade,look.grenadeText=button(hud,"Impuls",0,0,78,40,slate,mint)
grenade.AnchorPoint=V2(1,.5) grenade.Position=UDim2.new(1,-119,.57,-47)
grenade.Visible=touch
local function throw()
 if not playing() then return end
 if data.phase~="fight" then show("Erst ab Wellenstart",mint,1.2) return end
 if (data.orbs or 0)<=0 then show("Neue Granate nach der Welle",mint,1.4) return end
 event:FireServer("orb",workspace.CurrentCamera.CFrame.LookVector)
end
grenade.Activated:Connect(throw)
do
local runButton,diveButton,lampButton
runButton,look.runLabel=button(hud,"Sprint",0,0,76,39,slate,white)
diveButton,look.diveLabel=button(hud,"Hechten",0,0,76,39,slate,white)
lampButton,look.lampLabel=button(hud,"Licht",0,0,68,35,slate,white)
for i,b in {runButton,diveButton,lampButton} do
 b.Visible=touch b.AnchorPoint=V2(0,.5)
 b.Position=UDim2.new(0,15,.34,(i-1)*45-44)
end
local loadButton=button(hud,"Laden",0,0,78,40,slate,gold)
loadButton.AnchorPoint=V2(1,.5) loadButton.Position=UDim2.new(1,-119,.57,47)
local knifeButton=button(hud,"Messer",0,0,78,40,slate,red)
knifeButton.AnchorPoint=V2(1,.5) knifeButton.Position=UDim2.new(1,-22,.57,72)
loadButton.Visible=touch knifeButton.Visible=touch
loadButton.Activated:Connect(reload)
knifeButton.Activated:Connect(stab)
runButton.Activated:Connect(function() sprint(not running) end)
diveButton.Activated:Connect(dive)
lampButton.Activated:Connect(function() lightOn=not lightOn end)
end
local track track,fit.tracker=dock(hud,0,0,14,53,236,48)
look.tracking=look.shade(text(track,"",4,2,226,21,13,gold),OSWALD_L)
look.motion=look.shade(text(track,"",4,23,226,23,13,gray),OSWALD_L)
look.bare(track)
local function feedback(cam,dt,t)
 local c=me.Character
 local h=c and c:FindFirstChildOfClass("Humanoid")
 local moving=h and h.MoveDirection and h.MoveDirection.Magnitude>.05
 local wants=running and moving
 local dip=math.clamp(math.min((t-diveStart)/.16,(.68-t+diveStart)/.3),0,1)
 dip=dip*dip*(3-2*dip)
 speedBlend+=((if wants then 1 else 0)-speedBlend)*(1-math.exp(-dt*9))
 cam.FieldOfView=76+speedBlend*6+dip*3
 -- Kamerabewegung beim Gehen und Rütteln bei Treffern (abschaltbar)
 cine.amp+=((if moving and settings.shake then 1 else 0)-cine.amp)*(1-math.exp(-dt*8))
 cine.phase+=dt*(if wants then 13.5 else 9)*cine.amp
 local bob=V(math.cos(cine.phase*.5)*.07,-math.abs(math.sin(cine.phase*.5))*.1,0)*cine.amp
 local jolt=math.max(0,1-(t-cine.shake)/.35)
 local shake=if settings.shake and jolt>0 then V(math.noise(t*31,1.3),math.noise(t*29,2.7),0)*.55*jolt else V(0,0,0)
 if h then h.CameraOffset=V(0,-1.57*dip,0)+bob+shake end

 torchPart.CFrame=cam.CFrame*C(.028,.08,-.24)
 torch.Enabled=lightOn
 bounce.Enabled=true bounce.Brightness=.45
 local delay=math.max(0,(data.nextDive or 0)-t)
 look.runLabel.Text=running and "Sprint an" or "Sprint"
 look.diveLabel.Text=delay>0 and string.format("%.1f s",delay) or "Hechten"
 look.lampLabel.Text=lightOn and "Licht an" or "Licht aus"
 local pad=P.boxes[data.boxIndex or 1]
 look.tracking.Text="KISTE   /   "..P.rooms[pad.room].name
 look.motion.Text=if delay>.01 then string.format("Hechtsprung   /   %.1f s",delay) elseif running then "SPRINT   /   Hechtsprung bereit" else (if touch then "750 CR   /   Kiste" else "R  Nachladen    V  Messer    F  Licht")
 fit.tracker.Scale=ts.Scale
 track.Position=UDim2.new(0,14,0,math.floor(top.Position.Y.Offset+70*ts.Scale))
 track.Visible=overlay.AbsoluteSize.X>560
 return dip
end

local function update()
 if not data then return end
 local m=data
 local play=playing()
 hud.Visible=play menu.Visible=not play
 local rank=P.rank(m.best)
 local medal=if rank>0 then P.medals[rank][2] else "Anwärter"
 if not play then
  held=false running=false speedBlend=0 diveStart=-100
  local lobby=m.phase=="lobby"
  local over=m.phase=="over"
  tag.Text=if lobby then "KLINIK 13   ·   STATION FÜR INFEKTIONSKRANKHEITEN" else "KLINIK 13   ·   PROTOKOLL WELLE "..m.wave
  title.Text=if lobby then "NACHTSCHICHT" elseif over then "SCHICHTENDE" else "AUSGEFALLEN"
  ghost.Text=title.Text
  caption.Text=if lobby then "Sie kommen durch die Fenster. Verbarrikadiere sie und überlebe die Nacht." elseif over then "Dein Team ist gefallen. Starte neu oder kehre mit deiner Ausrüstung zurück." else "Überlebt dein Team die Welle, kehrst du zurück. Mit einem Impuls sofort."
  record.Text=string.upper(medal).."   ·   REKORD "..m.best.." "..(if m.best==1 then "WELLE" else "WELLEN")
  sub.Text=if lobby then "Kopftreffer ×2,25   ·   Messer, Power-ups, 2 Granaten" else m.kills.." Abschüsse   ·   "..m.credits.." CR   ·   "..m.tokens.." Impulse"
  primary.Visible=lobby or over
  primaryText.Text=if m.loading then "FIGUR WIRD GELADEN …" elseif lobby then "SCHICHT BEGINNEN" else "NEUE SCHICHT  ·  KOSTENLOS"
  keys.Text=if touch then "Links laufen  ·  Rechts umsehen  ·  FEUER halten" else "WASD Laufen  ·  Shift Sprint  ·  C Hechten  ·  E Aktion  ·  R Nachladen  ·  V Messer  ·  G Granate  ·  F Licht"
  keys.Visible=lobby
  second.Visible=not lobby and (m.demo or m.tokens>0 or price~=nil)
  secondText.Text=if m.busy then "EINLÖSEN …" elseif m.tokens>0 then "WIEDERBELEBEN  ·  1 IMPULS NUTZEN" elseif m.demo then "IMPULS TESTEN  ·  STUDIO  ·  0 ROBUX" else "WIEDERBELEBUNG KAUFEN  ·  "..tostring(price).." ROBUX"
  if not lobby and not second.Visible then keys.Visible=true keys.Text="Wiederbelebung im Shop derzeit nicht verfügbar." end
  stack()
 else
  life.Text=tostring(m.hp)
  money.Text=m.credits.." CR"
  -- fünf Segmente: jedes steht für ein Fünftel der Lebenspunkte
  for k,sg in look.segs do
   local f=math.clamp(m.hp/m.max*5-(k-1),0,1)
   sg.Size=off(math.floor(34*f+.5),7)
   sg.BackgroundColor3=if m.hp<40 then look.accent else white
  end
  look.cross.TextColor3=if m.hp<40 then red else look.accent
  local names={}
  for _,cfg in P.machines do if m.perks[cfg.id] then table.insert(names,cfg.name) end end
  perks.Text=if #names>0 then table.concat(names,"  ·  ") else medal.."   /   "..m.kills.." Abschüsse"
  local g=P.guns[m.gun]
  local mag,cap=m.mag or 0,m.cap or g.mag
  local reloading=(m.reloading or 0)>0
  local stock=tostring(m.orbs or 0)
  look.grenadeText.Text="Impuls "..stock
  -- große Munitionszahl: Magazin / Vorrat
  weapon.Text=mag.."  /  "..(m.res or 0)
  weapon.TextColor3=if mag==0 then red elseif mag<=cap*.25 then gold else white
  look.ammoIcon.Visible=not reloading
  look.ammoIcon.Position=off(math.max(4,288-#weapon.Text*17-32),14)
  thermal.Text=string.upper(g.name).."   ·   STUFE "..m.level
  thermal.TextColor3=col(g.color)
  look.mode.Text=(if touch then "" elseif Input.GamepadEnabled then "LB  " else "G  ").."IMPULS ×"..stock
  look.reload.Text=if reloading then "NACHLADEN" else ""
  look.shootText.Text=if reloading then "LÄDT" elseif mag==0 then "LEER" else "FEUER"
  local skin=P.skins[1]
  for _,k in P.skins do if k.id==m.skin then skin=k end end
  local dk=tostring(m.gun).."/"..m.level.."/"..rank.."/"..skin.id
  if devkey~=dk then
   if device then device.rig:Destroy() end
   device=I.device(m.gun,g.color,m.level,rank>0 and P.medals[rank][3] or nil,rank,false,skin) devkey=dk
  end
  if reloading and reloadEnd~=m.reloading then
   reloadEnd=m.reloading
   local q=P.guns[m.reloadGun or m.gun]
   reloadStart=m.reloading-q.reload*(if m.perks.frost then .5 else 1)
   sound("clickfast.wav",.3,.7)
   task.delay(math.max(0,reloadEnd-reloadStart-.35),function() if reloadEnd==m.reloading then sound("clickfast.wav",.34,1.15) end end)
  elseif not reloading then reloadEnd=0 end
 end
 if not play and device then device.rig:Destroy() device=nil devkey=nil end
 local forge=map.Automaten.forge.Kern:FindFirstChildOfClass("ProximityPrompt")
 if forge then forge.ActionText="Stufe "..(m.level+1).."  ·  "..P.price(m.level).." CR" end
 if not m.demo and m.product and requested~=m.product then
  requested=m.product
  task.spawn(function()
   local ok,info=pcall(function() return Market:GetProductInfoAsync(m.product,Enum.InfoType.Product) end)
   if ok and info and info.IsForSale~=false and info.PriceInRobux then price=info.PriceInRobux update()
   else task.wait(15) requested=nil end
  end)
 end
end
local function buy()
 if not data or data.busy or not second.Visible or playing() then return end
 event:FireServer(if data.tokens>0 then "use" else "buy")
end
local function start()
 if data and not data.loading and (data.phase=="lobby" or data.phase=="over") then event:FireServer("start") end
end
primary.Activated:Connect(start)
second.Activated:Connect(buy)
swap.Activated:Connect(function() event:FireServer("swap") end)
shoot.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch then firingTouch=i held=true end end)
Input.InputBegan:Connect(function(i,used)
 if used or Input:GetFocusedTextBox() then return end
 local name=i.KeyCode.Name
 if not playing() then
  if name=="Return" or name=="ButtonA" then start() elseif name=="ButtonY" then buy() end
  return
 end
 if i.UserInputType==Enum.UserInputType.MouseButton1 or name=="ButtonR2" then held=true
 elseif name=="LeftShift" or name=="RightShift" then sprint(true)
 elseif name=="ButtonL3" then sprint(not running)
 elseif name=="C" or name=="LeftControl" or name=="ButtonB" then dive()
 elseif name=="F" or name=="DPadUp" then lightOn=not lightOn
 elseif name=="G" or name=="ButtonL1" then throw()
 elseif name=="Q" or name=="ButtonY" then event:FireServer("swap")
 elseif name=="R" or name=="ButtonR1" then reload()
 elseif name=="V" or name=="ButtonR3" then stab()
 else
  local g=({One=1,Two=2,Three=3,Four=4,Five=5,Six=6,Seven=7})[name]
  if g then event:FireServer("swap",g) end
 end
end)
Input.InputEnded:Connect(function(i)
 if i.KeyCode.Name=="LeftShift" or i.KeyCode.Name=="RightShift" then sprint(false) end
 if i==firingTouch or i.UserInputType==Enum.UserInputType.MouseButton1 or i.KeyCode.Name=="ButtonR2" then held=false firingTouch=nil end
end)
Input.WindowFocusReleased:Connect(function() held=false sprint(false) end)
local function remove(id)
 local a=enemies[id]
 if a then if a.huelle then a.huelle:release() a.huelle=nil end a.rig:Destroy() enemies[id]=nil end
end
local function wipe()
 for id in enemies do remove(id) end
 fallen={}
end
local function fx(cf,size,h,sec,goal,ball,alpha)
 local p=new("Part",workspace,{Name="Lichtimpuls",CFrame=cf,Size=size,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Material=Enum.Material.Neon,Color=h,Transparency=alpha or .17})
 if ball then p.Shape=Enum.PartType.Ball end
 ease(p,sec,{Size=goal,Transparency=1})
 game:GetService("Debris"):AddItem(p,sec+.03)
end
local function beam(a,b,h)
 local l=(a-b).Magnitude
 if l<.05 then return end
 fx(CFrame.lookAt((a+b)/2,b),V(.045,.045,l),h,.068,V(.015,.015,l))
end
local charges={}
local ice=col("71E4FC")
local function orb(points,start,duration)
 local p=new("Part",workspace,{Name="Impulsgranate",Size=V(.51,.51,.51),Shape=Enum.PartType.Ball,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Material=Enum.Material.Neon,Color=ice,CFrame=C(points[1])})
 new("PointLight",p,{Range=7,Brightness=1.6,Color=ice})
 table.insert(charges,{p=p,points=points,start=start,duration=duration})
 game:GetService("Debris"):AddItem(p,2)
end
local function animateOrbs(t)
 for i=#charges,1,-1 do
  local q=charges[i]
  local progress=(t-q.start)/q.duration
  if t>q.start+q.duration+.25 then
   q.p:Destroy() table.remove(charges,i)
  else
   local f=math.clamp(progress,0,.99999)*(#q.points-1)
   local index=math.floor(f)+1
   local pos=q.points[index]:Lerp(q.points[index+1],f%1)
   q.p.CFrame=C(pos)
   if progress>=1 then q.p.Color=white end
  end
 end
end
local function waveFX(pos,uid,hits,cash)
 fx(C(pos),V(1,1,1),ice,.32,V(19,19,19),true,.78)
 fx(C(pos),V(1,.24,1),white,.42,V(26,.13,26),true,.48)
 local distance=(workspace.CurrentCamera.CFrame.Position-pos).Magnitude
 if distance<55 then sound("impact_explosion_03.mp3",.45*(1-distance/55),.81) end
 if uid==me.UserId and hits>0 then show("Impuls   /   "..hits.." getroffen   ·   +"..cash.." CR",ice,1.4) end
end
local function splinters(cf,fixed)
 local distance=(workspace.CurrentCamera.CFrame.Position-cf.Position).Magnitude
 if distance>50 then return end
 sound("action_jump_land.mp3",.58*(1-distance/50),if fixed then 1.49 else .78)
 for j=1,if fixed then 3 else 9 do
  local p=new("Part",workspace,{Name="Splitter",Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Color=col(if j%2==0 then "AC7F51" else "784D32"),Material=Enum.Material.Wood,Size=V(.14+j*.087,.098,.15),CFrame=cf*C(math.random(-31,31)*.1,0,.14)})
  ease(p,.34+j*.025,{CFrame=p.CFrame*C(.07*j,-2-j*.11,.15*j)*CFrame.Angles(j*.273,.4,j),Transparency=1})
  game:GetService("Debris"):AddItem(p,.64)
 end
end
local function castray(uid,origin,dest,gun,level,jumps,hit,cash,crit,amount,target)
 -- Trefferreaktion am getroffenen Infizierten
 local struck=target and enemies[target]
 if struck then
  struck.flinch=math.min(1.2,(struck.flinch or 0)+(if crit then 1 else .65))
  struck.flinchSide=if math.random()<.5 then -1 else 1
 end
 local own=uid==me.UserId
 if own and playing() then
  origin=(workspace.CurrentCamera.CFrame*(if gun==1 then C(.38,-.34,-2.61) else C(.38,-.44,-4.26))).Position
  fx(C(origin),V(.31,.28,.41),gold,.072,V(.11,.085,.12),true)
  kick=1
  sound("impact_explosion_03.mp3",if gun==3 then .23 else .135,({2.1,1.74,1.07,2.4,1.52,1.24,1.41})[gun]+math.random()*.09)
  if hit then
   burst(dest,(origin-dest).Unit*.3+V(0,.4,0),if crit then 18 else 8)
   hitAt=now()
   critical=crit==true
   damageText.Text=(if critical then "KOPF  ×2,25    " else "")..tostring(amount or 0)
   damageText.TextColor3=if critical then gold else white
   damageText.TextTransparency=0 damageText.TextStrokeTransparency=.37
   if critical then sound("volume_slider.ogg",.19,1.7) end
   if cash>0 then
    moneyPop.Text="+"..cash.." CR"
    moneyPop.TextTransparency=0 moneyPop.TextStrokeTransparency=.4
    ease(moneyPop,.81,{TextTransparency=1,TextStrokeTransparency=1})
    sound("action_jump_land.mp3",.38,1.44)
   end
  end
 end
 if not own and hit then burst(dest,(origin-dest).Unit*.3+V(0,.4,0),8) end
 local c=col(P.guns[gun].color)
 beam(origin,dest,c)
 local radius=if gun==3 and hit then 6 else (if hit then 1.2 else .48)
 fx(C(dest),V(.15,.15,.15),c,.18,V(radius,radius,radius),true)
 for _,p in jumps do beam(dest,p,c) end
end
local lock=false
local nightfall=-100
-- Regie: Grafikstufe, Gewitter, Spuk, Vorhänge
Regie.start({map=map,lighting=game:GetService("Lighting"),ui=ui,tier=settings.tier,flash=settings.flash,nightfall=function() nightfall=now() end})
for name,v in settings.volumes do Regie.setVolume(name,v) end
-- Roter Rand bei wenig Leben, dazu Herzschlag
for i,v in {{0,0,1,.22,90},{0,.78,1,.22,-90},{0,0,.16,1,0},{.84,0,.16,1,180}} do
 local f=new("Frame",hud,{Position=scale(v[1],v[2]),Size=scale(v[3],v[4]),BackgroundColor3=col("8C0000"),BorderSizePixel=0,BackgroundTransparency=1,ZIndex=0})
 new("UIGradient",f,{Rotation=v[5],Transparency=NumberSequence.new(0,1)})
 cine.vignette[i]=f
end
function cine.low(t,m)
 local share=if m and m.max and m.max>0 then (m.hp or 0)/m.max else 1
 local danger=math.clamp((.4-share)/.3,0,1)
 if danger>0 and m.alive and t>=cine.beat then
  cine.beat=t+(1.05-.45*danger)
  cine.beatAt=t
  Regie.play("heartbeat",.25+.35*danger,.42)
  task.delay(.24,function() Regie.play("heartbeat",.18+.25*danger,.4) end)
 end
 local pulse=math.max(0,1-(t-cine.beatAt)/.5)
 local alpha=1-danger*(.6+.3*pulse)
 for _,f in cine.vignette do f.BackgroundTransparency=alpha end
end
local function cameraMode()
 local cam=workspace.CurrentCamera
 if not cam then return end
 if playing() then
  local h=me.Character and me.Character:FindFirstChildOfClass("Humanoid")
  if not h or h.Health<=0 then return end
  if not lock or cam.CameraSubject~=h then
   cam.CameraSubject=h
   cam.CameraType=Enum.CameraType.Custom
   me.CameraMode=Enum.CameraMode.LockFirstPerson
   local r=me.Character:FindFirstChild("HumanoidRootPart")
   if r then cam.CFrame=CFrame.lookAt(r.Position+V(0,1.5,0),V(0,4,27)) end
   cam.FieldOfView=76
   Input.MouseIconEnabled=false lock=true
  end
 elseif lock or cam.CameraType~=Enum.CameraType.Scriptable then
  me.CameraMode=Enum.CameraMode.Classic
  cam.CameraType=Enum.CameraType.Scriptable
  Input.MouseIconEnabled=true
  Input.MouseBehavior=Enum.MouseBehavior.Default
  lock=false
 end
end
-- Seitenfenster: Score nach dem Tod mit zwei Bestenlisten, oder Skin-Spind
local scoreData=nil
local lastSkinKey=""
local lastPhase=nil
local openSide
do -- Seitenfenster: Hilfsfunktionen nur hier sichtbar (Grenze für lokale Namen)
local function clearSide() for _,o in sideBody:GetChildren() do o:Destroy() end end
local function boardTable(x,title,list,empty)
 local f=box(sideBody,x,150,232,224,col("10161A"),8)
 face(text(f,string.upper(title),10,5,212,22,16,gold),OSWALD)
 if #list==0 then text(f,empty,10,34,212,40,13,gray) return end
 text(f,"#",10,30,20,16,12,gray) text(f,"Name",32,30,110,16,12,gray)
 text(f,"Wellen",140,30,44,16,12,gray,right) text(f,"Kills",184,30,40,16,12,gray,right)
 for i,r in list do
  if i>10 then break end
  local y=48+(i-1)*17
  local c=if r.id==me.UserId then gold else white
  text(f,tostring(i),10,y,20,16,13,c) text(f,r.name,32,y,108,16,13,c)
  text(f,tostring(r.waves),140,y,44,16,13,c,right) text(f,tostring(r.kills),184,y,40,16,13,c,right)
 end
end
local function renderScore()
 sideTitle.Text="SCHICHTBERICHT"
 local sc=scoreData
 if not sc then text(sideBody,"Noch kein Lauf beendet.",22,10,470,30,16,gray) return end
 local stats={{"Wellen überlebt",sc.waves},{"Zombies getötet",sc.kills},{"Kopfschüsse",sc.headshots},
  {"Messer-Kills",sc.stabs},{"Verdient",tostring(sc.earned).." CR"},{"Gestorben (gesamt)",sc.deaths}}
 for i,v in stats do
  local x=22+((i-1)%3)*162
  local y=4+math.floor((i-1)/3)*64
  local f=box(sideBody,x,y,152,56,col("10161A"),8)
  text(f,v[1],10,6,132,16,12,gray)
  face(text(f,tostring(v[2]),10,22,132,30,26,white),OSWALD)
 end
 text(sideBody,if sc.paid then "Dieser Lauf zählt zu  ·  Mit Käufen (Wiederbelebung gekauft)" else "Dieser Lauf zählt zu  ·  Legit",22,128,476,18,13,if sc.paid then gold else mint)
 boardTable(22,"Bestenliste  ·  Legit",sc.legit or {},"Noch keine Einträge.")
 boardTable(266,"Bestenliste  ·  Mit Käufen",sc.bought or {},"Noch keine Einträge mit gekauften Vorteilen.")
end
local function renderLocker()
 sideTitle.Text="WAFFENSKINS"
 local m=data or {}
 local owned=m.skins or {}
 for i,k in P.skins do
  local x=22+((i-1)%2)*244
  local y=4+math.floor((i-1)/2)*80
  local on=m.skin==k.id
  local b=new("TextButton",sideBody,{Text="",Position=off(x,y),Size=off(232,72),BackgroundColor3=if on then col("1C2A28") else col("10161A"),BorderSizePixel=0,AutoButtonColor=true})
  round(b,8)
  stroke(b,if on then mint else slate,if on then .1 else .5)
  local sw=box(b,10,12,48,48,col(k.metal or "2B2E31"),6)
  if k.poly then box(sw,24,0,24,48,col(k.poly),0) end
  text(b,k.name,68,10,154,24,17,white)
  local state
  if owned[k.id] then state=if on then "Ausgerüstet" else "Freigeschaltet  ·  wählen"
  elseif k.need then state=if k.need.waves then "Freispielen: Welle "..k.need.waves else "Freispielen: "..k.need.kills.." Kills"
  elseif k.robux then state="Kaufen  ·  "..k.robux.." Robux"
  else state="" end
  text(b,state,68,38,154,22,13,if owned[k.id] then mint elseif k.robux then gold else gray)
  b.Activated:Connect(function()
   if owned[k.id] then event:FireServer("skin",k.id)
   elseif k.robux then event:FireServer("skinbuy",k.id) end
  end)
 end
 text(sideBody,if m.demo then "Im Studio sind Robux-Skins kostenlos testbar." else "Robux-Skins sind reine Optik und geben keinen Spielvorteil.",22,334,476,30,13,gray)
end
function cine.settings()
 sideTitle.Text="EINSTELLUNGEN"
 local function row(y,label,note,options,current,pick)
  text(sideBody,label,22,y,160,22,16,white)
  text(sideBody,note,180,y+2,318,18,11,gray)
  local w=math.floor((476-(#options-1)*8)/#options)
  for i,o in options do
   local on=o[1]==current
   local b=button(sideBody,o[2],22+(i-1)*(w+8),y+24,w,30,if on then col("1C2A28") else col("10161A"),if on then mint else gray)
   stroke(b,if on then mint else slate,if on then .1 else .6)
   b.Activated:Connect(function() pick(o[1]) sound("clickfast.wav",.1,1.3) openSide("settings") end)
  end
 end
 local tiers={}
 for _,q in P.quality do table.insert(tiers,{q.id,q.name}) end
 row(0,"Grafikqualität","Schatten, Licht, Staub, Blut, Figuren. Ziel: 60 FPS.",tiers,settings.tier,function(v)
  settings.tier=v Regie.setTier(v)
 end)
 row(62,"Kamerawackeln","Kopfbewegung beim Laufen, Rütteln bei Treffern.",{{true,"An"},{false,"Aus"}},settings.shake,function(v) settings.shake=v end)
 row(124,"Lichtblitze","Gewitterblitze (für lichtempfindliche Spieler).",{{1,"100 %"},{.5,"50 %"},{0,"Aus"}},settings.flash,function(v)
  settings.flash=v Regie.setFlash(v)
 end)
 -- Lautstärke je Gruppe: zwei Spalten mit − / +
 text(sideBody,"Lautstärke",22,190,476,22,16,white)
 for i,g in Regie.GROUPS do
  local x,y=22+((i-1)%2)*244,216+math.floor((i-1)/2)*34
  local v=settings.volumes[g[1]] or 1
  text(sideBody,g[2],x,y+6,92,20,13,gray)
  text(sideBody,math.floor(v*100+.5).." %",x+130,y+6,56,20,13,white)
  for k,dv in {{-1,"−"},{1,"+"}} do
   local b=button(sideBody,dv[2],x+(if k==1 then 96 else 190),y+2,30,26,col("10161A"),mint)
   stroke(b,slate,.6)
   b.Activated:Connect(function()
    settings.volumes[g[1]]=math.clamp(math.floor((v+dv[1]*.1)*10+.5)/10,0,1)
    Regie.setVolume(g[1],settings.volumes[g[1]])
    sound("clickfast.wav",.1,1.3) openSide("settings")
   end)
  end
 end
 text(sideBody,"Die Einstellungen gelten für diese Sitzung.",22,358,476,20,12,gray)
end
openSide=function(mode)
 sideMode=mode
 side.Visible=mode~=nil
 clearSide()
 if mode=="score" then renderScore() elseif mode=="skins" then renderLocker() elseif mode=="settings" then cine.settings() end
 layout()
end
end
sideClose.Activated:Connect(function() openSide(nil) end)
lockerButton.Activated:Connect(function() openSide(if sideMode=="skins" then nil else "skins") end)
boardButton.Activated:Connect(function() openSide(if sideMode=="score" then nil else "score") end)
cine.button.Activated:Connect(function() openSide(if sideMode=="settings" then nil else "settings") end)
event.OnClientEvent:Connect(function(action,...)
 local a,b=...
 if action=="state" then
  local skinKey=tostring(a.skin)
  for id in a.skins or {} do skinKey..=id end
  local refresh=sideMode=="skins" and skinKey~=lastSkinKey
  lastSkinKey=skinKey
  data=a
  update()
  if refresh then openSide("skins") end
  if sideMode and ((a.phase=="fight" or a.phase=="pause") and a.alive or (a.phase=="lobby" and lastPhase~="lobby")) then openSide(nil) end
  if lastPhase=="fight" and a.phase=="pause" and a.alive then show("WELLE "..string.format("%02d",a.wave).." GESCHAFFT",white,3) end
  lastPhase=a.phase
  cameraMode()
  if data.phase=="pause" then wipe() end
 elseif action=="note" then show(a)
 elseif action=="reward" then show(a,gold,3.8) sound("volume_slider.ogg",.23,1.14)
 elseif action=="round" then
  if a%5==0 then nightfall=now() end
  show(if a%5==0 then "KOLOSS   /   WELLE "..a else "WELLE   "..a,if a%5==0 then red else mint)
  sound("impact_explosion_03.mp3",.22,.63)
 elseif action=="clear" then
  nightfall=-100
  wipe() endDraw()
  for _,q in charges do q.p:Destroy() end
  charges={} hitAt=0 moneyPop.Text=""
  for _,o in debris do o:Destroy() end
  debris={}
  for _,o in pools do o:Destroy() end
  pools={}
  for id in powers do unpower(id,false) end
 elseif action=="draw" then beginDraw(...)
 elseif action=="dive" then beginDive(...)
 elseif action=="beam" then castray(...)
 elseif action=="drop" then
  fallen[a]=now() fall(...)
 elseif action=="orb" then orb(...)
 elseif action=="wood" then splinters(...)
 elseif action=="pulse" then waveFX(...)
 elseif action=="power" then power(...)
 elseif action=="unpower" then unpower(...)
 elseif action=="stab" then
  if b then burst(b,V(0,.6,0),22) sound("ouch.ogg",.18,1.3) end
 elseif action=="score" then
  scoreData=a
  openSide("score")
 elseif action=="spuk" then
  Regie.spook(a,b,select(3,...))
 elseif action=="hurt" then
  cine.shake=now()
  flash.BackgroundTransparency=.63
  ease(flash,.33,{BackgroundTransparency=1})
  sound("ouch.ogg",.32,.82)
 end
end)
move.OnClientEvent:Connect(function(b,t)
 if t<=lastPacket or not data or data.phase~="fight" then return end
 lastPacket=t
 for offset=0,buffer.len(b)-13,13 do
  local id=buffer.readu32(b,offset)
  if fallen[id] then continue end
  local kind=buffer.readu8(b,offset+11)
  local pos=V(buffer.readi16(b,offset+4)/100,0,buffer.readi16(b,offset+6)/100)
  local a=enemies[id]
  if not a then
   a=I.new(id,kind,pos)
   enemies[id]=a
  end
  a.stage=buffer.readu8(b,offset+12)
  if not a.time then a.rot=buffer.readi16(b,offset+8)/1000 end
  a.goal=pos a.yaw=buffer.readi16(b,offset+8)/1000 a.health=buffer.readu8(b,offset+10)/255 a.time=t
 end
 for id,a in enemies do if t-a.time>.33 then remove(id) end end
 for id,tm in fallen do if t-tm>2 then fallen[id]=nil end end
end)
local lastGrowl=0
local steps=new("Sound",ui,{SoundId="rbxasset://sounds/action_footsteps_plastic.mp3",Looped=true,Volume=0,PlaybackSpeed=.76,SoundGroup=Regie.group("Gegner")})
steps:Play()

-- Licht und Regen der Karte; die Hilfsnamen bleiben im Block (Grenze für lokale Namen)
local ambience
do
local lights,rain,alarms,contacts,ceiling={},{},{},{},{}
local choke=0
for _,o in map:GetDescendants() do
 if o.Name=="Flackerlicht" then table.insert(lights,o)
 elseif o.Name=="Regen" then table.insert(rain,{o,o.CFrame,o.Position.Y})
 elseif o.Name=="Lichtband" and o.Material==Enum.Material.Neon then
  local surface=o:FindFirstChildOfClass("SurfaceLight")
  table.insert(ceiling,{o,surface,surface and surface.Brightness or 0})
 elseif o.Name=="Kontakt" then table.insert(contacts,o)
 elseif o.Name=="Alarm" then table.insert(alarms,o) end
end
local nextFx=0
ambience=function(t)
 if t<nextFx then return end
 nextFx=t+.055
 local age=now()-nightfall
 local dim=math.clamp(math.min(age/.8,(6-age)/1.8),0,1)
 if math.abs(choke-dim)>.005 or (choke~=0 and dim==0) then
  choke=dim
  for _,q in ceiling do
   q[1].Transparency=dim*.84
   if q[2] then q[2].Brightness=q[3]*(1-.93*dim) end
  end
 end
 for _,o in lights do
  local alpha=if math.noise(o.Position.X,t*.57,o.Position.Z)>.21 then .82 else .13
  o.Transparency=alpha
  local light=o:FindFirstChildOfClass("SurfaceLight")
  if light then light.Brightness=.88*(1-alpha) end
 end
 for _,o in alarms do
  local light=o:FindFirstChildOfClass("PointLight")
  if light then light.Brightness=1.42+.92*math.sin(3*t) end
 end
 for i,o in contacts do
  local spark=math.sin(t*1.72+i*3.86)>.954
  o.Transparency=spark and .07 or .88
  local light=o:FindFirstChildOfClass("PointLight")
  if light then light.Brightness=spark and 1.65 or .035 end
 end
 for i,r in rain do
  local y=4.2+((r[3]-4.2-t*(8+i%6))%8.4)
  r[1].CFrame=r[2]+V(0,y-r[3],0)
 end
end
end
local time=0
local preview=nil
local function idle(cam,dt)
 if not preview then
  preview=I.new(17,1,V(10,0,9))
  preview:skin(true)
  preview.health=1
 end
 local p=V(10+math.sin(time*.25)*1.45,0,9+math.cos(time*.41)*1.8)
 preview.goal=p
 preview.yaw=math.atan2(p.X-cam.CFrame.X,p.Z-cam.CFrame.Z)
 preview:animate(dt,cam.CFrame.Position)
end
Run:BindToRenderStep("Nachtschicht",Enum.RenderPriority.Camera.Value+2,function(dt)
 time+=dt
 local cam=workspace.CurrentCamera
 if not cam then return end
 cameraMode()
 ambience(time)
 local t=now()
 Regie.step(t,dt,cam)
 Regie.mood(if not data or not playing() or data.phase=="pause" then "calm" elseif data.wave%5==0 then "boss" else "fight")
 showDraw(t)
 animateOrbs(t)
 animatePowers(t)
 if not playing() then
  torch.Enabled=false bounce.Enabled=false
  cam.CFrame=CFrame.lookAt(V(11+3*math.sin(time*.15),7,19),V(-3,6,-9))
  cam.Focus=C(-3,5,-9)
  cam.FieldOfView=69
  torchPart.CFrame=cam.CFrame
  bounce.Enabled=true
  bounce.Brightness=.88
  if data and data.phase=="lobby" then idle(cam,dt) end
  -- Titel flackert wie eine kaputte Leuchtschrift
  local n=math.noise(time*2.3,.5)
  title.TextTransparency=if n>.36 then .35 else 0
  ghost.Position=off(23+math.noise(time*7,1.1)*5,47)
  Input.MouseBehavior=Enum.MouseBehavior.Default
  Input.MouseIconEnabled=true
 else
  if preview then preview.rig:Destroy() preview=nil end
  local m=data
  local dip=feedback(cam,dt,t)
  cine.low(t,m)
  local waitTime=math.max(0,math.ceil(m.ends-t))
  local zone=P.rooms[P.room(cam.CFrame.X,cam.CFrame.Z)]
  room.Text=zone.name room.TextColor3=col(zone.color)
  local lv=cam.CFrame.LookVector
  local heading=math.deg(math.atan2(lv.X,-lv.Z))%360
  look.strip.Position=off(math.floor(180-(heading+360)*3),0)
  if m.phase=="pause" then
   waveText.Text=string.format("WELLE %02d",m.wave)
   detail.Text=if m.wave==0 then "BEREIT MACHEN" else "VERSORGUNGSPAUSE"
   look.center.Text=if m.wave==0 then "ERSTE WELLE IN "..waitTime else "NÄCHSTE WELLE IN "..waitTime
  else
   waveText.Text=string.format("WELLE %02d",m.wave)
   detail.Text=(if m.wave%5==0 then "KOLOSS   ·   " else "")..m.left.." INFIZIERTE"
   look.center.Text=""
  end
  local bl={}
  local b=m.boosts or {}
  if t<(b.kill or 0) then table.insert(bl,"TODESSTOSS  "..math.ceil(b.kill-t)) end
  if t<(b.cash or 0) then table.insert(bl,"DOPPELSOLD  "..math.ceil(b.cash-t)) end
  boostLine.Text=table.concat(bl,"     ")
  boostLine.TextColor3=if t<(b.kill or 0) then col("FF4A3A") else col("FFD24A")
  helper.Visible=true
  if t<m.protect and m.wave>0 then hint.Text="Schutz  ·  "..math.ceil(m.protect-t).." s"
  elseif m.wave==0 then hint.Text=if touch then "Am Fenster Brett anbringen" else "E halten   /   Fenster verbarrikadieren"
  elseif m.phase=="pause" and m.wave==1 then hint.Text="Fenster prüfen   /   Bretter sind kostenlos"
  elseif m.phase=="pause" and m.wave==2 then hint.Text="Schleuse 600 CR   /   Kiste 750 CR"
  elseif m.phase=="pause" then hint.Text="Resonator im OP  ·  "..P.price(m.level).." CR"
  elseif (m.mag or 0)==0 and (m.res or 0)==0 then hint.Text="Keine Munition  ·  Waffe wechseln oder am Automaten nachkaufen"
  elseif (m.mag or 0)<=math.floor((m.cap or 1)*.25) and (m.reloading or 0)==0 then hint.Text=if touch then "LADEN tippen" else "R  ·  Nachladen"
  else helper.Visible=false end
  local busy=(m.reloading or 0)>0 or t-knifeAt<.45
  if held and t>=nextFire and not busy and t-diveStart>.68 then
   nextFire=t+P.guns[m.gun].interval*(if m.perks.storm then .74 else 1)
   if (m.mag or 0)>0 then
    m.mag-=1
    event:FireServer("fire",cam.CFrame.LookVector,lastPacket)
   else
    nextFire=t+.35
    sound("clickfast.wav",.25,2.2)
    event:FireServer("fire",cam.CFrame.LookVector,lastPacket)
   end
  end
  kick*=math.exp(-dt*15)
  -- Nachladen: Waffe kippt weg und kommt zurück; Messer: Waffe taucht ab
  local rl=0
  if (m.reloading or 0)>0 and reloadEnd>reloadStart then
   local q=math.clamp((t-reloadStart)/(reloadEnd-reloadStart),0,1)
   rl=math.sin(math.pi*math.min(1,q*1.15))
  end
  local ks=math.clamp(1-math.abs((t-knifeAt)-.22)/.23,0,1)
  if device then device:animate(cam.CFrame,time,kick,speedBlend,dip,rl,ks) end
  if knife then
   local alpha=(t-knifeAt)/.45
   if alpha>=1 then knife.rig:Destroy() knife=nil else knife:animate(cam.CFrame,alpha) end
  end
  local fade=math.clamp((t-hitAt-.24)*4,0,1)
  damageText.TextTransparency=fade damageText.TextStrokeTransparency=.37+.63*fade
  for _,o in ticks do o.BackgroundColor3=if t-hitAt<.15 then (if critical then gold else red) else white end
  aim.Rotation=if t-hitAt<.15 then 45 else 0
 end
 local eye=cam.CFrame.Position
 local closest=100
 do
  -- Realistische Hüllen nur für die nächsten Gegner (Anzahl und Reichweite je Grafikstufe)
  local tq=Regie.tier(settings.tier)
  local near={}
  for _,e in enemies do if e.meshable then table.insert(near,{e,(e.pos-eye).Magnitude}) end end
  table.sort(near,function(x,y) return x[2]<y[2] end)
  for i,x in near do x[1]:skin(i<=(tq.meshes or 0) and x[2]<(tq.meshRange or 0)) end
 end
 for _,e in enemies do
  e.acc=(e.acc or 0)+dt
  local distance=(e.pos-eye).Magnitude
  closest=math.min(closest,distance)
  if e.acc>=(if distance<25 then 0 elseif distance<58 then .031 else .066) then
   e:animate(e.acc,eye,t)
   e.acc=0
  end
 end
 local activeHorde=playing() and data.phase=="fight"
 steps.Volume=if activeHorde then math.clamp((24-closest)/120,0,.15) else 0
 Regie.danger(if activeHorde then closest else 100)
 if activeHorde and t>lastGrowl then
  -- Jede Figur hat ihre eigene Stimme, räumlich an ihr, hinter Wänden gedämpft
  lastGrowl=t+.25
  for _,e in enemies do
   if not e.voiceAt then e.voiceAt=t+math.random()*6 end
   if t>e.voiceAt and (e.pos-eye).Magnitude<48 then
    e.voiceAt=t+5+math.random()*8
    Regie.voice(e.kind,(e.stage or 0)>0,function() return e.pos end)
   end
  end
 end
end)
task.spawn(function()
 for i=1,8 do
  if pcall(function() Gui:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false) Gui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false) end) then break end
  task.wait(.4)
 end
end)
repeat event:FireServer("sync") task.wait(1.2) until data
