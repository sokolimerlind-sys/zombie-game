-- Eigene Figuren aus Roblox-Bauteilen mit menschlichen Proportionen.
-- Die Gelenke werden lokal interpoliert; beim Tod übernimmt die Roblox-Physik (Ragdoll),
-- abgetrennte Gliedmaßen fliegen frei weiter.
local V,C,col=Vector3.new,CFrame.new,Color3.fromHex
local A=CFrame.Angles
local I={}
-- Realistische Hülle (Skinned Mesh), falls Modul und Modell vorhanden sind
pcall(function() I.Huelle=require(script.Parent:FindFirstChild("Huelle")) end)
-- Gelenkmaße vor der Skalierung k
local J={shoulderX=.6,shoulderY=1.16,upper=1,fore=1.3,hipX=.24,hipY=-.45,thigh=1.15,shin=1.12,neck=1.45}
I.J=J
local function make(m,name,sz,h,glow,shape)
 local p=Instance.new("Part")
 p.Name=name
 p.Size=sz
 p.Color=col(h)
 p.Anchored=true
 p.CanCollide=false
 p.CanTouch=false
 p.CanQuery=false
 p.CastShadow=not glow
 p.Material=if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
 p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
 if shape then p.Shape=shape end
 p.Parent=m
 return p
end
local function actor(name)
 local a={parts={},offsets={},poses={},rig=Instance.new("Model")}
 a.rig.Name=name a.rig.Parent=workspace
 function a:add(bone,cf,size,h,g,shape)
  local p=make(self.rig,bone,size,h,g,shape)
  table.insert(self.parts,p)
  table.insert(self.offsets,{bone,cf})
  return p
 end
 function a:move(pose)
  local n=0
  for i,t in self.offsets do
   local f=pose[t[1]]
   if f then n+=1 self.poses[n]=f*t[2] self.moving[n]=self.parts[i] end
  end
  for i=#self.moving,n+1,-1 do self.moving[i]=nil self.poses[i]=nil end
  workspace:BulkMoveTo(self.moving,self.poses,Enum.BulkMoveMode.FireCFrameChanged)
 end
 a.moving={}
 return a
end
local function ellipsoid(p)
 local mesh=Instance.new("SpecialMesh")
 mesh.MeshType=Enum.MeshType.Sphere
 mesh.Parent=p
end

