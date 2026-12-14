local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local P=require("./Plan")
local V,C,E,col=rb.Vector3.new,rb.CFrame,rb.Enum,rb.Color3.fromHex
local V2=rb.Vector2.new
local function new(kind,p,name,props)
 local o=rb.Instance.new(kind)
 o.Name=name
 for k,v in props or {} do o[k]=v end
 o.Parent=p
 return o
end
local function group(p,name) return new("Model",p,name) end
math.randomseed(1303)
local rng=math.random
local d=rb.Instance.new("DataModel")
local w=d:GetService("Workspace")
w.StreamingEnabled=false
local l=d:GetService("Lighting")
l.GlobalShadows=true
l.Brightness=.92
l.ExposureCompensation=-.12
l.Ambient=col("191E29")
l.OutdoorAmbient=col("2B3545")
l.FogColor=col("13202B")
l.FogStart=14
l.FogEnd=106
l.ClockTime=1.3
l.EnvironmentDiffuseScale=.23
l.EnvironmentSpecularScale=.35
-- Future: echtzeitige Schatten aller Lampen, Taschenlampe inklusive
pcall(function() l.Technology=E.Technology.Future end)
-- THE BLACKOUT: realistischer Beleuchtungsstil, Lichtqualität vor Tempo
pcall(function() l.LightingStyle=E.LightingStyle.Realistic end)
pcall(function() l.PrioritizeLightingQuality=true end)
-- Dezentes Bloom: Neon glimmt, statt zu blenden
new("BloomEffect",l,"Nachglühen",{Intensity=.22,Size=26,Threshold=1.35})
new("DepthOfFieldEffect",l,"Tiefe",{FarIntensity=.16,NearIntensity=0,FocusDistance=26,InFocusRadius=34})
-- Kalte, entsättigte Grundstimmung; warme Akzente kommen nur von Lampen und Notstrom
new("ColorCorrectionEffect",l,"Film",{Contrast=.2,Saturation=-.38,Brightness=-.03,TintColor=col("D6E6EE")})
-- Hall im ganzen Gebäude: lange gekachelte Flure
pcall(function() d:GetService("SoundService").AmbientReverb=E.ReverbType.Hallway end)
-- Dunst in der Luft: die Ferne versinkt im Dunkeln
new("Atmosphere",l,"Dunst",{Density=.42,Offset=.18,Color=col("1A252D"),Decay=col("090D12"),Glare=0,Haze=1.8})
local map=group(w,"Klinik13")
local rooms=group(map,"Stationen")
local gates=group(map,"Schleusen")
local machines=group(map,"Automaten")
local city=group(map,"Nacht")
local vents=group(map,"Zugaenge")
local function at(x,y,z,a) return C.new(x,y,z)*C.Angles(0,math.rad(a or 0),0) end
local function box(p,n,cf,x,y,z,h,m,solid,shape)
 local o=new("Part",p,n,{CFrame=cf,Size=V(x,y,z),Anchored=true,Color=col(h),Material=E.Material[m or "SmoothPlastic"],Shape=E.PartType[shape or "Block"],CanTouch=false,CanCollide=solid==true,CanQuery=solid==true,TopSurface=E.SurfaceType.Smooth,BottomSurface=E.SurfaceType.Smooth,CastShadow=m~="Neon"})
 if solid and cf.Position.Y>0 and cf.Position.Y-y/2<5.7 then o:SetAttribute("Block",true) end
 return o
end
local function rod(p,n,cf,r,h,c,m)
 return box(p,n,cf*C.Angles(0,0,math.pi/2),h,r*2,r*2,c,m,false,"Cylinder")
end
-- Volumetrischer Lichtkegel: ein Beam zwischen Lampe und Boden, kaum sichtbar
local function cone(p,h,power,depth,w0,w1)
 local top=new("Attachment",p,"Kegeloben",{CFrame=C.new(0,-.1,0)})
 local bottom=new("Attachment",p,"Kegelunten",{CFrame=C.new(0,-(depth or 15.5),0)})
 return new("Beam",p,"Lichtkegel",{Attachment0=top,Attachment1=bottom,Width0=w0 or 3.2,Width1=w1 or 15,FaceCamera=true,Segments=1,
  Color=rb.ColorSequence.new(col(h)),LightEmission=.4,LightInfluence=0,
  Transparency=rb.NumberSequence.new({rb.NumberSequenceKeypoint.new(0,1-.07*math.min(power,1.2)),rb.NumberSequenceKeypoint.new(.6,.985),rb.NumberSequenceKeypoint.new(1,1)})})
end
local function lamp(p,h,b,r,spot)
 local o=new(spot and "SurfaceLight" or "PointLight",p,"Licht",{Range=r,Brightness=b,Color=col(h),Shadows=false})
 if spot then o.Face=E.NormalId.Bottom o.Angle=135 end
 return o
end
local white,ink,steel,teal,pale,red,yellow,black="D5E4E4","192330","667A87","6BB4A4","A5D1CF","FF331E","FFC161","0D131C"
local function sign(p,cf,width,height,str,c,bg)
 local b=box(p,"Schild",cf,width,height,.16,bg or ink,"Metal")
 local gui=new("SurfaceGui",b,"Schrift",{Face=E.NormalId.Back,CanvasSize=V2(width*65,height*65),LightInfluence=.07,AlwaysOnTop=false})
 local t=new("TextLabel",gui,"Text",{Text=str,FontFace=rb.Font.fromEnum(E.Font.GothamBold),TextColor3=col(c or white),TextScaled=true,BackgroundTransparency=1,Size=rb.UDim2.fromScale(.92,.8),Position=rb.UDim2.fromScale(.04,.1)})
 return b
end
local function cross(p,cf,s,c)
 box(p,"Plus",cf,s,s*.33,.09,c,"Neon")
 box(p,"Plus",cf,s*.33,s,.1,c,"Neon")
end
local function pulse(p,cf,h,k)
 local pts={{-2,0},{-1,0},{-.7,.35},{-.45,-.5},{0,1},{.36,-.76},{.68,0},{2,0}}
 for i=2,#pts do
  local a,b=pts[i-1],pts[i]
  local x,y=(b[1]-a[1])*k,(b[2]-a[2])*k
  box(p,"EKG",cf*C.new((a[1]+b[1])*k*.5,(a[2]+b[2])*k*.5,0)*C.Angles(0,0,math.atan2(y,x)),math.sqrt(x*x+y*y)+.03,.095*k,.06,h,"Neon")
 end
end
local function wall(p,cf,len,h)
 box(p,"Beton",cf*C.new(0,8.5,0),len,17,1,"6B7776","Concrete",true)
 for _,s in {-1,1} do
  box(p,"Sockel",cf*C.new(0,2.4,.51*s),len,4.8,.08,"23363A","Metal")
  box(p,"Fussleiste",cf*C.new(0,.35,.58*s),len,.7,.14,ink,"Metal")
  box(p,"Handlauf",cf*C.new(0,3.2,.69*s),len,.35,.32,steel,"Metal")
  box(p,"Leitband",cf*C.new(0,4.8,.57*s),len,.24,.14,h)
  box(p,"Kabelkanal",cf*C.new(0,14.4,.84*s),len,.65,.6,ink,"Metal")
  for i=-math.floor(len/10),math.floor(len/10) do
   box(p,"Fuge",cf*C.new(i*4.8,9.6,.51*s),.055,9.3,.04,"657278","Metal")
  end
 end
end
local function window(p,cf)
 for _,s in {-1,1} do wall(p,cf*C.new(s*21,0,0),18,"639598") end
 box(p,"Brüstung",cf*C.new(0,1.9,0),24,3.8,1,ink,"Metal",true)
 box(p,"Sturz",cf*C.new(0,15,0),24,4,1,"61717D","Concrete",true)
 local glass=box(p,"Nachtglas",cf*C.new(0,8.4,0),24,9.2,.35,"39618A","Glass",true)
 glass.Transparency=.65
 for i=-3,3 do box(p,"Rahmen",cf*C.new(i*4,8.4,.28),.25,9.2,.62,ink,"Metal") end
 for _,j in {3.8,10.8,13} do box(p,"Rahmen",cf*C.new(0,j,.33),24,.27,.68,ink,"Metal") end
 for i=1,40 do
  local drop=box(p,"Regen",cf*C.new(rng(-117,117)*.1,rng(43,125)*.1,-.38)*C.Angles(0,0,-.1),.027,rng(3,14)/10,.04,"8BD1FA","Neon")
  drop.Transparency=.7
 end
 local glow=box(p,"Fensterlicht",cf*C.new(0,12.7,.58),23,.08,.08,"66BAFF","Neon")
 lamp(glow,"5CA8FF",.76,17)
 -- Mondlicht fällt schräg durch die Scheibe
 for i=-1,1 do
  local shaft=box(p,"Lichtschacht",cf*C.new(i*7,10.5,.4)*C.Angles(-.75,0,0),.1,.1,.1,"66BAFF","SmoothPlastic")
  shaft.Transparency=1 shaft.CastShadow=false
  cone(shaft,"8FB8E0",.8,15,5,11)
 end
 -- Blitzquelle draußen, von der Regie gesteuert
 local sky=box(p,"Blitzquelle",cf*C.new(0,13,-10),1,1,1,"B8CCFF","SmoothPlastic")
 sky.Transparency=1 sky.CastShadow=false
 new("PointLight",sky,"Blitz",{Range=60,Brightness=0,Color=col("B8CCFF"),Shadows=true})
