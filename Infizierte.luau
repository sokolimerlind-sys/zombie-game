-- Eigene Figuren aus Roblox-Bauteilen. Die Gelenke werden lokal interpoliert.
local V,C,col=Vector3.new,CFrame.new,Color3.fromHex
local A=CFrame.Angles
local I={}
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
  for i,t in self.offsets do self.poses[i]=pose[t[1]]*t[2] end
  workspace:BulkMoveTo(self.parts,self.poses,Enum.BulkMoveMode.FireCFrameChanged)
 end
 return a
end
function I.new(id,kind,pos)
 local a=actor(if kind==3 then "Der Pförtner" elseif kind==2 then "Hetzer" else "Verlorener")
 local boss=kind==3
 local fast=kind==2
 local k=if boss then 1.32 else 1
 local v=id%4
 local skin=if boss then "68605B" elseif fast then "98806E" else ({"858C76","788780","959482","8A8677"})[v+1]
 local cloth=if boss then "352F32" elseif fast then "613731" else ({"515B56","3E5456","676660","405862"})[v+1]
 local eyes=if boss then "FF3C18" elseif fast then "FF963B" else "FFE5AC"
 local black="120F13"
 local rust="4B2925"
 local bone="B7A58A"
 a.pos=pos a.goal=pos a.kind=kind a.rot=0 a.yaw=0 a.phase=id*.768
 local function bit(b,x,y,z,w,h,d,c,lit,angle,angleX,mat)
  local p=a:add(b,C(x*k,y*k,z*k)*A(angleX or 0,0,angle or 0),V(w,h,d)*k,c,lit)
  if not lit then p.Material=mat or Enum.Material.Slate end
  if mat~=Enum.Material.Metal and mat~=Enum.Material.CorrodedMetal and not (b=="Rumpf" and d<.1) then
   local mesh=Instance.new("SpecialMesh")
   mesh.MeshType=Enum.MeshType.Sphere
   mesh.Parent=p
  end
  return p
 end
 local function rag(b,x,y,z,w,h,d,c,ang)
  return bit(b,x,y,z,w,h,d,c,false,ang,0,Enum.Material.Fabric)
 end
 local width=boss and 2.26 or (fast and 1.31 or 1.53)
 rag("Rumpf",0,.25,0,width,1.78,1.07,cloth)
 rag("Rumpf",0,-.61,.045,width*.83,1.08,.94,"292F30")
 bit("Rumpf",0,1.01,0,.57,1.03,.58,skin)
 for _,s in {-1,1} do
  rag("Rumpf",s*.484,.631,.014,.99,.67,.91,cloth,-s*.251)
  rag("Rumpf",s*.317,.327,.282,.674,1.52,.694,cloth,-s*.18)
  rag("Rumpf",s*.26,.59,-.429,.19,.82,.16,"A4A193",s*-.53)
  rag("Rumpf",s*width*.275,-.52,0,.56,1.28+v*.061,.89,cloth,s*.09)
  rag("Rumpf",s*.21,-.51,-.381,.52,.83+v*.095,.17,cloth,s*-.07)
 end
 bit("Rumpf",-.37,.4,-.494,.42,.3,.06,bone,false,-.17)
 bit("Rumpf",-.37,.41,-.54,.31,.05,.045,rust,false,-.17)
 for j=0,3 do
  rag("Rumpf",.1+.081*j,.43-j*.145,-.515+j*.023,.165,.42,.058,if j%2==0 then rust else "251E20",.31)
 end
 -- Tiefe, asymmetrische Augenhöhlen und separater Kiefer
 bit("Kopf",0,.18,0,1.14,1.28,1.16,skin)
 bit("Kopf",0,.38,.06,1.13,.97,1.16,skin)
 bit("Kopf",0,-.28,.13,.91,.74,.87,"4F5346")
 bit("Kopf",0,-.301,-.47,.72,.68,.31,black,false,-.08)
 bit("Kiefer",0,-.125,-.09,.77,.32,.82,"625F50",false,-.086)
 for j=1,5 do
  if (id+j)%4~=1 then bit("Kopf",j*.14-.42,-.128,-.616,.109,.13+(j%3)*.039,.08,bone,false,.07*j-.21) end
  if (id+j)%3~=0 then bit("Kiefer",j*.14-.42,-.012,-.453,.098,.126,.089,bone,false,-.045*j) end
 end
 for _,s in {-1,1} do
  bit("Kopf",s*.311,-.214,-.256,.247,.628,.491,"656557",false,-s*.38)
  bit("Kopf",s*.261,.148,-.48,.56,.446,.223,"302B29",false,s*.2)
  bit("Kopf",s*.263,.135,-.539,.452,.287,.17,black,false,s*.19)
  bit("Kopf",s*.256,.13,-.625,if s==1 and v==1 then .044 else .097,if s==1 and v==1 then .05 else .098,.055,eyes,true,s*.16)
  bit("Kopf",s*.284,.316,-.493,.535,.146,.245,"555746",false,s*.245)
  bit("Kopf",s*.401,-.122,-.391,.26,.4,.32,skin,false,-s*.33)
  bit("Kopf",s*.416,-.146,-.526,.054,.23,.041,rust,false,-s*.17)
  bit("Kopf",s*.563,.013,-.009,.136,.3,.21,"605844")
 end
 bit("Kopf",0,.015,-.575,.163,.244,.152,"35372F",false,.12)
 bit("Kopf",-.23,.48,-.508,.066,.36,.055,rust,false,.51)
 if boss then
  bit("Kopf",0,.643,.04,1.56,.35,1.36,"242729",false,-.04,0,Enum.Material.CorrodedMetal)
  bit("Kopf",0,.463,-.68,1.61,.14,.35,"383F41",false,-.04)
  for j=-2,2 do bit("Kopf",j*.206,-.29,-.74,.083,.69,.083,"373B39",false,-.07,0,Enum.Material.Metal) end
 elseif v==0 or fast then
  rag("Kopf",0,.506,.031,1.15,.42,1.21,"9A937A",-.098)
  rag("Kopf",.29,.529,-.458,.29,.19,.121,rust,-.091)
 elseif v==2 then
  rag("Kopf",0,.666,.06,1.16,.54,1.23,"354847",-.103)
  rag("Kopf",-.496,.368,.06,.2,.77,.84,"364848",-.192)
 else
  bit("Kopf",0,.618,.13,1.16,.614,1.139,"292623",false,-.099)
  bit("Kopf",-.415,.451,-.262,.232,.493,.33,"2D2A27",false,.18)
  bit("Kopf",.483,.29,.219,.2,.84,.64,"292623",false,-.1)
 end
 for _,s in {-1,1} do
  local arm="Arm"..s
  local fore="Hand"..s
  rag(arm,0,-.45,0,.512,1.52,.62,cloth)
  rag(arm,0,-.938,0,.448,.345,.479,"373933",s*.071)
  bit(fore,0,-.5,0,.398,1.39,.462,skin)
  bit(fore,0,-1.06,-.068,.423,.594,.412,skin)
  bit(fore,-s*.208,-1.178,-.214,.123,.36,.158,skin,false,-s*.59,.37)
  for j=-1,1 do bit(fore,j*.135,-1.392,-.139,.101,.55,.147,"686558",false,.093*j,.23) end
  rag(fore,0,-.31,0,.422,.208,.469,if s==1 then bone else rust,.125*s)
  local leg,foot="Bein"..s,"Fuss"..s
  rag(leg,0,-.48,0,.692,1.467,.773,"26353C")
  rag(foot,0,-.385,0,.54,1.294,.631,"29363C")
  bit(foot,0,-.878,-.14,.63,.469,1.149,"171C21",false,0,0,Enum.Material.Rubber)
  if boss then
   bit("Rumpf",s*1.14,.91,0,.96,.8,1.4,"53453B",false,-s*.27,.1,Enum.Material.CorrodedMetal)
   bit("Rumpf",s*.46,.05,-.578,.92,.17,.154,"252B2A",false,s*.4)
   bit("Rumpf",s*1.17,1.29,0,.57,.122,1.1,"894D24",false,-s*.23)
  end
 end
 local plate=Instance.new("BillboardGui")
 plate.Name="Vitalwerte" plate.Size=UDim2.fromOffset(if boss then 105 else 50,if boss then 8 else 4)
 plate.AlwaysOnTop=false plate.MaxDistance=46 plate.StudsOffsetWorldSpace=V(0,k*3.48,0) plate.Parent=a.parts[1]
 local bg=Instance.new("Frame") bg.Size=UDim2.fromScale(1,1) bg.BackgroundColor3=col("14202D") bg.BorderSizePixel=0 bg.Parent=plate
 local bar=bg:Clone() bar.BackgroundColor3=col(eyes) bar.Parent=bg
 function a:animate(dt,here,time)
  self.pos=self.pos:Lerp(self.goal,1-math.exp(-dt*21))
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
  local torso,head,body,t,swing,vault,slam,u=I.pose(id,kind,self.pos,self.rot,tm,stage,lunge)
  self.phase=t
  local pose={Rumpf=torso,Kopf=head}
  local gape=.057*math.sin(t*.82)+lunge*.13+slam*.104
  pose.Kiefer=head*C(0,-k*(.398+gape),-.19*k)*A(-.134-gape*1.14,0,.041)
  local gait=if fast then .62 elseif boss then .398 else .442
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
   local arm=torso*C((width*.5+.116)*s*k,(.615+.086*flail)*k,0)*A(reach,.096*flail,.126*s+.17*s*vault)
   pose["Arm"..s]=arm
   pose["Hand"..s]=arm*C(0,-1.04*k,0)*A(.224+.18*math.cos(t+s)+lunge*.24+slam*.49+.22*vault,0,s*(.16+.1*flail))
   local raise=math.max(0,math.sin(math.pi*u+(s*.4)))*vault
   local thigh=body*C(.356*s*k,-.814*k,0)*A(gait*r*limp+.103+raise*1.64,.15*s*vault,.057*s+.29*s*vault)
   pose["Bein"..s]=thigh
   pose["Fuss"..s]=thigh*C(0,-.99*k,0)*A(-.087-math.max(0,math.cos(t)*s)*(fast and .83 or .42)*(1-vault)-raise*1.16,0,.017*s)
  end
  self.bones=pose
  bar.Size=UDim2.fromScale(self.health or 1,1)
  plate.Enabled=boss or (self.health or 1)<1
  self:move(pose)
 end
 a.k=k
 return a