-- Kleidung je Typ: Patient, Arzt, Pflegerin im Kasack, Hausmeister, Krankenschwester; dazu Hetzer und Pförtner
local OUTFITS={
 {top="76848A",gown=true,short=true},
 {top="948F84",pants="2A2D32",shoes="121212",coat=true,sleeves=true},
 {top="2F4A47",pants="2F4A47",shoes="1A1C1C",short=true},
 {top="30353C",pants="30353C",shoes="151311",sleeves=true,belt=true},
 {top="9C978C",shoes="6A665E",dress=true,legs="5E544A"},
}
function I.new(id,kind,pos)
 local boss,fast=kind==3,kind==2
 local crawl=kind==4
 local a=actor(if boss then "Der Pförtner" elseif fast then "Hetzer" elseif crawl then "Kriecher" else ({"Patient","Arzt","Pfleger","Hausmeister","Krankenschwester"})[id%5+1])
 local k=if boss then 1.32 else 1
 local v=id%5
 local skin=if boss then "5A534D" elseif fast then "6C6A60" elseif crawl then "77746A" else ({"6E6A5E","646A60","72685C","5E6258","6A6258"})[v+1]
 local outfit=if boss then {top="1B1C20",pants="141518",shoes="0C0C0E",sleeves=true} elseif fast then {pants="3A2A22"} elseif crawl then OUTFITS[1] else OUTFITS[v+1]
 local dark,blood,old,bone="0A0707","4A0707","2C0605","A99A80"
 local eyes=if boss then "FF3C18" elseif fast then "FF963B" elseif crawl then "D8F0FF" else "FFD890"
 local thin=if fast then .82 elseif boss then 1.18 else 1
 a.meshable=kind==1 or kind==4
 a.pos=pos a.goal=pos a.kind=kind a.rot=0 a.yaw=0 a.phase=id*.768 a.k=k a.id=id
 -- kind: "skin", "cloth", "metal" oder "glow"
 local function bit(b,kindOf,x,y,z,w,h,d,c,rx,ry,rz,block)
  local glow=kindOf=="glow"
  local p=a:add(b,C(x*k,y*k,z*k)*A(rx or 0,ry or 0,rz or 0),V(w,h,d)*k,c or skin,glow)
  if kindOf=="cloth" then p.Material=Enum.Material.Fabric
  elseif kindOf=="metal" then p.Material=Enum.Material.CorrodedMetal
  elseif kindOf=="skin" then p.Material=Enum.Material.SmoothPlastic end
  if not block then ellipsoid(p) end
  return p
 end
 local function S(b,...) return bit(b,"skin",...) end
 local function F(b,...) return bit(b,"cloth",...) end
 local function M(b,...) return bit(b,"metal",...) end
 -- Stoff, falls eine Farbe gesetzt ist, sonst nackte Haut
 local function cloth(b,c,x,y,z,w,h,d,rx,ry,rz)
  if c then return F(b,x,y,z,w,h,d,c,rx,ry,rz) end
  return S(b,x,y,z,w,h,d,skin,rx,ry,rz)
 end
 -- Becken
 local hipCloth=outfit.pants or (if outfit.gown or outfit.dress then outfit.top else nil)
 cloth("Becken",hipCloth,0,-.3,.02,.96*thin,.62,.64)
 cloth("Becken",outfit.pants,0,-.5,.06,.8*thin,.42,.56)
 for _,s in {-1,1} do cloth("Becken",outfit.pants,s*.19,-.42,.15,.46,.48,.42) end
 if outfit.gown then F("Becken",0,-.72,.04,1.06,.62,.72,outfit.top) F("Becken",.2,-1,-.15,.5,.5,.12,outfit.top,.2,0,.3) end
 if outfit.coat then F("Becken",0,-.75,.12,1.08,1,.7,outfit.top) end
 if outfit.dress then F("Becken",0,-.62,.02,1.12,.9,.78,outfit.top) F("Becken",-.15,-.95,-.2,.55,.45,.14,"5A0A08",.1,0,-.2) end
 if outfit.belt then
  F("Becken",0,-.12,0,1*thin,.12,.68,"1E1A16")
  M("Becken",0,-.12,-.33,.14,.1,.05,"6A6458",0,0,0,true)
  for _,s in {-1,1} do F("Becken",s*.42,-.3,.05,.18,.3,.22,"2A2620") end
 end
 -- Rumpf
 local top=outfit.top
 cloth("Rumpf",top,0,.36,.02,.88*thin,1.02,.56)
 cloth("Rumpf",top,0,.82,.01,1.1*thin,1.04,.63)
 cloth("Rumpf",top,0,1.2,.04,.94*thin,.46,.5)
 for _,s in {-1,1} do cloth("Rumpf",top,s*J.shoulderX*thin,J.shoulderY,.01,.42,.42,.42) end
 S("Rumpf",0,J.neck,-.03,.27*thin,.6,.27,skin,.15)
 if not top then
  -- Ausgemergelt: Rippen, Schlüsselbein, Wirbelsäule
  for _,s in {-1,1} do
   for i=0,4 do S("Rumpf",s*.33,.62+i*.13,-.24,.34,.045,.2,"4E4C44",0,s*.4,s*(.35-i*.04)) end
   S("Rumpf",s*.27,1.3,-.22,.42,.07,.08,"8A867A",0,0,s*.25)
  end
  for i=0,6 do S("Rumpf",0,.15+i*.17,.27,.07,.08,.06,"57554C") end
 elseif outfit.coat then
  for _,s in {-1,1} do F("Rumpf",s*.27,.85,-.3,.18,1,.08,"8D897E",0,0,s*.08) end
  S("Rumpf",0,1.05,-.3,.26,.32,.06,skin)
  -- Stethoskop
  for _,s in {-1,1} do F("Rumpf",s*.18,1.05,-.32,.05,.5,.05,"141414",0,0,s*.3) end
 elseif outfit.gown then
  S("Rumpf",0,1.2,-.25,.46,.2,.1,skin)
  F("Rumpf",.1,.4,.3,.6,.9,.06,"5C6A70")
 elseif outfit.dress then
  F("Rumpf",0,.7,-.31,.36,.5,.04,"C8C4B8")
  F("Rumpf",-.2,1,-.32,.1,.1,.03,"7A0E0C")
 end
 -- Wunden und Blut
 S("Rumpf",-.18+v*.08,.72,-.31,.42,.5,.07,old,0,0,.3)
 S("Rumpf",.2,.3,-.28,.32,.62,.06,blood,0,0,-.2)
 if v==2 and not boss then
  S("Rumpf",.05,.82,-.31,.36,.34,.08,"1A0202")
  for i=0,2 do S("Rumpf",.05,.72+i*.1,-.34,.3,.035,.04,bone) end
 end
 if boss then
  for _,s in {-1,1} do
   M("Rumpf",s*.62,1.32,0,.72,.34,.78,"3A3129",0,0,-s*.3)
   M("Rumpf",s*.3,.75,-.36,.1,1.2,.08,"1E2222",0,0,s*.35,true)
  end
  M("Rumpf",0,.95,-.36,.95,.12,.08,"2A2E2E",0,0,0,true)
 end
 -- Kopf: Schädel, Wangenknochen, eingefallene Augen, Nase, Ohren, Zähne
 S("Kopf",0,.1,.04,.62,.74,.72)
 S("Kopf",0,-.1,-.08,.5,.46,.52)
 S("Kopf",0,.15,-.27,.5,.1,.14,"55554A")
 for _,s in {-1,1} do
  S("Kopf",s*.17,-.03,-.24,.18,.12,.18)
  S("Kopf",s*.2,-.15,-.2,.14,.16,.14,"4A4A40")
  S("Kopf",s*.12,.06,-.29,.16,.12,.1,dark)
  bit("Kopf","glow",s*.12,.06,-.335,if s==1 and v==1 then .025 else .045,if s==1 and v==1 then .025 else .04,.02,eyes)
  S("Kopf",s*.31,0,.03,.08,.2,.15)
 end
 S("Kopf",0,-.03,-.36,.09,.16,.1)
 S("Kopf",0,-.1,-.39,.08,.04,.04,dark)
 for j=-2,2 do if (id+j)%4~=1 then S("Kopf",j*.045,-.21,-.3+math.abs(j)*.02,.035,.06,.03,bone) end end
 S("Kopf",.03,-.17,-.31,.14,.05,.04,old)
 S("Kopf",.12,.22,-.3,.12,.08,.04,old)
 if boss then
  for j=-2,2 do M("Kopf",j*.11,-.05,-.38,.03,.55,.03,"2A2D2B",0,0,0,true) end
  M("Kopf",0,.2,-.38,.6,.04,.04,"2A2D2B",0,0,0,true)
  M("Kopf",0,.42,.04,.7,.18,.78,"1A1C1E")
 elseif v==0 or fast then
  S("Kopf",.04,.38,.1,.58,.26,.62,"1A1714")
  S("Kopf",.2,.4,-.14,.16,.12,.16,old)
 elseif v==1 then S("Kopf",0,.36,.06,.66,.3,.76,"3A3630")
 elseif v==2 then F("Kopf",0,.39,.05,.68,.3,.78,"2D5856")
 elseif v==4 then
  S("Kopf",0,.33,.06,.66,.34,.76,"2A1E16")
  S("Kopf",0,.26,.38,.3,.3,.26,"2A1E16")
  F("Kopf",0,.5,0,.5,.14,.46,"C8C4B8",-.2)
  bit("Kopf","cloth",0,.51,-.235,.12,.035,.02,"7A0E0C",-.2,0,0,true)
  bit("Kopf","cloth",0,.51,-.236,.035,.11,.02,"7A0E0C",-.2,0,0,true)
 else S("Kopf",-.08,.38,.1,.6,.28,.66,"12100E") end
 -- Unterkiefer
 S("Kiefer",0,0,-.1,.4,.17,.38)
 S("Kiefer",0,.05,-.18,.3,.06,.22,"1A0303")
 for j=-2,2 do if (id+j)%3~=0 then S("Kiefer",j*.04,.07,-.26+math.abs(j)*.02,.035,.06,.03,bone) end end
 S("Kiefer",.04,-.06,-.25,.16,.12,.04,old)
 -- Arme und Beine
 for _,s in {-1,1} do
  local arm,fore,leg,foot="Arm"..s,"Hand"..s,"Bein"..s,"Fuss"..s
  local sleeve=if boss or outfit.sleeves then outfit.top else nil
  local short=if outfit.short or outfit.dress then outfit.top else nil
  cloth(arm,sleeve or short,0,-.1,0,.44,.48,.46)
  if not sleeve and short then F(arm,0,-.34,0,.38*thin,.4,.4*thin,short) end
  cloth(arm,sleeve,0,-.5,0,.3*thin,1.12,.32*thin)
  S(arm,0,-J.upper,0,.22,.24,.22)
  if v==3 and s==1 and not boss then S(arm,0,-.55,-.15,.2,.5,.06,blood) end
  cloth(fore,sleeve,0,-.42,0,.25*thin,1,.27*thin)
  if sleeve then F(fore,0,-.75,0,.27,.16,.29,sleeve) end
  S(fore,0,-.86,0,.15,.14,.17)
  S(fore,0,-1,-.02,.2,.26,.1,skin,.15)
  for f=0,3 do
   local x=(f-1.5)*.048
   S(fore,x,-1.22+math.abs(f-1.5)*.02,-.07,.042,.28-math.abs(f-1.5)*.03,.045,skin,.45)
   S(fore,x,-1.34+math.abs(f-1.5)*.02,-.14,.03,.08,.03,"2A2620",.9)
  end
  S(fore,-s*.1,-1.06,-.08,.05,.22,.05,skin,.5,0,-s*.5)
  if (id+s)%3==0 then S(fore,0,-.5,-.13,.12,.5,.04,"1E0202") S(fore,.02,-.5,-.14,.04,.42,.03,bone) end
  S(fore,0,-.65,.12,.14,.35,.05,blood)
  local legC=outfit.pants or outfit.legs
  cloth(leg,legC,0,-.08,0,.44*thin,.4,.46)
  cloth(leg,legC,0,-.56,.01,.42*thin,1.3,.45*thin)
  cloth(leg,legC,0,-J.thigh,-.02,.27,.3,.3)
  cloth(foot,legC,0,-.52,.03,.29*thin,1.18,.31*thin)
  cloth(foot,legC,0,-.35,.09,.26*thin,.56,.28)
  S(foot,0,-J.shin,0,.17,.15,.17)
  if outfit.shoes then F(foot,0,-J.shin-.06,-.14,.26,.2,.52,outfit.shoes)
  else S(foot,0,-J.shin-.07,-.14,.22,.14,.46) S(foot,0,-J.shin-.08,-.36,.2,.08,.08,"3A332A") end
  if fast then F(leg,0,-.9,-.1,.3,.4,.1,"2A1C16",0,0,.4*s) end
  if crawl then
   -- Kriecher: aufgeschürfte, blutverschmierte Beine, die nachgeschleift werden
   S(foot,0,-.7,.12,.24,.5,.08,blood)
   S(foot,0,-.2,.15,.2,.3,.06,old)
   S(leg,0,-.7,.18,.28,.6,.06,old)
  end
 end
 local plate=Instance.new("BillboardGui")
 plate.Name="Vitalwerte" plate.Size=UDim2.fromOffset(if boss then 105 else 50,if boss then 8 else 4)
 plate.AlwaysOnTop=false plate.MaxDistance=46 plate.StudsOffsetWorldSpace=V(0,k*3.6,0) plate.Parent=a.parts[1]
 local bg=Instance.new("Frame") bg.Size=UDim2.fromScale(1,1) bg.BackgroundColor3=col("14202D") bg.BorderSizePixel=0 bg.Parent=plate
 local bar=bg:Clone() bar.BackgroundColor3=col(eyes) bar.Parent=bg
 -- Hülle ein/aus (Abstand, Grafikstufe); ohne Modell bleibt die Teile-Figur
 function a:skin(on)
  if on and not self.huelle and self.meshable and I.Huelle then
   self.huelle=I.Huelle.attach(self,J)
   if not self.huelle then self.meshable=false end
  elseif self.huelle then self.huelle:show(on) end
 end
 function a:animate(dt,here,time)
  local last=self.pos
  self.pos=self.pos:Lerp(self.goal,1-math.exp(-dt*21))
  -- Schrittphase folgt der zurückgelegten Strecke: keine rutschenden Füße
  local moved=Vector3.new(self.pos.X-last.X,0,self.pos.Z-last.Z).Magnitude
  if moved>4 then moved=0 end
  local stride=if fast then 1.22 elseif boss then 1.0 elseif crawl then 1.7 else 1.42
  local idle=if fast then 1.8 elseif boss then 1.1 elseif crawl then .9 else 1.25
  self.gait=(self.gait or 0)+(if (self.stage or 0)>0 then dt*(if fast then 11.6 elseif boss then 5.2 elseif crawl then 4.1 else 6.4) else moved*stride+dt*idle*math.clamp(1-moved/(dt*1.5),0,1))
  self.flinch=(self.flinch or 0)*math.exp(-dt*7)
  self.rot+=math.atan2(math.sin(self.yaw-self.rot),math.cos(self.yaw-self.rot))*(1-math.exp(-dt*14))
  self.timer=(self.timer or 0)+dt
  local tm=time or self.timer
  local range=(self.pos-here).Magnitude
  local target=self.stage or 0
  local stage=self.blend or target
  if (stage>=101 and target>=101) or (stage>0 and stage<=target and target<=100) then
   stage+=(target-stage)*(1-math.exp(-dt*21))
  else stage=target end
  self.blend=stage
  local lunge=if stage>0 then 0 else math.clamp((6.3-range)/2.3,0,1)*math.max(0,math.sin(tm*5.7+id))^2
  local torso,head,body,t,swing,vault,slam,u=I.pose(id,kind,self.pos,self.rot,tm,stage,lunge,self.gait)
  local f=self.flinch
  if f>.01 then
   -- Trefferreaktion: Rumpf kippt weg, Kopf schnappt nach hinten
   local side=self.flinchSide or 1
   local hit=torso*A(.38*f,.22*f*side,.16*f*side)
   head=hit*(torso:Inverse()*head)*A(.34*f,0,-.2*f*side)
   torso=hit
  end
  self.phase=t
  local pose={Becken=body*A(0,-.12*swing,.04*swing),Rumpf=torso,Kopf=head}
  local gape=.05*math.sin(t*.82)+lunge*.2+slam*.12
  pose.Kiefer=head*C(0,-.2*k,-.04*k)*A(-.08-gape*1.5,0,.04)
  local gait=if fast then .62 elseif boss then .398 elseif crawl then .1 else .442
  local contact=if stage>0 and stage<=100 then 1 else 0
  for _,s in {-1,1} do
   local r=swing*s
   local limp=if v==1 and s==1 then .58 else 1
   local flail=math.sin(t*.65+s)
   local reach=if fast then 1.03-.6*r elseif s==1 and v%2==0 then .53-.23*r else 1.18-.27*r
   reach=reach+.097*flail+lunge*.8
   if contact==1 then
    reach=if s==1 then 1.14+slam*1.1 else 1.46-.18*flail
   else
    reach+=(1.63-.48*math.sin(u*math.pi)+.22*s-reach)*vault
   end
   local arm=torso*C(J.shoulderX*thin*s*k,(J.shoulderY+.04*flail)*k,0)*A(reach,.096*flail,.1*s+.17*s*vault)
   if crawl and stage==0 then
    -- Arme ziehen den Körper abwechselnd nach vorne
    arm=torso*C(J.shoulderX*thin*s*k,J.shoulderY*k,0)*A(2.4+.45*r,.1*s,.22*s+.15*math.max(0,r))
   end
   pose["Arm"..s]=arm
   pose["Hand"..s]=arm*C(0,-J.upper*k,0)*A(.3+.18*math.cos(t+s)+lunge*.24+slam*.49+.22*vault,0,s*(.08+.06*flail))
   local raise=math.max(0,math.sin(math.pi*u+(s*.4)))*vault
   local thigh=body*C(J.hipX*thin*s*k,J.hipY*k,0)*A(gait*r*limp+.12+raise*1.64,.15*s*vault,.04*s+.29*s*vault)
   if crawl then thigh=body*C(J.hipX*thin*s*k,J.hipY*k,0)*A(-1.2+.08*r,.12*s,.1*s+.05*r) end
   pose["Bein"..s]=thigh
   pose["Fuss"..s]=thigh*C(0,-J.thigh*k,0)*A(if crawl then -.1-.06*r else -.12-math.max(0,math.cos(t)*s)*(fast and .83 or .5)*(1-vault)-raise*1.16,0,.017*s)
  end
  self.bones=pose
  bar.Size=UDim2.fromScale(self.health or 1,1)
  plate.Enabled=boss or (self.health or 1)<1
  self:move(pose)
  if self.huelle then self.huelle:update(pose) end
 end
 return a
