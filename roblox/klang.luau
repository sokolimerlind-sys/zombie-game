-- Test: Mischpult, Verdeckung, Hall je Raum, dynamische Musik, Stimmen-Begrenzung
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local d=r.deserializePlace(fs.readFile("Nachtschicht-4-Blackout.rbxl"))
local P=luau.load(d.ReplicatedStorage.Plan.Source,{environment=table.clone(r)})()
local V=r.Vector3.new
-- Lune: Klangereignisse, Raycast und Zeit nachbilden
local function signal() return {Connect=function(self,f) self.f=f end} end
r.implementProperty("Sound","Ended",function() return signal() end)
r.implementMethod("Sound","Play",function() end)
_G.now=100
r.implementMethod("Workspace","GetServerTimeNow",function() return _G.now end)
local wall=false
r.implementMethod("Workspace","Raycast",function(_,from,dir)
 if wall then return {Position=from+dir*.5} end
 return nil
end)
local ss=d:GetService("SoundService")
local env=table.clone(r)
env.game={GetService=function(_,k) if k=="SoundService" then return ss end return {Plan="Plan"} end}
env.require=function() return P end
env.workspace=d.Workspace
env.task={delay=function() end}
env.RaycastParams={new=function() return {} end}
local R=luau.load(d.ReplicatedStorage.Regie.Source,{environment=env})()

-- Gruppen mit Reglern
local g=R.mixer()
assert(g and g.Master and g.Master.Parent==ss,"master")
for _,n in R.GROUPS do assert(g[n[1]],"gruppe "..n[1]) if n[1]~="Master" then assert(g[n[1]].Parent==g.Master) end end
R.setVolume("Musik",.3) assert(math.abs(g.Musik.Volume-.3)<1e-6)

-- Musik-Schichten: Spannung fern, Kampf nah
P.sounds.musicTension=301 P.sounds.musicFight=302 P.sounds.musicCalm=303 P.sounds.vent=304
P.sounds.zombieMoan={401,402,403}
local ui=r.Instance.new("Folder")
R.start({map=d.Workspace.Klinik13,lighting=d.Lighting,ui=ui,tier="HIGH",flash=1,nightfall=function() end})
local cam={CFrame=r.CFrame.new(0,5,0)}
local function run(n,closest,mood)
 for _=1,n do _G.now+=.05 R.danger(closest) R.mood(mood) R.step(_G.now,.05,cam) end
end
run(300,60,"fight")
local ten,fig,calm=ui.musicTension,ui.musicFight,ui.musicCalm
assert(ten.Volume>.25 and fig.Volume<.03,("fern: spannung %.2f kampf %.2f"):format(ten.Volume,fig.Volume))
run(300,5,"fight")
assert(fig.Volume>.25 and ten.Volume<.12,("nah: spannung %.2f kampf %.2f"):format(ten.Volume,fig.Volume))
run(300,5,"calm")
assert(calm.Volume>.25 and fig.Volume<.03,"ruhe")
-- (Lune speichert Verweise nur innerhalb derselben Instanz-Hierarchie: Gruppen der Schleifen hier nicht prüfbar)

-- Stimme: räumlich, Varianten aus der Liste, eigene Gruppe, Verdeckung durch Wände
local pos=V(10,0,0)
local s=R.voice(1,false,function() return pos end)
assert(s and s.SoundGroup==g.Gegner,"stimme")
local id=tonumber(s.SoundId:match("%d+"))
assert(id==401 or id==402 or id==403,"variante "..s.SoundId)
local eq=s:FindFirstChildOfClass("EqualizerSoundEffect")
assert(eq,"equalizer")
wall=false run(20,60,"fight") assert(eq.HighGain>-1,"frei: "..eq.HighGain)
wall=true run(20,60,"fight") assert(eq.HighGain<-20 and eq.MidGain<-6,"verdeckt: "..eq.HighGain)
-- Quelle folgt der Figur
pos=V(20,0,5) run(2,60,"fight")
assert((s.Parent.WorldPosition-V(20,4.6,5)).Magnitude<.01,"folgt nicht")
-- höchstens 6 Stimmen gleichzeitig
local n=1
for _=1,10 do if R.voice(2,false,function() return pos end) then n+=1 end end
assert(n==6,"stimmen "..n)

-- Hall nach Raum
local function at(x,z) cam={CFrame=r.CFrame.new(x,5,z)} run(1,60,"fight") return ss.AmbientReverb.Name end
assert(at(60,-60)=="Bathroom","OP")
assert(at(0,0)=="StoneRoom","Notaufnahme")
assert(at(30,0)=="StoneCorridor","Flur")
print("Mischpult 7 Gruppen, Musik-Schichten nach Gefahr, Stimmen mit Verdeckung und Begrenzung, Hall je Raum OK")