end
local function outside(p,cf,id)
 -- Two recessed isolation bays. The sill and jambs remain solid after a breach.
 wall(p,cf,26,"779BA4")
 for _,s in {-1,1} do
  wall(p,cf*C.new(s*25.5,0,0),9,"779BA4")
  local f=cf*C.new(s*17,0,0)
  local tag=tostring(id)..(s<0 and "A" or "B")
  local frame=group(p,"Isolation "..tag)
  box(frame,"Sturz",f*C.new(0,13,0),8,8,1,"657574","Concrete",true)
  box(frame,"Brüstung",f*C.new(0,1.05,0),8,2.1,1.22,"263238","Concrete",true)
  box(frame,"Sims",f*C.new(0,2.14,0),8.65,.18,1.85,"9BA19A","Metal",true)
  box(frame,"Schacht",f*C.new(0,4.7,-8),9,10,.5,"111A21","Metal",true)
  box(frame,"Boden",f*C.new(0,-.2,-4),8,.4,8,ink,"DiamondPlate",true)
  box(frame,"Decke",f*C.new(0,9.3,-4),8,.6,8,ink,"Metal")
  for _,j in {-1,1} do
   box(frame,"Schachtwand",f*C.new(4.21*j,4.5,-4),.45,9,8,"293339","Concrete",true)
   box(frame,"Zarge",f*C.new(3.82*j,5.55,.18),.41,7.05,1.4,ink,"DiamondPlate",true)
   box(frame,"Sperrlicht",f*C.new(3.8*j,5.7,.91),.082,6.1,.07,red,"Neon")
   for k=1,3 do
    box(frame,"Rohr",f*C.new(j*(1.9+k*.41),4.4,-7.2),.34,9,.34,steel,"Metal")
   end
  end
  local back=box(frame,"Nachtlicht",f*C.new(0,7.8,-6.9),4,.12,.19,"86D6FB","Neon")
  lamp(back,"66C3FF",2.4,10)
  local glow=box(frame,"Alarm",f*C.new(0,9.15,.62),8,.15,.23,red,"Neon")
  lamp(glow,red,1.35,12)
  sign(frame,f*C.new(0,10.45,.68),8,1.6,"ISOLATION   /   "..tag,"FFD4BC")
  for n=-5,5 do box(frame,"Warnband",f*C.new(n*.65,1.67,.66)*C.Angles(0,0,.54),.31,.59,.056,"DE8B35","Metal") end
  local v=box(vents,tag,f*C.new(0,1,.95),1,.25,.25,red)
  v.Transparency=1 v:SetAttribute("Room",id)
  for n=1,4 do
   local r=f*C.new(0,2.55+n*1.05,1.03+n*.045)*C.Angles(0,0,({.074,-.134,.05,-.083})[n]*s)
   local plank=box(v,"Brett"..n,r,8.48,.77,.24,({"825436","B18256","694933","A97448"})[n],"Wood")
   for _,j in {-1,1} do
    for _,h in {-.19,.19} do box(plank,"Nagel",r*C.new(3.79*j,h,.138),.085,.085,.043,steel,"Metal") end
    box(plank,"Kerbe",r*C.new(2.72*j,.19*j,.126)*C.Angles(0,0,.04*j),2.52,.04,.027,"44291B","Wood")
   end
   if n>2 then plank.Transparency=1 for _,o in plank:GetChildren() do o.Transparency=1 end end
  end
 end
end
local function screen(p,cf)
 box(p,"Monitor",cf,3.2,2,.34,black,"Metal")
 box(p,"Display",cf*C.new(0,0,.18),2.96,1.74,.06,"0B2731")
 pulse(p,cf*C.new(0,.12,.23),teal,.6)
 for i=0,3 do box(p,"Status",cf*C.new(i*.54-.85,-.63,.24),.4,.08,.03,if i==3 then yellow else teal,"Neon") end
end
local function bed(p,f)
 box(p,"Gestell",f*C.new(0,1.22,0),4.6,2.44,8.2,steel,"Metal",true)
 box(p,"Matratze",f*C.new(0,2.7,0),4.55,.65,8.2,white,"Fabric")
 box(p,"Kissen",f*C.new(0,3.23,-2.84)*C.Angles(.1,0,0),3.7,.5,1.7,"B7CED2","Fabric")
 box(p,"Decke",f*C.new(0,3.13,1.5),4.61,.3,5.1,"357685","Fabric")
 for _,s in {-1,1} do
  for _,j in {-1,1} do
   box(p,"Rolle",f*C.new(s*2.35,.49,j*3),.45,1,1,ink,"Rubber",false,"Cylinder")
   box(p,"Stange",f*C.new(s*2.37,2.5,j*2.1),.12,2.3,.14,white,"Metal")
  end
  box(p,"Reling",f*C.new(s*2.36,3.6,0),.15,.18,4.4,steel,"Metal")
 end
 rod(p,"Infusion",f*C.new(-2.66,3.75,-3),.08,7.5,steel,"Metal")
 box(p,"Haken",f*C.new(-2.66,7.45,-3),1.6,.1,.13,steel,"Metal")
 box(p,"Beutel",f*C.new(-2.1,6.6,-3),.68,1.3,.33,"8CEEDB","Glass").Transparency=.35
 screen(p,f*C.new(0,5.9,-4.2))
end
local function seats(p,f)
 box(p,"Bank",f*C.new(0,1,0),12,2,3.6,ink,"Metal",true)
 for i=-1,1 do
  box(p,"Sitz",f*C.new(3.96*i,2,0),3.7,.56,3.7,"406C85","Fabric")
  box(p,"Lehne",f*C.new(3.96*i,3.42,-1.7)*C.Angles(-.12,0,0),3.7,3.6,.55,"3A6678","Fabric")
 end
 for _,s in {-1,1} do box(p,"Armlehne",f*C.new(5.83*s,2.75,0),.24,.23,3.7,steel,"Metal") end
end
local function desk(p,f)
 box(p,"Empfang",f*C.new(0,1.85,0),18,3.7,6,ink,"Metal",true)
 box(p,"Tresen",f*C.new(0,3.82,0),18.6,.35,6.55,white,"Marble")
 for i=-8,8 do box(p,"Lamelle",f*C.new(i,.0+1.85,3.05),.75,3.22,.13,"415362","Wood") end
 box(p,"Leiste",f*C.new(0,3.54,3.14),18,.14,.12,teal,"Neon")
 cross(p,f*C.new(-6.6,1.95,3.25),2.2,teal)
 sign(p,f*C.new(1.38,1.88,3.29),11.5,2,"ANMELDUNG",white)
 for _,s in {-1,1} do
  box(p,"Fuss",f*C.new(5*s,4.7,0),.4,1.5,.4,ink,"Metal")
  screen(p,f*C.new(5*s,5.8,0))
 end
end
local function cabinet(p,f)
 box(p,"Schrank",f*C.new(0,4,0),7,8,2.6,"526876","Metal",true)
 for _,s in {-1,1} do
  box(p,"Tür",f*C.new(1.68*s,4,1.32),3.2,7.6,.13,"88999E","Metal")
  box(p,"Griff",f*C.new(.48*s,4,1.54),.18,1.36,.3,ink,"Metal")
  for i=1,4 do box(p,"Lüftung",f*C.new(1.7*s,6+i*.28,1.45),2,.09,.08,ink,"Metal") end
 end
end
local function circ(p,f,r,t,c,m,n)
 for i=0,n-1 do
  box(p,"Ring",f*C.Angles(0,0,i*2*math.pi/n)*C.new(0,r,0),2*(r+t*.28)*math.tan(math.pi/n),t,t,c,m)
 end
end
-- ===== Erweiterung: sechs weitere Bereiche der Klinik =====
-- Seiten eines Raums im lokalen Rahmen: Position der Wandmitte und Drehung (Innenseite zeigt zur Raummitte)
local SIDES={"x-","x+","z-","z+"}
local SIDE={["x-"]={-30,0,90},["x+"]={30,0,-90},["z-"]={0,-30,0},["z+"]={0,30,180}}
local function doorSide(room,name)
 for _,d in P.doors do
  local dx,dz=d.x-room.x,d.z-room.z
  if math.abs(dx)<31 and math.abs(dz)<31 then
   local side=if math.abs(dx)>math.abs(dz) then (if dx>0 then "x+" else "x-") else (if dz>0 then "z+" else "z-")
   if side==name and math.max(math.abs(dx),math.abs(dz))>29 then return true end
  end
 end
 return false
end
-- Lichtstimmung je Raum: Mittellicht, Nebenlicht, Helligkeit, Bodenfarben
local LOOK={
 PATIENTENZIMMER={light="FFD3A0",tint="9C8A70",dim=.75},
 PAUSENRAUM={light="FFE2B8",tint="A39078",dim=.9},
 LEICHENHALLE={light="B4DCFF",tint="6F92B8",dim=.95,tiles={"55656B","5C6C72","51626A","58686E"}},
 KELLER={light="FF9A4A",tint="8A5A30",dim=.62,tiles={"35383A","3A3D3F","303335","383B3C"}},
 WARTUNGSGANG={light="FFE08A",tint="7C7650",dim=.7,tiles={"3A3F42","34393C","404548","383D40"}},
 TREPPENHAUS={light="C2FFDA",tint="6F9080",dim=.85,tiles={"4A4F4E","444948","4F5453","474C4B"}},
}
-- Kleine Leuchte mit Qualitätsrang 2 (auf LOW aus)
local function glow(p,cf,size,h,b,r)
 local o=box(p,"Leuchte",cf,size.X,size.Y,size.Z,h,"Neon")
 local l=lamp(o,h,b,r) l:SetAttribute("Rang",2)
 return o
end
local function chair(p,f,h)
 box(p,"Sitz",f*C.new(0,1.9,0),1.9,.25,1.9,h or "3F5560","Fabric")
 box(p,"Lehne",f*C.new(0,3.05,.85)*C.Angles(-.1,0,0),1.9,2.1,.2,h or "3F5560","Fabric")
 for _,s in {-1,1} do for _,j in {-1,1} do box(p,"Bein",f*C.new(.8*s,.9,.8*j),.12,1.8,.12,steel,"Metal") end end