end

-- Was beim Abtrennen mitfällt und wo das Gelenk sitzt
local CHAIN={Kopf={"Kopf"},["Arm-1"]={"Arm-1","Hand-1"},Arm1={"Arm1","Hand1"},["Hand-1"]={"Hand-1"},Hand1={"Hand1"},
 ["Bein-1"]={"Bein-1","Fuss-1"},Bein1={"Bein1","Fuss1"},["Fuss-1"]={"Fuss-1"},Fuss1={"Fuss1"}}
local PARENT={Kopf="Rumpf",Rumpf="Becken",["Arm-1"]="Rumpf",Arm1="Rumpf",["Hand-1"]="Arm-1",Hand1="Arm1",["Bein-1"]="Becken",Bein1="Becken",["Fuss-1"]="Bein-1",Fuss1="Bein1"}
-- Kleiner eigener Zufallsgenerator: gleiche Folge auf Server, Clients und in Tests
local function rng(seed)
 local x=(seed*2654435761)%4294967296
 local r={}
 function r:NextNumber(a,b)
  x=(x*1103515245+12345)%2147483648
  local f=x/2147483648
  if a then return a+(b-a)*f end
  return f
 end
 function r:NextInteger(a,b) return math.min(b,a+math.floor(self:NextNumber()*(b-a+1))) end
 return r