end
-- Der letzte interpolierte Schritt ist die Ausgangspose der Physik.
function I.collapse(a,velocity)
 if not a.bones then a:animate(.016,a.pos) end
 local roots={}
 local plate=a.parts[1]:FindFirstChildOfClass("BillboardGui")
 if plate then plate:Destroy() end
 for i,p in a.parts do
  local bone=a.offsets[i][1]
  if bone=="Kiefer" then bone="Kopf" end
  if p.Material==Enum.Material.Neon then p.Material=Enum.Material.SmoothPlastic p.Color=col("201D1C") end
  if not roots[bone] then
   roots[bone]=p
   p.CollisionGroup="Sturz"
   p.CanCollide=true
   p.CustomPhysicalProperties=PhysicalProperties.new(.75,.77,.03)
  else
   local weld=Instance.new("WeldConstraint")
   weld.Part0=roots[bone] weld.Part1=p weld.Parent=p
   p.Massless=true
  end
 end
 local function join(one,two,arc,twist)
  local pivot=a.bones[two]
  if two=="Kopf" then pivot=pivot*C(0,-.52*a.k,0) end
  local function socket(part)
   local att=Instance.new("Attachment")
   att.CFrame=part.CFrame:ToObjectSpace(pivot)
   att.Parent=part
   return att
  end
  local joint=Instance.new("BallSocketConstraint")
  joint.Attachment0=socket(roots[one])
  joint.Attachment1=socket(roots[two])
  joint.LimitsEnabled=true joint.UpperAngle=arc
  joint.TwistLimitsEnabled=true joint.TwistLowerAngle=-twist joint.TwistUpperAngle=twist
  joint.MaxFrictionTorque=2.7
  joint.Parent=roots[one]
 end
 join("Rumpf","Kopf",34,30)
 for _,s in {-1,1} do
  join("Rumpf","Arm"..s,95,70)
  join("Arm"..s,"Hand"..s,23,76)
  join("Rumpf","Bein"..s,54,53)
  join("Bein"..s,"Fuss"..s,19,59)
 end
 for _,p in a.parts do p.Anchored=false end
 for _,root in roots do
  root.AssemblyLinearVelocity=velocity
 end
 roots.Rumpf.AssemblyAngularVelocity=V(2.6,.6,math.sin(a.phase)*4.1)
 return a.rig