end
local function curtain(p,q,n,h)
 box(p,"Schiene",q*C.new(0,14,0),n*.87+1,.18,.18,steel,"Metal")
 for j=-(n//2),n//2 do box(p,"Vorhang",q*C.new(j*.87,8,j%2*.23),.96,10,.21,h,"Fabric").Transparency=.19 end
end
local function crate(p,f,s)
 box(p,"Kiste",f*C.new(0,s/2,0),s,s,s,"6B5232","WoodPlanks",true)
 for _,j in {-1,1} do box(p,"Latte",f*C.new(0,s/2,j*(s/2+.03)),s,.35,.06,"4A3820","Wood") end
end
local function pipe(p,a,b,r,h,m)
 local len=(a-b).Magnitude
 if math.abs(a.Y-b.Y)>len*.97 then return rod(p,"Rohr",C.new((a+b)*.5),r,len,h,m or "Metal") end
 return box(p,"Rohr",C.lookAt((a+b)*.5,b)*C.Angles(0,math.pi/2,0),len,r*2,r*2,h,m or "Metal",false,"Cylinder")
end

-- Brandherd: Flammen, Rauch und flackerndes Feuerlicht (Regie steuert Flackern und Menge je Grafikstufe)
local BURN={NOTAUFNAHME=true,INTENSIV=true,DIAGNOSTIK=true,PATIENTENZIMMER=true,PAUSENRAUM=true,KELLER=true}
local function fire(p,cf,k)
 local o=box(p,"Brandherd",cf*C.new(0,.6*k,0),1.6*k,1.2*k,1.6*k,"FF8A2A","SmoothPlastic")
 o.Transparency=1 o.CastShadow=false
 local kp=rb.NumberSequenceKeypoint.new
 new("ParticleEmitter",o,"Flammen",{Texture="rbxasset://textures/particles/fire_main.dds",Rate=42*k,Lifetime=rb.NumberRange.new(.45,.9),
  Speed=rb.NumberRange.new(4*k,7.5*k),SpreadAngle=V2(16,16),Acceleration=V(0,4,0),LightEmission=1,LightInfluence=0,ZOffset=.5,
  Size=rb.NumberSequence.new({kp(0,2.2*k),kp(.45,3.4*k),kp(1,.6*k)}),
  Transparency=rb.NumberSequence.new({kp(0,.35),kp(.6,.45),kp(1,1)}),
  Color=rb.ColorSequence.new({rb.ColorSequenceKeypoint.new(0,col("FFE6A0")),rb.ColorSequenceKeypoint.new(.4,col("FF9A30")),rb.ColorSequenceKeypoint.new(1,col("C2381A"))}),
  RotSpeed=rb.NumberRange.new(-40,40),Rotation=rb.NumberRange.new(0,360)})
 new("ParticleEmitter",o,"Rauch",{Texture="rbxasset://textures/particles/smoke_main.dds",Rate=7*k,Lifetime=rb.NumberRange.new(4,7),
  Speed=rb.NumberRange.new(2,3.5),SpreadAngle=V2(18,18),Acceleration=V(.6,.8,0),LightInfluence=.8,
  Size=rb.NumberSequence.new({kp(0,2*k),kp(1,9*k)}),Transparency=rb.NumberSequence.new({kp(0,.55),kp(1,1)}),
  Color=rb.ColorSequence.new(col("1E1C1A")),RotSpeed=rb.NumberRange.new(-15,15),Rotation=rb.NumberRange.new(0,360)})
 local l=new("PointLight",o,"Feuerlicht",{Color=col("FF8A3A"),Brightness=2.6*k,Range=20+10*k,Shadows=true})
 l:SetAttribute("Feuer",true) l:SetAttribute("Rang",2)
 local scorch=rod(p,"Brandfleck",cf*C.new(0,.012,0),2.6*k,.02,"0B0807","Slate")
 scorch.Transparency=.1
 -- Löschwasser: spiegelnde Lachen rund um den Brand
 for n=1,3 do
  local w=rod(p,"Pfütze",cf*at(rng(-40,40)*.1*k,.009,rng(-40,40)*.1*k),rng(14,30)/10,.02,"0D1A22","Glass")
  w.Transparency=.3 w.Reflectance=.42
 end
 return o
end

-- 05 PATIENTENZIMMER: zwei Reihen mit je drei Betten, Vorhänge, Nachttische, Fernseher, warmes Licht
local function patientRoom(p,f,c)
 for _,row in {22,-2} do
  for k,z in {-13,0,13} do
   bed(p,f*at(row,0,z,-90))
   local n=f*at(row+2.4,0,z+3.9)
   box(p,"Nachttisch",n*C.new(0,1.35,0),2.1,2.7,2.1,"B9AE98","Wood",true)
   box(p,"Schublade",n*C.new(0,1.9,1.06),1.7,.6,.06,"8E846F","Wood")
   if k~=2 then
    rod(p,"Vase",n*C.new(-.4,3.05,0),.22,.7,"6A8A9A","Glass")
    for v=1,3 do box(p,"Blume",n*C.new(-.4+v*.12-.24,3.6,0)*C.Angles(0,0,(v-2)*.3),.08,.8,.08,"3E6B35","Grass") end
   end
   if (k+row)%2==0 then
    glow(p,n*C.new(.5,3.2,0),V(.5,.5,.5),"FFC98A",.7,11)
   end
   -- Fernseher am Deckenarm, Blick vom Kopfende
   local tv=f*at(row-9.5,0,z,90)
   rod(p,"Arm",tv*C.new(0,13,0),.09,8,steel,"Metal")
   box(p,"Fernseher",tv*C.new(0,9,0),3.6,2.2,.3,black,"Metal")
   local d=box(p,"Display",tv*C.new(0,9,.16),3.3,1.9,.04,if k==2 and row==22 then "8FA8B8" else "0A1418",if k==2 and row==22 then "Neon" else "Glass")
   d.Transparency=0
   chair(p,f*at(row-6,0,z+4.5,180),"6C7A60")
  end
  for _,z in {-6.5,6.5} do curtain(p,f*at(row,0,z),9,"6E9A8A") end
 end
 rod(p,"Aufhängung",f*C.new(10,14.6,0),.05,4.8,steel,"Metal")
 sign(p,f*at(10,11.5,0,-90),14,2.4,"STATION 4B  /  ZIMMER 412–417",c)
 sign(p,f*at(10,11.5,0,90),14,2.4,"STATION 4B  /  ZIMMER 412–417",c)
 sign(p,f*at(-12,6,29.2,180),9,1.4,"BESUCHSZEIT  15–19 UHR",white)
end

-- 06 PAUSENRAUM: Tische, leuchtende Automaten, Küchenzeile, Sofa, Spinde, Pinnwand
local function breakRoom(p,f,c)
 for _,t in {{-8,-4},{8,4}} do
  local q=f*at(t[1],0,t[2])
  rod(p,"Tischplatte",q*C.new(0,3.1,0),3,.18,"D8D2C4","Wood")
  rod(p,"Tischfuss",q*C.new(0,1.5,0),.25,3,steel,"Metal")
  box(p,"Tischkern",q*C.new(0,1.5,0),2.6,3,2.6,steel,"Metal",true).Transparency=1
  for k=0,3 do
   local a=k*90+(if t[1]<0 then 20 else -10)
   chair(p,q*at(0,0,0,a)*C.new(0,0,4.2),"A8553A")
  end
  box(p,"Becher",q*C.new(.8,3.5,.4),.35,.5,.35,white,"SmoothPlastic")
 end
 -- Getränke- und Snackautomat
 for n,x in {-12,-6.5} do
  local q=f*at(x,0,27.8,180)
  box(p,"Automat",q*C.new(0,4,0),4.8,8,3,if n==1 then "8A1E22" else "1E3E6A","Metal",true)
  local front=box(p,"Front",q*C.new(-.6,4.6,1.52),3.2,5.6,.08,if n==1 then "FFB8A0" else "A8D8FF","Neon")
  front.Transparency=.15
  local l=lamp(front,if n==1 then "FF8A70" else "8AC8FF",.9,13) l:SetAttribute("Rang",2)
  for r=1,5 do box(p,"Fach",q*C.new(-.6,2.2+r*1.05,1.57),3.1,.06,.06,ink,"Metal") end
  box(p,"Tasten",q*C.new(1.75,5,1.55),.8,2.4,.06,ink,"Metal")
  box(p,"Ausgabe",q*C.new(-.6,1.1,1.55),3,.9,.06,black,"Metal")
 end
 -- Küchenzeile an der Rückwand
 local k=f*at(12,0,27.9,180)
 box(p,"Unterschrank",k*C.new(0,1.8,0),18,3.6,3,"C9C2B2","Wood",true)
 box(p,"Arbeitsplatte",k*C.new(0,3.7,-.1),18.4,.2,3.3,"5E5A55","Marble")
 box(p,"Oberschrank",k*C.new(0,10,.6),18,3.4,1.8,"C9C2B2","Wood")
 box(p,"Mikrowelle",k*C.new(5,4.6,0),2.8,1.6,1.9,"2A2E30","Metal")
 box(p,"Mikrofenster",k*C.new(4.7,4.6,-.97),1.7,1.1,.04,"30383A","Glass")
 box(p,"Kaffeemaschine",k*C.new(-1,4.9,.2),1.4,2.2,1.6,black,"Metal")
 glow(p,k*C.new(-1,5.3,-.62),V(.15,.15,.05),"FF3B2A",.4,5)
 box(p,"Spüle",k*C.new(-5,3.74,-.1),3.4,.1,2.2,"9BA5A8","Metal")
 rod(p,"Hahn",k*C.new(-5,4.4,.7),.08,1.2,steel,"Metal")
 box(p,"Kühlschrank",f*at(24.8,0,27.6,180)*C.new(0,4.3,0),3.6,8.6,3.4,"E3E3DC","Metal",true)
 -- Sofa unter dem Fenster und Couchtisch
 local s=f*at(25,0,0,90)
 box(p,"Sofa",s*C.new(0,1.1,0),11,2.2,3.6,"4E5F48","Fabric",true)
 box(p,"Rücken",s*C.new(0,2.9,1.4),11,2.6,.9,"4E5F48","Fabric")
 for _,j in {-1,1} do box(p,"Armlehne",s*C.new(5.2*j,2.4,0),.8,1.4,3.6,"46553F","Fabric") end
 box(p,"Couchtisch",f*at(19,1,0)*C.new(0,0,0),2.6,.25,6,"6A4A30","Wood")
 box(p,"Couchtischbein",f*at(19,.5,0),2,1,5.4,"3A2A1A","Wood",true)
 -- Spinde zwischen den Isolationsschächten
 for n=-2,2 do
  local q=f*at(-28.2,0,n*2.6,90)
  box(p,"Spind",q*C.new(0,4.2,0),2.5,8.4,2,"5D7180","Metal",true)
  box(p,"Spindtür",q*C.new(0,4.2,1.02),2.3,8.1,.05,"6F8494","Metal")
  for v=1,4 do box(p,"Schlitz",q*C.new(0,7+v*.22,1.06),1.4,.07,.03,ink,"Metal") end
  if n==1 then box(p,"Spindtür",q*C.new(1.3,4.2,2.1)*C.Angles(0,-1.1,0),2.3,8.1,.05,"6F8494","Metal") end
 end
 -- Pinnwand mit Zetteln
 local b=f*at(-20,7,29.3,180)
 box(p,"Pinnwand",b,7,4.4,.15,"9A7A50","Fabric")
 for n=1,9 do
  box(p,"Zettel",b*C.new(rng(-28,28)*.1,rng(-16,16)*.1,.09)*C.Angles(0,0,rng(-12,12)*.01),1,1.3,.02,({"F2EEDC","F6E27A","BFE0F0"})[rng(3)])
 end
 sign(p,b*C.new(0,2.75,.05),7,.9,"DIENSTPLAN  NACHTSCHICHT",white,"34404A")
 sign(p,f*at(4,11.5,29.2,180),12,2,"PAUSENRAUM  /  PERSONAL",c)
end

-- 07 LEICHENHALLE: Kühlfachwand, Sektionstische, abgedeckte Körper, Bodenablauf, kaltes Licht
local function morgue(p,f,c)
 local wallq=f*at(-27.8,0,0,90)
 box(p,"Kühlfachwand",wallq*C.new(0,7,0),34,14,3.4,"8C989C","Metal",true)
 for col=-3,3 do
  for row=0,2 do
   local q=wallq*C.new(col*4.75,2.6+row*4.3,1.72)
   box(p,"Kühlfach",q,4.4,3.9,.1,"B7C3C6","DiamondPlate")
   box(p,"Griff",q*C.new(0,.9,.12),1.8,.2,.18,"5C6669","Metal")
   sign(p,q*C.new(0,-1.1,.08),1.3,.6,string.format("%d%d",row+1,col+4),ink,white)
  end
 end
 -- ein herausgezogenes Fach mit abgedecktem Körper
 local tray=wallq*C.new(4.75,6.9,5.2)
 box(p,"Schublade",tray,4.2,.3,7,"A9B4B7","Metal")
 box(p,"Laken",tray*C.new(0,.55,.4),3.3,.7,6,"DDE3E0","Fabric")
 box(p,"Laken",tray*C.new(0,.75,-2.4),1.9,.9,1.5,"DDE3E0","Fabric")
 for _,t in {{-6,8,0},{8,-10,0}} do
  local q=f*at(t[1],0,t[2],t[3])
  rod(p,"Sockel",q*C.new(0,1.5,0),.9,3,"7E898C","Metal")
  box(p,"Sektionstisch",q*C.new(0,3.2,0),3,.35,8,"B9C4C7","Metal",true)
  box(p,"Rinne",q*C.new(0,3.4,0),2.6,.05,7.6,"6E797C","Metal")
  box(p,"Tischkern",q*C.new(0,1.6,0),2.6,3.2,7.4,steel,"Metal",true).Transparency=1
  -- abgedeckter Körper, nur als Form unter dem Laken
  box(p,"Laken",q*C.new(0,3.75,.6),2.2,.75,5.4,"E3E8E5","Fabric")
  box(p,"Laken",q*C.new(0,3.85,-2.75),1.3,.95,1.2,"E3E8E5","Fabric")
  box(p,"Zehenzettel",q*C.new(.4,3.7,3.6),.35,.05,.5,"E8D79A")
  local l=f*at(t[1],0,t[2])
  rod(p,"Leuchtenarm",l*C.new(0,14.5,0),.12,5,steel,"Metal")
  rod(p,"Untersuchungsleuchte",l*C.new(0,11.8,0),1.9,.5,white,"Metal")
  glow(p,l*C.new(0,11.5,0),V(2.8,.1,2.8),"D8ECFF",1.1,16)
  box(p,"Instrumentenwagen",l*C.new(3.4,2.4,-2),2,.15,3,steel,"Metal")
  for v=-1,1 do box(p,"Instrument",l*C.new(3.4+v*.5,2.52,-2),.12,.05,1.4,"C9D2D5","Metal") end
 end
 -- Rollbahren mit Leichensäcken
 for _,g in {{14,14,20},{-12,-14,-70}} do
  local q=f*at(g[1],0,g[2],g[3])
  box(p,"Rollbahre",q*C.new(0,2.3,0),2.6,.3,7.6,steel,"Metal",true)
  for _,s in {-1,1} do for _,j in {-1,1} do
   box(p,"Bein",q*C.new(1.1*s,1.15,3.4*j),.12,2.3,.12,steel,"Metal")
   box(p,"Rolle",q*C.new(1.1*s,.3,3.4*j),.3,.5,.5,ink,"Rubber",false,"Cylinder")
  end end
  box(p,"Leichensack",q*C.new(0,2.9,.2),2.1,.9,6.6,"1E2224","Rubber")
  box(p,"Reissverschluss",q*C.new(0,3.36,.2),.08,.04,6.4,"8A9295","Metal")
 end
 -- Bodenablauf und Schlauch
 rod(p,"Ablauf",f*at(0,.03,0)*C.Angles(0,0,0),1.2,.06,"1A1F22","Metal")
 for v=-2,2 do box(p,"Gitter",f*C.new(v*.4,.07,0),.08,.04,2,steel,"Metal") end
 rod(p,"Schlauchtrommel",f*at(27,6,-24,90)*C.Angles(math.pi/2,0,0),1.2,.8,"C23A2A","Metal")
 sign(p,f*at(-26,15.4,0,90),16,1.6,"PATHOLOGIE  /  KÜHLRAUM  4 °C",c)
 box(p,"Waage",f*at(20,7,-26)*C.new(0,0,0),2,.3,2,steel,"Metal")
 rod(p,"Waagenkette",f*at(20,11.5,-26),.05,9,steel,"Metal")
end

-- 08 KELLER: Heizkessel, Notstromaggregat, Rohre, Kisten, schwaches oranges Licht
local function basement(p,f,c)
 local kq=f*at(10,0,-14)
 rod(p,"Heizkessel",kq*C.new(0,6.5,0),4.5,13,"6A4A38","CorrodedMetal")
 box(p,"Kesselkern",kq*C.new(0,6.5,0),8,13,8,ink,"Metal",true).Transparency=1
 for _,y in {2,6.5,11} do rod(p,"Band",kq*C.new(0,y,0),4.6,.5,"3A2A20","Metal") end
 local fire=box(p,"Brennkammer",kq*C.new(0,2.2,4.42),2.2,1.4,.1,"FF7A2A","Neon")
 local l=lamp(fire,"FF7A30",1.4,14) l:SetAttribute("Rang",2)
 sign(p,kq*C.new(0,8.5,4.55),3.4,1,"DRUCK  6,2 BAR","FFB26A")
 pipe(p,(kq*C.new(0,13,0)).Position,(kq*C.new(0,16.5,0)).Position,.9,"5A4030","CorrodedMetal")
 pipe(p,(kq*C.new(0,15.5,0)).Position,(f*C.new(28.5,15.5,-14)).Position,.7,"5A4030","CorrodedMetal")
 -- Notstromaggregat mit Abgasrohr und Bedienfeld
 local g=f*at(16,0,10,0)
 box(p,"Aggregat",g*C.new(0,2.6,0),10,5.2,5,"4C5A3A","Metal",true)
 box(p,"Kühlergitter",g*C.new(-4.9,2.8,0),.2,3.6,4,ink,"DiamondPlate")
 box(p,"Bedienfeld",g*C.new(2.5,4,2.55),3,1.8,.1,black,"Metal")
 glow(p,g*C.new(2.5,4.3,2.62),V(1.6,.35,.05),"FFB040",.6,8)
 for v=-3,3 do box(p,"Warnmuster",g*C.new(v*1.4,.35,2.55)*C.Angles(0,0,.6),.5,.5,.05,yellow) end
 pipe(p,(g*C.new(3,5.2,-1)).Position,(g*C.new(3,16.6,-1)).Position,.55,"3E3E3E","CorrodedMetal")
 -- Rohrbündel an der Decke und an den Wänden
 for v=0,3 do
  pipe(p,(f*C.new(-29,12.5+v*.9,-27.5+v*.3)).Position,(f*C.new(29,12.5+v*.9,-27.5+v*.3)).Position,.35+v*.06,({"7A5A3A","5E6E72","8A3A2A","5E6E72"})[v+1],"CorrodedMetal")
  pipe(p,(f*C.new(28.4-v*.9,0,-29)).Position,(f*C.new(28.4-v*.9,17,-29)).Position,.25,"5E6E72","Metal")
 end
 -- Kistenstapel und Fässer
 for _,k in {{-12,-22,4},{-8.2,-22.3,3.4},{-11.6,-21.8,0},{-4,-24,3.6}} do
  if k[3]>0 then crate(p,f*at(k[1],0,k[2],rng(-12,12)),k[3]) end
 end
 crate(p,f*at(-12,4,-22,8),3)
 for _,b in {{-20,-8},{-18.6,-10.4},{-21.4,-10.6}} do
  rod(p,"Fass",f*at(b[1],2.1,b[2]),1.15,4.2,({"2E4A5A","7A3A22","2E4A5A"})[rng(3)],"Metal")
 end
 -- nackte Glühbirnen an Kabeln
 for _,q in {{-10,6},{8,-2},{-4,-14}} do
  rod(p,"Kabel",f*at(q[1],15.2,q[2]),.04,3.6,black,"Rubber")
  glow(p,f*at(q[1],13.2,q[2]),V(.45,.6,.45),"FFA050",.8,16)
 end
 sign(p,f*at(29.2,10,0,-90),14,2,"UG  /  TECHNIK  /  ZUTRITT VERBOTEN",c)
end

-- 09 WARTUNGSGANG: Rohrregale bilden Gassen, Schaltschränke mit Funken, Gitterrostboden
local function service(p,f,c)
 for _,r in {{-12,-18,14},{12,-18,8}} do
  local x,z0,z1=r[1],r[2],r[3]
  local mid,len=(z0+z1)/2,z1-z0
  local q=f*at(x,0,mid)
  box(p,"Regalwand",q*C.new(0,6,0),2.6,12,len,ink,"Metal",true).Transparency=1
  for z=z0,z1,4 do for _,s in {-1,1} do box(p,"Pfosten",f*C.new(x+s*1.2,6,z),.3,12,.3,"4A5258","Metal") end end
  for v,y in {1.2,4,7,10} do
   box(p,"Boden",q*C.new(0,y,0),2.7,.15,len,"3A4248","DiamondPlate")
   for _,s in {-1,1} do
    pipe(p,(f*C.new(x+s*.6,y+.6,z0)).Position,(f*C.new(x+s*.6,y+.6,z1)).Position,.28+v*.04,({"8A3A2A","5E6E72","2F6A4A","7A6A2A"})[v],"Metal")
   end
  end
  for z=z0+2,z1-2,6 do box(p,"Kabeltrasse",f*C.new(x,11.6,z),2.4,.25,5,"222A30","Metal") end
  -- Warnstreifen am Boden entlang der Gasse
  for z=z0,z1,2 do for _,s in {-1,1} do box(p,"Warnstreifen",f*C.new(x+s*2,.03,z)*C.Angles(0,.6*s,0),.5,.03,1.2,if (z//2)%2==0 then yellow else black) end end
 end
 -- Schaltschränke an der Wand, einer offen mit Funken
 for n,z in {-6,6} do
  local q=f*at(-27.6,0,z,90)
  cabinet(p,q)
  if n==1 then
   box(p,"Tür",q*C.new(3.2,4,2.6)*C.Angles(0,-1.2,0),3.2,7.6,.13,"88999E","Metal")
   local spark=box(p,"Kontakt",q*C.new(1.6,5.2,1.4),.2,.25,.2,"FFCC82","Neon")
   local l=lamp(spark,"FFA75C",1.2,9) l:SetAttribute("Rang",2)
   new("ParticleEmitter",spark,"Funken",{Texture="rbxasset://textures/particles/sparkles_main.dds",Rate=6,Lifetime=rb.NumberRange.new(.2,.5),
    Speed=rb.NumberRange.new(4,9),SpreadAngle=V2(70,70),Size=rb.NumberSequence.new(.12),LightEmission=1,Color=rb.ColorSequence.new(col("FFC870")),Acceleration=V(0,-30,0)})
  end
  sign(p,q*C.new(0,8.9,1.35),5,.9,"HV  "..n,yellow,black)
 end
 -- undichtes Rohr mit Dampf
 local steam=box(p,"Leck",f*C.new(0,12.6,-4),.3,.3,.3,"8A9A9A","Metal")
 pipe(p,(f*C.new(-29,12.6,-4)).Position,(f*C.new(29,12.6,-4)).Position,.55,"6A7A7E","Metal")
 new("ParticleEmitter",steam,"Dampf",{Texture="rbxasset://textures/particles/smoke_main.dds",Rate=5,Lifetime=rb.NumberRange.new(1.5,2.6),
  Speed=rb.NumberRange.new(1.5,3),SpreadAngle=V2(25,25),Size=rb.NumberSequence.new(1.2,4),
  Transparency=rb.NumberSequence.new({rb.NumberSequenceKeypoint.new(0,.75),rb.NumberSequenceKeypoint.new(1,1)}),Color=rb.ColorSequence.new(col("B8C4C8")),EmissionDirection=E.NormalId.Bottom})
 sign(p,f*at(-29.2,11,-14,90),12,2,"WARTUNG  /  NUR FÜR PERSONAL",c)
 rod(p,"Tonne",f*at(22,1.6,-6),1.2,3.2,"4A3A2A","CorrodedMetal")
 fire(p,f*at(22,3.2,-6),.7)
end

-- 10 TREPPENHAUS: Treppe endet im Schutt, Geländer, grünes Notausgangsschild, Stockwerksschilder
local function stairwell(p,f,c)
 local steps=14
 for k=1,steps do
  local x=-28+(k-.5)*2.86
  box(p,"Stufe",f*C.new(x,k*.5,25.8),2.88,k,7.2,"6E7472","Concrete",true)
  box(p,"Kante",f*C.new(x-1.32,k+.02,25.8),.25,.05,7.2,yellow,"Metal")
 end
 -- Geländer auf der offenen Seite
 local a,b=f*C.new(-28,4.2,22.3),f*C.new(12,18,22.3)
 pipe(p,a.Position,b.Position,.12,steel,"Metal")
 for k=1,steps,2 do rod(p,"Geländerpfosten",f*C.new(-28+k*2.86,k+1.6,22.3),.08,3.2,steel,"Metal") end
 -- Einsturz: Schuttberg und Bewehrungseisen
 for n=1,16 do
  box(p,"Schutt",f*C.new(rng(60,160)*.1,rng(20,150)*.1,rng(225,295)*.1)*C.Angles(rng()*3,rng()*3,rng()*3),rng(15,40)*.1,rng(10,25)*.1,rng(15,40)*.1,({"7A7F7D","5E6361","8A8F8C"})[rng(3)],"Concrete")
 end
 for n=1,5 do
  local q=f*C.new(rng(80,150)*.1,rng(90,150)*.1,rng(225,295)*.1)
  pipe(p,q.Position,(q*C.new(rng(-20,20)*.1,rng(10,30)*.1,rng(-20,20)*.1)).Position,.06,"5A3A2A","CorrodedMetal")
 end
 box(p,"Deckenloch",f*C.new(12,16.98,25.8),8,.04,7,"040506","SmoothPlastic")
 fire(p,f*at(6,0,12),.8)
 -- Absperrung vor der eingestürzten Treppe
 local function fence(cf,len)
  local o=box(p,"Bauzaun",cf*C.new(0,5,0),len,10,.25,"8A9AA0","Metal",true)
  o.Transparency=.62
  for v=-math.floor(len/4),math.floor(len/4) do box(p,"Zaunpfosten",cf*C.new(v*4,5,0),.25,10,.35,"3A4246","Metal") end
  box(p,"Zaunrahmen",cf*C.new(0,10,0),len,.25,.35,"3A4246","Metal")
 end
 fence(f*at(-7.25,0,17.5),44.5)
 fence(f*at(15,0,23.5,90),12)
 sign(p,f*at(-8,6.5,17.2,180),12,1.8,"EINSTURZGEFAHR  –  TREPPE GESPERRT","FF7849","250F12")
 -- Notausgang (grün), Stockwerksangaben
 local exit=f*at(0,12.5,0,90)
 rod(p,"Aufhängung",exit*C.new(0,2.75,0),.05,3.5,steel,"Metal")
 local e=box(p,"Notausgang",exit,7,2,.3,"0F7A3A","Neon")
 local l=lamp(e,"3AFF8A",.8,14) l:SetAttribute("Rang",2)
 sign(p,exit*C.new(0,0,.2),6.6,1.7,"NOTAUSGANG  →","EFFFF4","0F7A3A")
 sign(p,exit*at(0,0,-.2,180),6.6,1.7,"←  NOTAUSGANG","EFFFF4","0F7A3A")
 sign(p,f*at(-20,10,29.3,180),5,5,"EG",white,"2C3A36")
 sign(p,f*at(-12,14.5,29.3,180),8,1.4,"↑  1. OG  /  OP-TRAKT",c)
 sign(p,f*at(-29.3,9,14,90),7,1.4,"↓  UG  KELLER",c)
 for n=1,8 do box(p,"Bruch",f*C.new(rng(-20,25),.08,rng(0,150)*.1)*C.Angles(0,rng()*6.28,0),rng(3,12)*.1,.12,rng(3,12)*.1,"7A7F7D","Concrete") end
end
for i,room in P.rooms do
 local p=group(rooms,room.name)
 local f=at(room.x,0,room.z)
 local c=room.color
 box(p,"Boden",f*C.new(0,-.52,0),60,1,60,ink,"Concrete",true)
 box(p,"Decke",f*C.new(0,17.35,0),60,.7,60,ink,"Concrete",true)
 for a=-4,5 do
  for b=-4,5 do
   local look=LOOK[room.name] or {}
   local tile=box(p,if room.floor=="grate" then "Gitterrost" else "Fliese",f*C.new(a*6-3,-.05,b*6-3),5.96,.1,5.96,(look.tiles or {"374348","424E51","354346","3B474A"})[rng(4)],if room.floor=="grate" then "DiamondPlate" else "Marble")
   tile.Reflectance=if room.floor=="grate" then .02 else .055
  end
 end
 -- Eingetrocknetes Blut und Schleifspuren auf dem Boden
 for n=1,7 do
  local x,z=rng(-26,26),rng(-26,26)
  local size=2+rng()*3.5
  box(p,"Blutfleck",f*C.new(x,.02,z)*C.Angles(0,rng()*6.28,math.pi/2),.03,size,size*(.6+rng()*.5),({"2A0605","220404","330807"})[rng(3)],"Glass",false,"Cylinder").Transparency=.12
  if n%2==0 then
   local len=4+rng()*7
   box(p,"Schleifspur",f*C.new(x,.015,z)*C.Angles(0,rng()*6.28,0)*C.new(0,0,len/2),.7+rng()*.5,.02,len,"260504","Glass").Transparency=.3
  end
 end
 -- Schwebender Staub, nur im Licht sichtbar
 local dust=box(p,"Staub",f*C.new(0,7,0),56,12,56,ink,"SmoothPlastic")
 dust.Transparency=1 dust.CastShadow=false
 new("ParticleEmitter",dust,"Partikel",{Shape=E.ParticleEmitterShape.Box,ShapeStyle=E.ParticleEmitterShapeStyle.Volume,
  Texture="rbxasset://textures/particles/sparkles_main.dds",Rate=14,Lifetime=rb.NumberRange.new(9,14),Speed=rb.NumberRange.new(.05,.25),
  SpreadAngle=V2(180,180),Size=rb.NumberSequence.new(.05),LightInfluence=1,LightEmission=0,Brightness=1.4,
  Transparency=rb.NumberSequence.new({rb.NumberSequenceKeypoint.new(0,1),rb.NumberSequenceKeypoint.new(.3,.55),rb.NumberSequenceKeypoint.new(.7,.55),rb.NumberSequenceKeypoint.new(1,1)}),
  Color=rb.ColorSequence.new(col("C8D2D4")),RotSpeed=rb.NumberRange.new(-20,20)})
 for j=-2,2 do
  box(p,"Träger",f*C.new(12*j,16.75,0),.55,.65,60,steel,"Metal")
  box(p,"Profil",f*C.new(0,16.56,12*j),60,.47,.47,steel,"Metal")
 end
 for _,s in {-1,1} do
  for _,j in {-1,1} do
   local x=s*25
   box(p,"Rohr",f*C.new(x+j*.57,15.46,0)*C.Angles(0,math.pi/2,0),59,.74,.74,if j==1 then "904934" else steel,"Metal",false,"Cylinder")
   box(p,"Spange",f*C.new(x,15.25,17*j),2.7,.32,.5,ink,"Metal")
  end
 end
 for a=-1,1 do
  for b=-1,1 do
   local q=f*C.new(a*18,16,b*18)
   box(p,"Lampe",q,8,.6,3,ink,"Metal")
   for j=-1,1 do
    local look=LOOK[room.name] or {}
    local power=(if a==1 and b==1 then .62 elseif a==0 and b==0 then 1.15 elseif (a+b+i)%3==0 then 0 else .54)*(look.dim or 1)
    local h=if a==1 and b==1 then red elseif power==0 then "2F3A40" elseif a==0 and b==0 then (look.light or pale) else (look.tint or "708F9D")
    local strip=box(p,if a==1 and b==1 then "Flackerlicht" else "Lichtband",q*C.new(0,-.36,j*.85),7.6,.15,.53,h,if power==0 then "Metal" else "Neon")
    -- Future-Licht: jede Deckenlampe wirft echte Schatten
    if j==0 and power>0 then
     local light=lamp(strip,h,power,26,true) light.Shadows=true
     light:SetAttribute("Rang",if a==0 and b==0 then 1 else 2)
     cone(strip,h,power)
    end
   end
  end
 end
 for _,s in {-1,1} do
  for _,j in {-1,1} do
   local q=f*C.new(s*21,0,j*20)
   box(p,"Pfeiler",q*C.new(0,8.5,0),2.8,17,2.8,"768489","Concrete",true)
   box(p,"Schutz",q*C.new(0,2.1,0),3,4.2,3,ink,"Metal")
   box(p,"Orientierung",q*C.new(0,6,0),2.91,2.4,2.91,c)
   box(p,"Lichtkante",q*C.new(0,7.35,0),3,.14,3,c,"Neon")
   sign(p,q*at(0,6,-1.47*j,if j>0 then 180 else 0),2.5,2,string.format("%02d",i),ink,c)
  end
 end
 for n=1,38 do
  local q=f*at(rng(-26,26),.03,rng(-26,26),rng(180))
  box(p,"Papier",q,1.3,.03,1.75,if n%4==0 then "AC956E" else "B1B6AF")
  if n%2==0 then box(p,"Vermerk",q*C.new(0,.026,-.49),.9,.012,.14,"435770") end
 end
 for n=1,14 do
  local q=f*at(rng(-26,26),.006,rng(-26,26))
  local o=rod(p,"Pfütze",q,rng(4,22)/10,.025,"162D3A","Glass")
  o.Transparency=.46 o.Reflectance=.24
 end
 if i==1 then
  desk(p,f*at(-3,0,-10))
  seats(p,f*at(-16,0,7,90))
  seats(p,f*at(17,0,9,-90))
  cabinet(p,f*at(26.9,0,-16,-90))
  local q=f*C.new(-3,11.38,-10)
  sign(p,q,19,3.35,"NOTAUFNAHME",teal)
  cross(p,q*C.new(-11.48,0,0),3,teal)
  for _,s in {-1,1} do box(p,"Aufhängung",q*C.new(8*s,3,0),.11,6,.11,steel,"Metal") end
  for j=-1,1 do box(p,"Leitlinie",f*C.new(12.5,.04,7*j),22,.035,.23,c) end
 elseif i==2 then
  for _,s in {-1,1} do
   bed(p,f*at(-12*s,0,-16))
   bed(p,f*at(-10*s,0,12,180))
   local q=f*at(17*s,0,-14,90)
   box(p,"Schiene",q*C.new(0,14,0),14,.18,.18,steel,"Metal")
   for j=-4,4 do box(p,"Vorhang",q*C.new(j*.87,8,j%2*.23),.96,10,.21,"408D8F","Fabric").Transparency=.19 end
   box(p,"Vorhangwand",q*C.new(0,4,0),8,8,.35,"469596","Fabric",true).Transparency=.99
  end
 elseif i==3 then
  bed(p,f*at(0,0,0))
  for _,s in {-1,1} do
   local q=f*at(4*s,0,0)
   rod(p,"OP-Arm",q*C.new(0,13.6,0),.17,6.8,white,"Metal")
   rod(p,"OP-Leuchte",q*C.new(0,10.43,0),2.7,.64,white,"Metal")
   for j=0,5 do
    local a=j*math.pi/3
    rod(p,"Linse",q*C.new(math.sin(a)*1.58,10,math.cos(a)*1.58),.64,.24,pale,"Neon")
   end
   cabinet(p,f*at(-26,0,s*14,90))
   screen(p,f*at(12*s,5,-12))
   box(p,"EKG-Wagen",f*at(12*s,1.95,-12),3.7,3.9,3,steel,"Metal",true)
  end
  circ(p,f*C.new(0,.08,0)*C.Angles(math.pi/2,0,0),9,.12,c,"Neon",48)
 elseif i==4 then
  local q=f*at(-6,0,-4)
  box(p,"Tomograph",q*C.new(0,3.5,0),15,7,6,white,"Metal",true)
  rod(p,"Öffnung",q*C.new(0,5,3.06)*C.Angles(math.pi/2,0,0),4.6,.18,black,"Metal")
  for j=0,6 do circ(p,q*C.new(0,5,3),4.3+j*.47,.52,if j==1 then c else white,if j==1 then "Neon" else "Metal",32) end
  bed(p,f*at(-6,0,4))
  cabinet(p,f*at(17,0,27,180))
  desk(p,f*at(16,0,0,-90))
 elseif room.name=="PATIENTENZIMMER" then patientRoom(p,f,c)
 elseif room.name=="PAUSENRAUM" then breakRoom(p,f,c)
 elseif room.name=="LEICHENHALLE" then morgue(p,f,c)
 elseif room.name=="KELLER" then basement(p,f,c)
 elseif room.name=="WARTUNGSGANG" then service(p,f,c)
 elseif room.name=="TREPPENHAUS" then stairwell(p,f,c)
 end
 -- Seiten: Türbogen (kommt aus P.doors), Fenster, Isolationsschächte oder geschlossene Wand
 for _,name in SIDES do
  if not doorSide(room,name) then
   local v=SIDE[name]
   local cf=f*at(v[1],0,v[2],v[3])
   if room.win==name then window(p,cf)
   elseif room.out==name then outside(p,cf,i)
   else wall(p,cf,60,"76AEB4") end
  end
 end
end
for i,door in P.doors do
 local f=at(door.x,0,door.z,door.yaw)
 local arch=group(rooms,"Korridor "..i)
 for _,s in {-1,1} do
  wall(arch,f*C.new(18*s,0,0),24,"76AEB4")
  box(arch,"Zarge",f*C.new(6*s,5.55,0),1,11.1,2.3,ink,"Metal",true)
  box(arch,"Licht",f*C.new(5.58*s,5.6,0),.26,10,2.4,pale,"Neon")
  local q=f*at(0,12.85,1.1*s,if s==1 then 0 else 180)
  local dest=P.rooms[if s==1 then (if door.yaw==0 then door.b else door.b) else door.a]
  sign(arch,q,14,2.6,dest.name,dest.color)
  for a=-1,1,2 do box(arch,"Bodenmarkierung",f*C.new(4*a,.048,s*8),.24,.04,12,dest.color) end
 end
 box(arch,"Sturz",f*C.new(0,14,0),12,6,1.85,"677985","Concrete",true)
 local g=group(gates,tostring(i))
 local doorPart=box(g,"Tor",f*C.new(0,5.5,0),11,11,.88,"273742","Metal",true)
 doorPart:SetAttribute("Gate",i)
 for _,s in {-1,1} do
  for _,j in {-1,1} do
   local q=f*at(2.74*j,5.45,.49*s,if s>0 then 0 else 180)
   box(g,"Flügel",q,5.28,10.7,.12,"576B73","Metal")
   box(g,"Sichtfeld",q*C.new(0,1.56,.1),3.88,2.2,.15,black,"Glass")
   box(g,"Sperrlicht",q*C.new(0,4.68,.17),4.8,.22,.21,red,"Neon")
   for k=-2,2 do box(g,"Warnung",q*C.new(k*.9,-3.3,.12)*C.Angles(0,0,.4),.45,.86,.04,yellow) end
  end
  sign(g,f*at(0,4,.72*s,if s>0 then 0 else 180),7.5,1.6,"ZUTRITT   /   "..door.price.." CR",yellow)
 end
end
for _,m in P.machines do
 local p=group(machines,m.id)
 local f=at(m.x,0,m.z,m.yaw)
 local c=m.color
 local forge=m.id=="forge"
 local width=if forge then 10 else 5
 local o=box(p,"Kern",f*C.new(0,4,0),width,8,3.6,ink,"Metal",true)
 box(p,"Sockel",f*C.new(0,.45,0),width+.5,.9,4,steel,"DiamondPlate")
 box(p,"Krone",f*C.new(0,8.25,0),width+.45,.5,4,steel,"Metal")
 for _,s in {-1,1} do
  box(p,"Rahmen",f*C.new(s*width*.46,4,1.89),.32,7.85,.3,c,"Neon")
  box(p,"Seite",f*C.new(s*(width*.5+.03),4,0),.1,5.3,2.5,c,"Metal")
 end
 sign(p,f*C.new(0,7.22,1.94),width-.6,1.38,string.upper(m.name),c)
 sign(p,f*C.new(0,1.47,1.96),width-.6,1,if forge then "BEREIT" else m.price.." CR",white)
 local glow=box(p,"Quelle",f*C.new(0,2.6,2.15),width*.77,.16,.66,c,"Neon")
 lamp(glow,c,1.18,12)
 if forge then
  circ(p,f*C.new(0,4.62,2.05),1.85,.33,c,"Neon",24)
  circ(p,f*C.new(0,4.62,2.08),1.32,.16,pale,"Neon",24)
  for _,s in {-1,1} do
   rod(p,"Spule",f*C.new(3.35*s,4.6,2.16),.52,3.6,steel,"Metal")
   for j=-3,3 do rod(p,"Energie",f*C.new(3.35*s,4.6+j*.46,2.16),.6,.16,c,"Neon") end
  end
 elseif m.gun then pulse(p,f*C.new(0,4.6,1.93),c,.87)
 else cross(p,f*C.new(0,4.6,1.93),2.8,c) end
end
for i=1,72 do
 local a=i*math.pi/36
 local f=at(30+math.sin(a)*rng(205,250),0,math.cos(a)*rng(205,255),180-math.deg(a))
 local h=rng(14,86)
 box(city,"Hochhaus",f*C.new(0,h*.5-25,0),17,h+12,17,"102139","Concrete")
 for j=1,12 do
  box(city,"Fenster",f*C.new(rng(-3,3)*2,rng(-16,h-19),8.56),1.25,1.65,.08,if j%3==0 then "BE8A5E" else "426B9A","Neon")
 end
end
local decay=group(map,"Sperrzone")
local function line(p,a,b,t,color,mat)
 return box(p,"Leitung",C.lookAt((a+b)*.5,b),t,t,(a-b).Magnitude+.02,color,mat)
end
for n,room in P.rooms do
 local f=at(room.x,0,room.z)
 -- Hängende Leitungen, Risse und Feuchtespuren
 for j=1,5 do
  local q=f*at(rng(-17,17),16.1,rng(-17,17),rng(-60,60))
  local depth=rng(18,46)/10
  local prev
  for i=0,10 do
   local p=(q*C.new(i-5,-depth*math.sin(math.pi*i/10),.3*math.sin(i*.4))).Position
   if prev then line(decay,prev,p,.108,black,"Metal") end
   prev=p
  end
  if j==1 then
   local endp=(q*C.new(4,-5.7,.1)).Position
   line(decay,prev,endp,.13,ink,"Metal")
   local spark=box(decay,"Kontakt",C.new(endp),.17,.23,.17,"FFCC82","Neon")
   lamp(spark,"FFA75C",1,7)
  end
 end
 for j=1,14 do
  local q=f*at(rng(-24,24),.036,rng(-24,24),rng(-180,180))
  for i=1,rng(3,7) do
   local nextQ=q*at(0,0,rng(6,14)*.1,rng(-45,45))
   line(decay,q.Position,nextQ.Position,.044,"11191B","Slate")
   q=nextQ
  end
 end
 for _,s in {-1,1} do
  for _,j in {-1,1} do
   local q=f*at(21*s,0,20*j,if j<0 then 0 else 180)
   for k=1,6 do
    local length=rng(7,51)/10
    box(decay,"Oxid",q*C.new(rng(-12,12)*.1,16.3-length*.5,1.413),rng(1,5)*.11,length,.02,"313C35","Concrete").Transparency=rng(34,66)*.01
   end
   local q2=f*at(s*17,0,j*15,rng(-40,40))
   for k=1,7 do
    local r=rod(decay,"Spur",q2*at(k%2*.69,.046,k*1.03,rng(-20,20)),.23,.025,"301D20","Concrete")
    r.Transparency=.13+.075*k
   end
  end
 end
 local q=f*at(0,0,0,SIDE[room.out][3])*C.new(0,0,-29)
 sign(decay,q*C.new(0,9,.5),16,2.4,"QUARANTÄNE   /   13","FF7849","250F12")
 for _,s in {-1,1} do
  local light=box(decay,"Notstrom",q*C.new(s*7,10.6,.6),1.8,.24,.34,red,"Neon")
  lamp(light,red,1.1,12)
  for j=1,2 do
   local stripe=q*C.new(0,4.7+j*.85,.6+j*.11)*C.Angles(0,0,s*.19)
   box(decay,"Absperrband",stripe,16,.47,.04,"B88D35","Fabric")
   for k=-6,6 do box(decay,"Warnmuster",stripe*C.new(k*1.16,0,.03)*C.Angles(0,0,-.55),.46,.46,.04,"171614") end
  end
 end
end
-- THE BLACKOUT: Spuren der Katastrophe. Alles ohne Kollision, damit Wege frei bleiben.
local function wheelchair(p,f)
 local m=group(p,"Rollstuhl")
 box(m,"Sitz",f*C.new(0,1.75,0),1.9,.18,1.8,"1C2326","Fabric")
 box(m,"Lehne",f*C.new(0,2.85,.95)*C.Angles(-.12,0,0),1.9,2,.14,"1C2326","Fabric")
 for _,s in {-1,1} do
  box(m,"Rad",f*C.new(s*1.12,1.25,.25),.12,2.5,2.5,"191B1D","Rubber",false,"Cylinder")
  box(m,"Greifring",f*C.new(s*1.22,1.25,.25),.05,2.25,2.25,steel,"Metal",false,"Cylinder")
  box(m,"Lenkrolle",f*C.new(s*.82,.3,-.85),.12,.6,.6,"191B1D","Rubber",false,"Cylinder")
  box(m,"Rohr",f*C.new(s*.98,2.2,.2),.1,1.9,2.1,steel,"Metal")
  box(m,"Griff",f*C.new(s*.85,3.85,1.18)*C.Angles(math.pi/2,0,0),.14,.5,.14,"111111","Rubber")
  box(m,"Fussraste",f*C.new(s*.45,.55,-1.15),.7,.08,.45,steel,"Metal")
 end
 if rng()<.6 then box(m,"Blutfleck",f*C.new(.3,1.86,-.2),1,.02,.8,"3A0605","Fabric") end
 return m
end
local function drip(p,f)
 local m=group(p,"Infusionsständer")
 for k=0,4 do box(m,"Fuss",f*C.new(0,.12,0)*C.Angles(0,k*math.pi*.4,0)*C.new(0,0,.55),.12,.1,1.1,steel,"Metal") end
 rod(m,"Stange",f*C.new(0,3.4,0)*C.Angles(0,0,math.pi/2),.06,6.6,steel,"Metal")
 box(m,"Haken",f*C.new(0,6.7,0),1.2,.06,.06,steel,"Metal")
 local bag=box(m,"Beutel",f*C.new(.5,6.1,0),.5,.8,.18,"C9D9C2","Glass")
 bag.Transparency=.35
 box(m,"Inhalt",f*C.new(.5,5.9,0),.42,.35,.14,if rng()<.5 then "5B0A08" else "C9C47C","Glass").Transparency=.2
 box(m,"Schlauch",f*C.new(.5,4.4,.05),.03,2.6,.03,"D9E3E0","Glass").Transparency=.4
 return m
end
local function wreck(p,f)
 -- Umgekipptes Bett, Matratze daneben
 local m=group(p,"Umgekippt")
 local side=f*C.new(0,2.3,0)*C.Angles(0,0,math.pi/2-.08)
 box(m,"Gestell",side,4.6,.5,8.2,steel,"Metal")
 for _,j in {-1,1} do
  box(m,"Bein",side*C.new(-.9,1.4*j,3.6),1.2,.12,.12,steel,"Metal")
  box(m,"Rolle",side*C.new(-1.6,1.4*j,3.6),.45,.5,.5,ink,"Rubber",false,"Cylinder")
  box(m,"Bein",side*C.new(-.9,1.4*j,-3.6),1.2,.12,.12,steel,"Metal")
 end
 box(m,"Matratze",f*C.new(-2.6,.35,.4)*C.Angles(0,.25,.06),4.2,.6,7.8,"B4C3C0","Fabric")
 box(m,"Blutfleck",f*C.new(-2.4,.67,1.2)*C.Angles(0,.25,0),2.2,.02,2.8,"3A0605","Fabric")
 box(m,"Laken",f*C.new(-.2,.06,-3.4)*C.Angles(0,.8,0),3,.06,2.6,"8FA3A2","Fabric")
 return m
end
local function ceilingHole(p,f)
 -- Herabgestürzte Deckenplatten, darüber ein dunkles Loch mit Kabeln
 box(p,"Deckenloch",f*C.new(0,16.97,0),5.4,.04,5.4,"040506","SmoothPlastic")
 local hang=box(p,"Deckenplatte",f*C.new(2.1,15.6,0)*C.Angles(0,0,1.1),3,.12,2.8,"9AA3A0","Concrete")
 hang.Transparency=.02
 for k=1,3 do
  box(p,"Deckenplatte",f*C.new(rng(-20,20)*.1,.07+k*.05,rng(-20,20)*.1)*C.Angles(rng(-8,8)*.01,rng()*6.28,rng(-8,8)*.01),2.6,.1,2.2+rng(),"9AA3A0","Concrete")
 end
 for k=1,6 do
  box(p,"Bruch",f*C.new(rng(-30,30)*.1,.05,rng(-30,30)*.1)*C.Angles(0,rng()*6.28,0),rng(3,9)*.1,.08,rng(3,9)*.1,"8C9590","Concrete")
 end
 for k=-1,1,2 do
  local a=(f*C.new(k*.8,16.9,.5)).Position
  local b=(f*C.new(k*1.1,12.6+rng(),.2)).Position
  box(p,"Kabel",C.lookAt((a+b)*.5,b),.09,.09,(a-b).Magnitude,"101010","Rubber")
 end
end
local function damp(p,cf,w,h)
 -- Feuchte Wandstelle mit Rostläufern
 local o=box(p,"Feuchte",cf,w,h,.03,"1C2420","Concrete")
 o.Transparency=.35
 for k=1,4 do
  local len=rng(10,40)*.1
  box(p,"Rostspur",cf*C.new(rng(-10,10)*w*.04,-h*.5-len*.4,.01),.08+rng()*.12,len,.02,"5A2E18","CorrodedMetal").Transparency=.25
 end
end
local blocked={}
for _,m in P.machines do table.insert(blocked,{m.x,m.z,9}) end
for _,b in P.boxes do table.insert(blocked,{b.x,b.z,8}) end
for _,o in P.doors do table.insert(blocked,{o.x,o.z,11}) end
local furniture={
 {{-3,-10,7},{-16,7,6},{17,9,6},{26.9,-16,5},{0,15,5}},
 {{-12,-16,6},{12,-16,6},{-10,12,6},{10,12,6},{-17,-14,6},{17,-14,6}},
 {{0,0,8},{-12,-12,4},{12,-12,4},{-26,-14,4},{-26,14,4}},
 {{-6,-4,10},{-6,4,6},{17,27,4},{16,0,6}},
 {{22,-13,5},{22,0,5},{22,13,5},{-2,-13,5},{-2,0,5},{-2,13,5}},
 {{-8,-4,5},{8,4,5},{11,27,5},{19,27,4},{-9,27,5},{25,0,5},{19,0,3},{-27,0,5}},
 {{-27,-12,5},{-27,0,5},{-27,12,5},{-6,8,5},{8,-10,5},{14,14,4},{-12,-14,4}},
 {{10,-14,6},{16,10,7},{-12,-22,5},{-4,-24,4},{-20,-8,3}},
 {{-12,-16,4},{-12,-6,4},{-12,4,4},{-12,12,3},{12,-16,4},{12,-6,4},{12,4,4},{-27,-6,4},{-27,6,4}},
 {{-22,24,7},{-10,24,7},{2,24,7},{13,24,6}},
}
local function free(i,x,z,r)
 local room=P.rooms[i]
 for _,b in blocked do if (V(b[1],0,b[2])-V(room.x+x,0,room.z+z)).Magnitude<b[3]+r then return false end end
 for _,b in furniture[i] do if (V(b[1],0,b[2])-V(x,0,z)).Magnitude<b[3]+r then return false end end
 for _,s in {-1,1} do for _,j in {-1,1} do if (V(21*s,0,20*j)-V(x,0,z)).Magnitude<3.5+r then return false end end end
 return true
end
local function spot(i,r,edge)
 for _=1,80 do
  local x,z
  if edge then
   local s=if rng()<.5 then -1 else 1
   if rng()<.5 then x,z=s*rng(22,26),rng(-24,24) else x,z=rng(-24,24),s*rng(22,26) end
  else x,z=rng(-24,24),rng(-24,24) end
  if free(i,x,z,r) then return x,z end
 end
 return nil
end
for i,room in P.rooms do
 local p=group(rooms:FindFirstChild(room.name),"Spuren")
 local f=at(room.x,0,room.z)
 for n=1,2 do
  local x,z=spot(i,2,true)
  if x then wheelchair(p,f*at(x,0,z,rng(0,359))) end
 end
 for n=1,2 do
  local x,z=spot(i,1,true)
  if x then
   -- der zweite Ständer ist umgestürzt
   drip(p,f*at(x,if n==2 then .35 else 0,z,rng(0,359))*C.Angles(0,0,if n==2 then 1.45 else 0))
  end
 end
 if i~=3 then
  local x,z=spot(i,5,true)
  if x then
   wreck(p,f*at(x,0,z,if math.abs(x)>math.abs(z) then 0 else 90))
   -- in einigen Räumen brennt das umgekippte Bett
   if BURN[room.name] then fire(p,f*at(x-1,0,z),1.5) end
  end
 end
 for n=1,2 do
  local x,z=spot(i,3,false)
  if x then ceilingHole(p,f*at(x,0,z,rng(0,90))) end
 end
 -- Feuchte und Rost an den Pfeilern
 for _,s in {-1,1} do
  for _,j in {-1,1} do
   if rng()<.7 then damp(p,f*at(21*s,0,20*j,if j<0 then 180 else 0)*C.new(rng(-6,6)*.1,rng(100,140)*.1,1.42),rng(9,16)*.1,rng(18,40)*.1) end
  end
 end
 -- Mehr Pfützen unter den Deckenlöchern und den undichten Rohren
 for n=1,6 do
  local x,z=spot(i,2,false)
  if x then
   local o=rod(p,"Pfütze",f*at(x,.008,z),rng(10,32)/10,.02,"0F2430","Glass")
   o.Transparency=.38 o.Reflectance=.32
  end
 end
end
-- Eigenes Kistenmodell. Die Sockel bleiben bei einem Ortswechsel stehen.
local boxes=group(map,"Fundstellen")
for id,v in P.boxes do
 local pad=group(boxes,tostring(id))
 local f=at(v.x,0,v.z,v.yaw)
 box(pad,"Wagen",f*C.new(0,.82,0),6.6,1.64,3.55,"293139","DiamondPlate",true)
 for _,s in {-1,1} do
  for _,j in {-1,1} do
   box(pad,"Rad",f*C.new(s*3.23,.41,j*1.36),.33,.81,.81,black,"Metal",false,"Cylinder")
  end
 end
 local chest=group(pad,"Truhe")
 box(chest,"Kern",f*C.new(0,2.56,0),6.42,1.88,3.48,"482B21","WoodPlanks")
 box(chest,"Fuge",f*C.new(0,3.43,0),6.48,.13,3.56,"FFB23B","Neon")
 local lid=group(chest,"Deckel")
 box(lid,"Holz",f*C.new(0,3.88,0),6.5,.76,3.57,"563527","WoodPlanks")
 for _,s in {-1,1} do
  box(chest,"Band",f*C.new(s*2.52,2.5,0),.38,1.82,3.64,steel,"DiamondPlate")
  box(lid,"Band",f*C.new(s*2.52,3.88,0),.4,.84,3.67,steel,"DiamondPlate")
  for _,j in {-1,1} do
   box(chest,"Ecke",f*C.new(3.1*s,2.51,j*1.69),.37,1.81,.32,ink,"Metal")
   box(chest,"Bolzen",f*C.new(2.53*s,2.54+j*.58,1.86),.17,.17,.08,yellow,"Metal")
  end
 end
 sign(chest,f*C.new(0,2.55,1.83),3.7,1.25,"?   13   ?","FFD68A")
 box(chest,"Innenlicht",f*C.new(0,3.54,0),5.87,.07,2.96,yellow,"Neon")
 local o=box(chest,"Signal",f*C.new(0,4.45,0),.14,.14,.14,yellow,"Neon")
 lamp(o,"FFAE5A",2.3,15)
 if id~=1 then
  for _,o in chest:GetDescendants() do
   if o:IsA("BasePart") then o.Transparency=1 elseif o:IsA("SurfaceGui") or o:IsA("Light") then o.Enabled=false end
  end
 end
end

new("SpawnLocation",w,"Ankunft",{Size=V(6,.25,6),CFrame=at(0,.16,15),Anchored=true,CanCollide=false,Transparency=1,Neutral=true,Duration=0})
w.CurrentCamera=new("Camera",w,"Camera",{CFrame=C.lookAt(V(11,7,19),V(-3,6,-9)),Focus=C.new(0,5,0),FieldOfView=70})
-- Bis zu vier Spieler; maßgeblich ist die Servergröße in den Spieleinstellungen
pcall(function() d:GetService("Players").MaxPlayers=P.maxPlayers end)
local rs=d:GetService("ReplicatedStorage")
new("RemoteEvent",rs,"Funk")
new("UnreliableRemoteEvent",rs,"Bewegung")
-- Oberflächen der Hülle (Bild-IDs aus P.zombieModel, eingetragen von hochladen.py)
do
 local looks=P.zombieModel and P.zombieModel.looks or {}
 local folder
 for _,part in {"Koerper","Hemd","Hose","Haare"} do
  local t=looks[part]
  if t and (t.color or 0)>0 then
   folder=folder or new("Folder",rs,"Oberflaechen")
   local sa=new("SurfaceAppearance",folder,part)
   sa.ColorMap="rbxassetid://"..t.color
   if (t.normal or 0)>0 then sa.NormalMap="rbxassetid://"..t.normal end
   if (t.rough or 0)>0 then sa.RoughnessMap="rbxassetid://"..t.rough end
   sa.AlphaMode=if t.alpha then E.AlphaMode.Transparency else E.AlphaMode.Overlay
  end
 end
end
local s=d:GetService("ServerScriptService")
d:GetService("StarterPlayer").EnableMouseLockOption=false
local sp=new("StarterPlayerScripts",d:GetService("StarterPlayer"),"StarterPlayerScripts")
for _,name in {"Plan","Wege","Kasse","Dienst","Visite","Infizierte","Regie","Huelle"} do
 if fs.isFile(name..".luau") then
  local src=fs.readFile(name..".luau")
  require("@lune/luau").compile(src)
  new(if name=="Visite" then "LocalScript" elseif name=="Dienst" then "Script" else "ModuleScript",if name=="Visite" then sp elseif name=="Plan" or name=="Infizierte" or name=="Regie" or name=="Huelle" then rs else s,name,{Source=src})
 end
end
local bin=rb.serializePlace(d)
fs.writeFile("Nachtschicht-4-Blackout.rbxl",bin)
local copy=rb.deserializePlace(bin)
print(#copy:GetDescendants(),#bin,copy.Workspace.CurrentCamera)
fs.writeFile("Nachtschicht-4-Blackout.rbxlx",rb.serializePlace(copy,true))