end
-- Entscheidet, welche Teile abreißen. Gleicher Zufall auf allen Clients über die Kennung.
function I.cuts(id,opts)
 opts=opts or {}
 local r=rng(id*7919+13)
 local list={}
 local power=opts.power or 1
 if opts.blast then
  for _,n in {"Arm-1","Arm1","Bein-1","Bein1"} do if r:NextNumber()<.42 then table.insert(list,n) end end
  for _,n in {"Hand-1","Hand1","Fuss-1","Fuss1"} do
   local up=n:gsub("Hand","Arm"):gsub("Fuss","Bein")
   if r:NextNumber()<.25 and not table.find(list,up) then table.insert(list,n) end
  end
  if r:NextNumber()<.22 then table.insert(list,"Kopf") end
  if #list==0 then table.insert(list,({"Arm-1","Arm1","Bein-1","Bein1"})[r:NextInteger(1,4)]) end
 elseif opts.head and (power>=1.8 or r:NextNumber()<.4) then
  table.insert(list,"Kopf")
 elseif power>=2 and r:NextNumber()<.35 then
  table.insert(list,if r:NextNumber()<.5 then "Arm-1" else "Arm1")
 end
 local burst=opts.head and table.find(list,"Kopf")~=nil and (power>=1.8 or r:NextNumber()<.5)
 return list,burst