end

-- Eigenständige, fiktive Ausrüstung für die Ego-Perspektive und die Auslage.
function I.device(gun,h,level,trim,rank,display)
 local a=actor("Ausrüstung")
 local pistol=gun==1
 local short=gun==4
 local long=gun==3 or gun==6
 local ink,graphite,light="11151A","343B42","687178"
 local shade=({"40464D","596967","684133","3D4D57","645745","4E5147","46262B"})[gun]
 local length=if pistol then 1.27 elseif short then 1.87 elseif long then 3.04 else 2.56
 local w=if pistol then .31 elseif short then .44 else .52
 local function part(x,y,z,dx,dy,dz,c,glow,pitch,roll,material)
  local o=a:add("Basis",C(x,y,z)*A(pitch or 0,0,roll or 0),V(dx,dy,dz),c,glow)
  if not glow then o.Material=material or Enum.Material.Metal end
  return o
 end
 part(0,0,-length*.45,w,.32,length,shade)
 part(0,.176,-length*.46,w*.88,.06,length*.96,graphite)
 part(0,-.181,-length*.37,w*.91,.165,length*.77,ink)
 part(0,-.446,-.14,w*.87,.77,.43,"202328",false,-.17)
 part(0,-.86,-.076,w,.062,.41,graphite)
 part(0,.015,.066,w*.86,.235,.034,ink)
 for _,s in {-1,1} do
  for i=1,5 do part(s*w*.504,.024,-.045*i,.02,.22,.022,ink,false,.21) end
  part(s*w*.35,.239,-.03,.062,.081,.11,ink)
  part(s*w*.35,.245,.031,.034,.027,.014,h,true)
  part(s*w*.51,-.034,-length*.435,.018,.036,.16,h,true)
 end
 if not pistol then
  part(0,-.032,-length+.012,w*.83,.445,.34,ink)
  part(0,-.03,-length-.25,w*.43,.21,.39,graphite)
  part(0,-.12,.41,w*.87,.307,.69,ink)
  part(0,-.195,.73,w,.58,.164,shade)
  part(0,-.496,-.755,w*.68,if short then .54 else .84,.428,graphite,false,.13)
  for j=1,6 do part(0,.202,-.545-j*.115,w*.9,.078,.078,ink) end
  for j=1,6 do
   part(0,-.123,-length+.22+.102*j,w*1.1,.327,.072,if gun==3 then "352520" else ink)
  end
  if gun==6 or gun==5 or gun==2 then
   part(0,.261,-.34,.354,.17,.55,graphite)
   for _,s in {-1,1} do part(s*.204,.482,-.36,.063,.428,.24,ink) end
   part(0,.692,-.36,.47,.063,.24,graphite)
   part(0,.495,-.35,.032,.032,.026,h,true)
  elseif gun==7 then
   for _,s in {-1,1} do part(s*.269,.063,-1.34,.03,.107,1.3,h,true) end
  end
 end
 for i=1,math.min(5,level) do part(-w*.505,.05,-.35-i*.045,.026,.097,.022,h,true) end
 if rank and rank>0 then
  for i=1,rank do part(0,.213,-.19-.069*i,w*.72,.025,.033,trim,true) end
 end
 if not display then
  local function glove(x,y,z,s)
   part(x,y,z,.475,.443,.49,"171B1F",false,.13,s*.08,Enum.Material.Fabric)
   for i=0,2 do part(x-.205*s,y+.11-i*.102,z-.183,.19,.085,.29,"313336",false,.1) end
   part(x+s*.11,y-.164,z+.52,.51,.49,.79,"2D3937",false,.26,s*.2,Enum.Material.Fabric)
   part(x+s*.12,y-.117,z+.382,.529,.495,.118,trim or "15191C",false,.26)
  end
  glove(.03,-.437,-.067,1)
  if not pistol then glove(-.093,-.375,-length*.67,-1) end
 end
 function a:animate(cam,t,kick,sprint,dive)
  local pace=sprint or 0
  local low=dive or 0
  local bob=math.sin(t*12)*.043*pace
  local x=if pistol then .535 else .72
  local y=if pistol then -.445 else -.644
  local z=if pistol then -1.27 else -1.82
  local base=cam*C(x+bob,y+.012*math.sin(3*t)-pace*.18-low*.84,z+kick*.145)*A(kick*.118-.21*pace,.12+.38*pace,-.16*pace+.01*math.sin(t*2))
  self:move({Basis=base})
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