end
-- Der letzte interpolierte Schritt ist die Ausgangspose der Physik.
-- opts: head (Kopftreffer), blast (Granate), power (Wucht). Rückgabe: Modell und Wunden für die Effekte.
function I.collapse(a,velocity,opts)
 opts=opts or {}
 if not a.bones then a:animate(.016,a.pos) end
 local k=a.k
 local roots,rootOff={},{}
 local plate=a.parts[1]:FindFirstChildOfClass("BillboardGui")
 if plate then plate:Destroy() end
 local cuts,burst=I.cuts(a.id or 0,opts)
 local cut={} for _,n in cuts do cut[n]=true end
 for i,p in a.parts do
  local bone=a.offsets[i][1]
  if bone=="Kiefer" then bone="Kopf" end
  if p.Material==Enum.Material.Neon then p.Material=Enum.Material.SmoothPlastic p.Color=col("201D1C") end
  if burst and bone=="Kopf" then p:Destroy() continue end
  if not roots[bone] then
   roots[bone]=p rootOff[bone]=a.offsets[i][2]
   p.CollisionGroup="Sturz"
   p.CanCollide=true
   p.CustomPhysicalProperties=PhysicalProperties.new(.75,.77,.03)
  else
   local weld=Instance.new("WeldConstraint")
   weld.Part0=roots[bone] weld.Part1=p weld.Parent=p
   p.Massless=true
  end
 end
 local function pivotOf(two)
  if two=="Kopf" then return a.bones.Rumpf*C(0,J.neck*k+.12*k,0) end
  return a.bones[two]
 end
 local function socket(part,pivot)
  local att=Instance.new("Attachment")
  att.CFrame=part.CFrame:ToObjectSpace(pivot)
  att.Parent=part
  return att
 end
 local wounds={}
 -- Stumpf: rohes Fleisch und Knochen am Elternteil
 local function stump(parentBone,pivot,size)
  local root=roots[parentBone]
  if not root then return end
  for i,spec in {{"3A0404",1.05,.55},{"8A1A14",.9,.4},{"A99A80",.28,.7}} do
   local p=make(a.rig,"Wunde",V(size*spec[2],size*spec[3],size*spec[2]),spec[1],false)
   p.Material=if i==3 then Enum.Material.SmoothPlastic else Enum.Material.Glass
   p.Transparency=0
   ellipsoid(p)
   p.CFrame=pivot*C(0,-(i-1)*.05*size,0)
   local weld=Instance.new("WeldConstraint") weld.Part0=root weld.Part1=p weld.Parent=p
   p.Massless=true
  end
 end
 local function join(one,two,arc,twist)
  if not roots[one] then return end
  local pivot=pivotOf(two)
  if cut[two] then
   local size=if two=="Kopf" then .3*k elseif two:find("Arm") then .34*k elseif two:find("Hand") then .24*k elseif two:find("Bein") then .42*k else .29*k
   stump(one,pivot,size)
   table.insert(wounds,{part=roots[one],offset=roots[one].CFrame:ToObjectSpace(pivot),limb=roots[two],name=two})
   return
  end
  if not roots[two] then return end
  local joint=Instance.new("BallSocketConstraint")
  joint.Attachment0=socket(roots[one],pivot)
  joint.Attachment1=socket(roots[two],pivot)
  joint.LimitsEnabled=true joint.UpperAngle=arc
  joint.TwistLimitsEnabled=true joint.TwistLowerAngle=-twist joint.TwistUpperAngle=twist
  joint.MaxFrictionTorque=2.7
  joint.Parent=roots[one]
 end
 join("Becken","Rumpf",28,25)
 join("Rumpf","Kopf",34,30)
 for _,s in {-1,1} do
  join("Rumpf","Arm"..s,95,70)
  join("Arm"..s,"Hand"..s,23,76)
  join("Becken","Bein"..s,54,53)
  join("Bein"..s,"Fuss"..s,19,59)
 end
 for _,p in a.parts do if p.Parent then p.Anchored=false end end
 for _,p in a.rig:GetChildren() do if p:IsA("BasePart") then p.Anchored=false end end
 local power=opts.power or 1
 for name,root in roots do
  local v=velocity
  if opts.head and (name=="Kopf" or name=="Rumpf") then v=v*1.4 end
  if cut[name] then
   local r=rng((a.id or 0)*31+#name)
   v=velocity*(1+power*.4)+V(r:NextNumber(-8,8),6+r:NextNumber()*(if opts.blast then 14 else 5),r:NextNumber(-8,8))
   root.AssemblyAngularVelocity=V(r:NextNumber(-12,12),r:NextNumber(-8,8),r:NextNumber(-12,12))
  end
  root.AssemblyLinearVelocity=v
 end
 if roots.Rumpf then roots.Rumpf.AssemblyAngularVelocity=V(2.6,.6,math.sin(a.phase)*4.1) end
 local head=if burst then a.bones.Kopf.Position else nil
 if a.huelle then
  -- Abgetrennte Glieder kann die Hülle nicht zeigen: dann übernimmt die Teile-Figur mit Gore
  if burst or #cuts>0 then a.huelle:off() a.huelle=nil else a.huelle:ragdoll(roots,rootOff) end
 end
 return a.rig,wounds,head
end

-- Eigenständige, fiktive Ausrüstung für die Ego-Perspektive und die Auslage.
-- Koordinaten: u nach vorn, v nach oben, x seitlich (wie Lauf, Visier, Schaft).
local function smith(name,sc,shift,skin)
 local a=actor(name)
 local mats={
  steel={"2C2E30",Enum.Material.Metal},bare={"6D6C68",Enum.Material.Metal},alu={"232527",Enum.Material.Metal},
  poly={"17181A",Enum.Material.SmoothPlastic},wood={"7A4E2E",Enum.Material.Wood},rubber={"0C0C0D",Enum.Material.Rubber},
  dark={"040405",Enum.Material.SmoothPlastic},brass={"A07A3A",Enum.Material.Metal},glass={"0A1418",Enum.Material.Glass},
  glove={"1C1D1E",Enum.Material.Fabric},leather={"2A2420",Enum.Material.Leather},sleeve={"272A26",Enum.Material.Fabric},
  paint={"6A1A14",Enum.Material.SmoothPlastic},
 }
 if skin and skin.metal then
  local m=Enum.Material[skin.mat or "Metal"]
  mats.alu={skin.metal,m} mats.poly={skin.poly,m} mats.steel={skin.steel,m}
 end
 local B={a=a,mats=mats}
 local function P3(u,v,x) return V((x or 0)*sc,v*sc,-u*sc-shift) end
 B.P3=P3
 local function part(mat,cf,size,shape,glowColor)
  local m=mats[mat] or mats.steel
  local p=a:add("Basis",cf,size*sc,glowColor or m[1],mat=="glow",shape)
  if mat~="glow" then p.Material=m[2] end
  if mat=="glass" then p.Transparency=.55 p.Reflectance=.25 end
  return p
 end
 B.glowColor="FFFFFF"
 function B.box(mat,u0,u1,v0,v1,w,x,rot)
  return part(mat,C(P3((u0+u1)/2,(v0+v1)/2,x))*A(rot or 0,0,0),V(w,v1-v0,u1-u0),nil,if mat=="glow" then B.glowColor else nil)
 end
 -- Abgeschrägte Kante: Keil vorn
 function B.wedge(mat,u0,u1,v0,v1,w,x,flip)
  local p=part(mat,C(P3((u0+u1)/2,(v0+v1)/2,x))*A(0,if flip then 0 else math.pi,0),V(w,v1-v0,u1-u0))
  p.Shape=Enum.PartType.Wedge
  return p
 end
 function B.tube(mat,r,u0,u1,v,x,sx,sy)
  return part(mat,C(P3((u0+u1)/2,v,x))*A(0,math.pi/2,0),V(u1-u0,r*2*(sy or 1),r*2*(sx or 1)),Enum.PartType.Cylinder,if mat=="glow" then B.glowColor else nil)
 end
 function B.ball(mat,c,sx,sy,sz,rot)
  local p=part(mat,C(c)*(rot or CFrame.identity),V(sx,sy,sz)*2/sc,nil,if mat=="glow" then B.glowColor else nil)
  p.Size=V(sx,sy,sz)*2
  ellipsoid(p)
  return p
 end
 -- Zylinder zwischen zwei Punkten (Finger, Unterarm)
 function B.limb(mat,p0,p1,r0,r1)
  local d=p1-p0
  local len=d.Magnitude
  if len<.001 then return end
  local cf=CFrame.lookAt((p0+p1)/2,p1)*A(0,math.pi/2,0)
  local r=(r0+r1)/2
  local p=part(mat,cf,V(len,r*2,r*2)/sc,Enum.PartType.Cylinder)
  p.Size=V(len,r*2,r*2)
  B.ball(mat,p0,r0,r0,r0) B.ball(mat,p1,r1,r1,r1)
 end
 return B
end
-- Finger um eine Achse krümmen
local function curl(B,center,axisA,axisB,R,from,to,r)
 local last=nil
 for i=0,3 do
  local ang=from+(to-from)*i/3
  local p=center+axisA*math.cos(ang)*R+axisB*math.sin(ang)*R
  if last then B.limb("glove",last,p,r*(1-(i-1)*.06),r*(1-i*.06)) end
  last=p
 end
end
-- Rechte Hand am Griff (Griffachse von oben nach unten im u/v-System)
local function gripHand(B,top,bottom,gw)
 local P3=B.P3
 local t,b=P3(top[1],top[2]),P3(bottom[1],bottom[2])
 local down=(b-t).Unit
 local fwd=(V(0,0,-1)+down*down.Z).Unit
 local right=V(1,0,0)
 local sc=(P3(1,0)-P3(0,0)).Magnitude
 local R=(gw+.045)*sc
 for i=0,2 do curl(B,t+down*(.2+i*.095)*sc,right,fwd,R*(1-i*.04),-.25,2.6,(.043-i*.004)*sc) end
 local k0=t+down*.06*sc+right*R*.9
 local k1,k2=P3(top[1]+.24,-.17,.085),P3(top[1]+.33,-.24,.035)
 B.limb("glove",k0,k1,.044*sc,.04*sc) B.limb("glove",k1,k2,.04*sc,.035*sc)
 local palm=t+down*.27*sc+right*R*.75-fwd*.06*sc
 local rot=CFrame.lookAt(V(),fwd,-down).Rotation
 B.ball("glove",palm,.075*sc,.2*sc,.16*sc,CFrame.fromMatrix(V(),right,-down))
 B.ball("leather",palm+right*.05*sc+fwd*.04*sc,.04*sc,.15*sc,.1*sc,CFrame.fromMatrix(V(),right,-down))
 local web=t-fwd*R*.8+down*.02*sc
 B.ball("glove",web,.09*sc,.08*sc,.1*sc)
 local th1=t-right*R+down*.04*sc+fwd*.04*sc
 B.limb("glove",web,th1,.05*sc,.045*sc)
 B.limb("glove",th1,th1+fwd*.16*sc+down*.05*sc,.045*sc,.038*sc)
 local wrist=palm+down*.2*sc+V(.05,-.05,.18)*sc
 B.limb("glove",palm,wrist,.11*sc,.1*sc)
 local elbow=wrist+V(.35,-.55,1.5)*sc
 B.limb("glove",wrist,wrist:Lerp(elbow,.12),.115*sc,.13*sc)
 B.limb("sleeve",wrist:Lerp(elbow,.1),elbow,.15*sc,.22*sc)
 local _=rot
end
local function supportHand(B,u,v,R0)
 local P3=B.P3
 local sc=(P3(1,0)-P3(0,0)).Magnitude
 local c=P3(u,v)
 local down,right=V(0,-1,0),V(1,0,0)
 local R=R0*sc
 for i=0,3 do curl(B,c+V(0,0,(.12-i*.085)*sc),down,right,R+.045*sc,-.35,1.9-i*.12,(.042-i*.003)*sc) end
 local palm=c+down*R*.75-right*R*.75
 B.ball("glove",palm,.15*sc,.08*sc,.22*sc,A(0,0,-.75))
 local th0=palm+V(-.02,.06,.06)*sc
 local th1=c+V(-R*.85,R*.55,-.12*sc)
 B.limb("glove",th0,th1,.05*sc,.04*sc)
 B.limb("glove",th1,th1+V(.02,.03,-.12)*sc,.04*sc,.034*sc)
 local wrist=palm+V(-.1,-.12,.22)*sc
 B.limb("glove",palm,wrist,.11*sc,.1*sc)
 local elbow=wrist+V(-1.25,-.95,1.1)*sc
 B.limb("sleeve",wrist:Lerp(elbow,.08),elbow,.15*sc,.22*sc)
end
-- Pistolengriff, Abzugsbügel und Abzug
local function lower(B,mat)
 B.box(mat,-.36,-.1,-.75,-.1,.2,0,-.32)
 B.ball(mat,B.P3(-.27,-.45),.1*1,.36,.13,A(-.32,0,0))
 B.box(mat,-.42,-.18,-.84,-.76,.21,0,-.32)
 B.box(mat,.02,.42,-.36,-.32,.08)
 B.box(mat,.38,.44,-.34,-.12,.08,0,-.25)
 B.box("steel",.14,.19,-.27,-.12,.045,0,.35)
end
local KINDS={
 [2]={barrel=2.45,hg=1.7,mag="curve",stock="tube",sight="dot",muzzle="hider",energy=true},
 [4]={barrel=1.5,hg=1.12,mag="straight",stock="wire",sight="dot",muzzle="can",fore=true},
 [5]={barrel=2.75,hg=1.85,mag="curve",stock="fixed",sight="scope",muzzle="brake",wood=true},
 [6]={barrel=2.5,hg=1.9,mag="box",stock="tube",sight="holo",muzzle="brake",tan=true},
 [7]={barrel=2.9,hg=1.95,mag="box",stock="precision",sight="scope",muzzle="can",energy=true},
}
local function rifle(B,K,h)
 local r0,r1=-.5,.72
 B.box("alu",r0,r1,-.04,.15,.23)
 B.wedge("alu",r1-.08,r1,.1,.15,.23)
 B.box("alu",r0+.04,.72,-.15,-.04,.235)
 B.box("alu",.24,.68,-.32,-.12,.24)
 B.box("dark",.06,.4,0,.1,.012,.118)
 B.box("brass",.1,.3,.02,.08,.01,.112)
 B.tube("alu",.035,r0+.12,r0+.2,.07,.13)
 B.box("alu",r0-.08,r0+.1,.12,.17,.08)
 B.box("alu",r0-.08,r0-.02,.12,.17,.3)
 lower(B,if K.tan then "poly" else "poly")
 B.box("alu",r0+.05,K.hg,.15,.19,.16)
 local u=r0+.08
 while u<K.hg-.04 do B.box("alu",u,u+.038,.19,.22,.17) u+=.075 end
 if K.wood then
  B.box("wood",r1,K.hg,-.12,.12,.27)
  B.wedge("wood",K.hg-.06,K.hg+.02,-.12,.12,.27)
 else
  B.tube("alu",.135,r1,K.hg,.02,0,1,1)
  local s=r1+.15
  while s<K.hg-.15 do for _,x in {-1,1} do B.box("dark",s,s+.12,-.04,.0,.012,x*.134) end s+=.2 end
 end
 if K.energy then for _,x in {-1,1} do B.box("glow",r1+.12,K.hg-.12,.07,.09,.008,x*.136) end end
 if K.fore then B.box("poly",.95,1.05,-.62,-.1,.13) B.ball("poly",B.P3(1,-.62),.07,.04,.07) end
 B.tube("steel",.044,K.hg-.05,K.barrel-.22,.02)
 B.box("steel",K.hg+.02,K.hg+.14,-.03,.08,.1)
 local m0=K.barrel-.22
 if K.muzzle=="hider" then
  B.tube("steel",.06,m0,K.barrel,.02)
  for i=0,3 do local ang=i*math.pi/2+.4 B.box("dark",m0+.08,K.barrel+.002,.02+math.sin(ang)*.058-.008,.02+math.sin(ang)*.058+.008,.018,math.cos(ang)*.058) end
 elseif K.muzzle=="brake" then
  B.box("steel",m0,K.barrel,-.05,.09,.15)
  for i=0,2 do for _,x in {-1,1} do B.box("dark",m0+.05+i*.055,m0+.085+i*.055,-.02,.06,.01,x*.075) end end
 else
  B.tube("steel",.085,m0-.45,K.barrel+.05,.02)
  B.tube("dark",.07,K.barrel+.05,K.barrel+.06,.02)
  for i=0,2 do B.tube("bare",.087,m0-.35+i*.25,m0-.34+i*.25,.02) end
 end
 if K.mag=="curve" then
  B.box("alu",.31,.62,-.68,-.3,.17,0,-.08)
  B.box("alu",.42,.74,-1.02,-.62,.17,0,-.35)
 elseif K.mag=="straight" then B.box("steel",.33,.5,-1.02,-.3,.12)
 else B.box("poly",.3,.67,-.74,-.3,.21) end
 if K.stock=="tube" then
  B.tube("alu",.065,-1.35,r0,.03)
  B.box("poly",-1.5,-.98,-.06,.14,.2)
  B.box("poly",-1.56,-1.3,-.4,.1,.2)
  B.wedge("poly",-1.3,-1,-.4,-.06,.2,0,true)
  B.box("rubber",-1.62,-1.56,-.38,.12,.21)
 elseif K.stock=="wire" then
  for _,x in {-1,1} do B.tube("steel",.02,-1.15,r0,.08,x*.07) B.tube("steel",.02,-1.15,r0+.1,-.12,x*.07) end
  B.box("rubber",-1.22,-1.15,-.2,.12,.18)
 else
  local mat=if K.wood then "wood" else "poly"
  B.box(mat,-1.6,r0,-.15,.12,.22)
  B.box(mat,-1.6,-1.0,-.48,-.15,.22)
  B.wedge(mat,-1.0,-.5,-.48,-.15,.22,0,true)
  if K.stock=="precision" then B.box(mat,-1.4,-.8,.12,.2,.16) end
  B.box("rubber",-1.66,-1.6,-.48,.1,.22)
 end
 if K.sight=="dot" then
  B.box("alu",-.05,.25,.21,.27,.14)
  B.tube("alu",.1,-.08,.26,.37)
  B.tube("glass",.094,.255,.265,.37)
  B.tube("dark",.09,-.075,-.07,.37)
  B.ball("glow",B.P3(.25,.37),.01,.01,.005)
  B.tube("alu",.03,.04,.12,.37,.11)
 elseif K.sight=="holo" then
  B.box("alu",-.1,.35,.2,.29,.22)
  for _,x in {-1,1} do B.box("alu",.14,.34,.28,.5,.025,x*.1) end
  B.box("alu",.12,.34,.5,.53,.23)
  B.box("glass",.24,.245,.29,.5,.18)
  B.ball("glow",B.P3(.243,.39),.008,.008,.004)
 else
  for _,u0 in {-.15,.42} do B.box("alu",u0,u0+.1,.2,.38,.12) end
  B.tube("alu",.06,-.38,.68,.38)
  B.tube("alu",.08,.68,.86,.38)
  B.tube("alu",.1,.86,1.02,.38)
  B.tube("alu",.072,-.58,-.38,.38)
  B.tube("rubber",.082,-.64,-.56,.38)
  B.tube("glass",.094,1.015,1.025,.38)
  B.tube("glass",.07,-.645,-.64,.38)
  B.tube("alu",.045,.13,.21,.38,.0,1,1)
  B.box("alu",.12,.22,.42,.52,.09)
 end
 B.box("alu",K.hg-.12,K.hg-.02,.19,.26,.06)
 return {muzzle=K.barrel+.1,hg=(r1+K.hg)/2+.05,grip={{-.12,-.12},{-.31,-.8}}}
end
local function shotgun(B)
 B.box("steel",-.5,.78,-.14,.17,.24)
 B.wedge("steel",-.5,-.32,.11,.17,.24,0,true)
 B.box("dark",.05,.42,.02,.12,.01,.122)
 B.box("brass",.12,.32,.04,.1,.01,.116)
 B.box("steel",-.05,.4,-.37,-.33,.08)
 B.box("steel",.36,.42,-.35,-.14,.08,0,-.25)
 B.box("steel",.13,.18,-.28,-.14,.045,0,.35)
 B.tube("steel",.063,.7,3,.05)
 B.tube("dark",.045,3,3.005,.05)
 B.box("steel",.8,2.95,.105,.13,.05)
 B.ball("brass",B.P3(2.93,.15),.018,.018,.018)
 B.tube("steel",.052,.7,2.62,-.1)
 B.tube("steel",.056,2.62,2.7,-.1)
 B.box("steel",2.52,2.62,-.1,.05,.06)
 B.tube("wood",.095,1,1.8,-.06)
 local u=1.06
 while u<1.76 do B.tube("dark",.097,u,u+.018,-.06) u+=.07 end
 B.box("wood",-1.0,-.48,-.14,.12,.22)
 B.box("wood",-1.72,-1.0,-.5,.12,.22)
 B.wedge("wood",-1.0,-.62,-.5,-.14,.22,0,true)
 B.box("wood",-.6,-.32,-.62,-.14,.2,0,-.35)
 B.box("rubber",-1.8,-1.72,-.5,.1,.23)
 for i=0,3 do B.tube("paint",.035,-1.32+i*.09,-1.08+i*.09,-.17+(i%2)*.075,.13) end
 return {muzzle=3.1,hg=1.4,grip={{-.22,-.18},{-.42,-.6}},pump=true}
end
local function pistol(B)
 B.box("steel",-.32,.89,.02,.255,.19)
 B.box("steel",.89,.95,.02,.19,.19)
 B.wedge("steel",.89,.95,.19,.255,.19)
 for i=0,6 do for _,x in {-1,1} do B.box("dark",-.27+i*.03,-.258+i*.03,.06,.23,.006,x*.097) end end
 B.box("dark",.05,.33,.21,.262,.1,.02)
 B.box("bare",.08,.3,.215,.26,.085,.02)
 B.tube("dark",.04,.95,.956,.12)
 for _,x in {-1,1} do B.box("steel",-.26,-.18,.25,.31,.05,x*.045) end
 B.box("steel",.8,.87,.25,.3,.035)
 B.ball("glow",B.P3(.835,.29),.01,.01,.006)
 for _,x in {-1,1} do B.ball("glow",B.P3(-.18,.29,x*.045),.009,.009,.005) end
 B.box("poly",-.3,.93,-.1,.02,.18)
 B.box("poly",.55,.93,-.16,-.1,.17)
 B.box("poly",.02,.42,-.34,-.3,.075)
 B.box("poly",.38,.44,-.32,-.12,.075,0,-.3)
 B.box("poly",-.38,-.08,-.74,-.08,.19,0,-.3)
 B.ball("poly",B.P3(-.31,-.42),.095,.34,.12,A(-.3,0,0))
 B.box("poly",-.47,-.2,-.82,-.76,.17,0,-.3)
 B.box("steel",.14,.19,-.27,-.1,.045,0,.35)
 B.box("poly",-.34,-.26,-.08,.0,.19)
 return {muzzle=1.05,grip={{-.13,-.08},{-.33,-.72}}}
end
function I.device(gun,h,level,trim,rank,display,skin)
 local sc=if gun==1 then .96 else .88
 local shift=if gun==1 then .3 else .95
 local B=smith("Ausrüstung",sc,shift,skin)
 B.glowColor=h
 local info
 if gun==1 then info=pistol(B)
 elseif gun==3 then info=shotgun(B)
 else info=rifle(B,KINDS[gun],h) end
 for i=1,math.min(5,level) do B.ball("glow",B.P3(-.05-i*.06,if gun==1 then .06 else .04,-(if gun==1 then .095 else .125)),.012,.012,.006) end
 if rank and rank>0 and trim then
  B.glowColor=trim
  for i=1,rank do B.box("glow",-.15-i*.07,-.12-i*.07,.21,.215,.12) end
  B.glowColor=h
 end
 if not display then
  gripHand(B,info.grip[1],info.grip[2],.1)
  if gun~=1 then supportHand(B,info.hg,if info.pump then -.06 else .02,if info.pump then .1 else .135) end
 end
 local a=B.a
 local pistolGun=gun==1
 a.muzzle=V(0,.05*sc,-info.muzzle*sc-shift)
 function a:animate(cam,t,kick,sprint,dive,reload,stab)
  local pace=sprint or 0
  local low=dive or 0
  local rl=reload or 0
  local ks=stab or 0
  local bob=math.sin(t*12)*.043*pace
  local x=if pistolGun then .535 else .72
  local y=if pistolGun then -.445 else -.644
  local z=if pistolGun then -1.27 else -1.82
  local base=cam*C(x+bob+.15*ks,y+.012*math.sin(3*t)-pace*.18-low*.84-rl*.32-ks*.55,z+kick*.145)*A(kick*.118-.21*pace+rl*.55,.12+.38*pace,-.16*pace+.01*math.sin(t*2)+rl*.75)
  self:move({Basis=base})
 end
 return a
end
-- Kampfmesser mit Handschuh
function I.knife()
 local B=smith("Messer",1,0)
 B.box("bare",0,.62,-.035,.045,.022)
 B.wedge("bare",.62,.82,-.035,.045,.022)
 B.box("steel",.05,.55,.02,.045,.026)
 B.box("steel",-.04,.02,-.09,.1,.07)
 B.box("rubber",-.46,-.04,-.06,.06,.08)
 for i=0,3 do B.tube("glove",.075,-.16-i*.085,-.09-i*.085,0) end
 B.ball("glove",B.P3(-.25,-.02,-.07),.12,.1,.24)
 B.limb("sleeve",B.P3(-.3,-.05),B.P3(-1.6,-.35,.2),.13,.2)
 local a=B.a
 a.rig:SetAttribute("Messer",true)
 function a:animate(cam,alpha)
  local e=if alpha<.3 then alpha/.3 else 1-(alpha-.3)/.7*.3
  local f=cam*C(.9-1.4*e,-.55+.2*math.sin(math.pi*e),-1.5+.2*e)*A(0,.9-1.3*e,0)*A(-.1,0,.6-.9*e)
  self:move({Basis=f})
 end
 return a
end
function I.bear()
 local a=actor("Flick")
 local function plush(x,y,z,w,h,d,c,roll,cube)
  local p=a:add("Basis",C(x,y,z)*A(0,0,roll or 0),V(w,h,d),c,false,if cube then Enum.PartType.Block else Enum.PartType.Ball)
  p.Material=Enum.Material.Fabric
 end
 local brown="7F5130"
 plush(0,0,0,1.57,1.66,1.12,brown)
 plush(0,-.08,.385,1.04,1.12,.46,"BD9767")
 plush(0,1.12,0,1.97,1.54,1.42,"9B6238")
 for _,s in {-1,1} do
  plush(s*.77,1.68,0,.68,.69,.45,brown)
  plush(s*.77,1.69,.176,.4,.4,.19,"BC926E")
  plush(s*.89,.024,.016,.67,1.26,.55,brown,s*.45)
  plush(s*.492,-.67,.346,.78,.85,1.12,brown)
  plush(s*.492,-.68,.846,.49,.51,.148,"AB885E")
  plush(s*.37,1.208,.615,.31,.31,.142,"141417")
  plush(-.37,1.208,.704,.28,.044,.052,"E3BA79",s*.76,true)
 end
 plush(.4,1.239,.698,.086,.083,.061,"FFF3D2")
 plush(0,.9,.637,.738,.47,.388,"D0A16A")
 plush(0,.989,.825,.28,.156,.148,"211519")
 plush(0,.5,.208,1.36,.25,1.056,"7E2527")
 plush(.61,.182,.45,.251,.79,.146,"81191F",.27,true)
 return a
end
return I
