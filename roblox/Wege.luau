-- Flussfelder auf dem Klinikgrundriss. Möbel und gekaufte Türen teilen dieselbe Geometrie.
local Nav={}
Nav.__index=Nav
-- Raster mit 2er-Feldern. Die Grenzen ergeben sich aus den Wänden der Karte (X0/Z0 = linke untere Ecke).
function Nav.new(map)
 local self=setmetatable({walls={},points={},links={}},Nav)
 for _,o in map:GetDescendants() do
  if o:IsA("BasePart") and o:GetAttribute("Block") then
   local c=o.CFrame
   local p=c.Position
   local size=o.Size
   local dx=(math.abs(c.RightVector.X)*size.X+math.abs(c.LookVector.X)*size.Z)*.5
   local dz=(math.abs(c.RightVector.Z)*size.X+math.abs(c.LookVector.Z)*size.Z)*.5
   table.insert(self.walls,{x=p.X,z=p.Z,dx=dx,dz=dz,gate=o:GetAttribute("Gate")})
  end
 end
 local x0,x1,z0,z1=math.huge,-math.huge,math.huge,-math.huge
 for _,o in self.walls do
  x0=math.min(x0,o.x-o.dx) x1=math.max(x1,o.x+o.dx) z0=math.min(z0,o.z-o.dz) z1=math.max(z1,o.z+o.dz)
 end
 if x0==math.huge then x0,x1,z0,z1=-28,88,-88,28 end
 self.X0=2*math.floor(x0/2) self.Z0=2*math.floor(z0/2)
 self.SX=math.floor((x1-self.X0)/2)+2 self.SZ=math.floor((z1-self.Z0)/2)+2
 for i=0,self.SX*self.SZ-1 do self.points[i+1]={x=self.X0+2*(i%self.SX),z=self.Z0+2*math.floor(i/self.SX)} end
 return self
end
function Nav:number(a,b) return b*self.SX+a+1 end
function Nav:build(open)
 local blocked={}
 self.links={}
 for _,o in self.walls do
  if not (o.gate and open[o.gate]) then
   local x=(o.x-self.X0)/2
   local z=(o.z-self.Z0)/2
   local dx=(o.dx+1.12)/2
   local dz=(o.dz+1.12)/2
   for a=math.max(0,math.ceil(x-dx)),math.min(self.SX-1,math.floor(x+dx)) do
    for b=math.max(0,math.ceil(z-dz)),math.min(self.SZ-1,math.floor(z+dz)) do blocked[self:number(a,b)]=true end
   end
  end
 end
 for k in self.points do
  if not blocked[k] then
   local t={}
   self.links[k]=t
   for _,off in {-self.SX,self.SX,-1,1} do
    local j=k+off
    if self.points[j] and not blocked[j] and math.abs(self.points[j].x-self.points[k].x)<3 then table.insert(t,j) end
   end
  end
 end
end
function Nav:nearest(x,z)
 local a=math.clamp(math.round((x-self.X0)/2),0,self.SX-1)
 local b=math.clamp(math.round((z-self.Z0)/2),0,self.SZ-1)
 local k=self:number(a,b)
 if self.links[k] then return k end
 local best,dist=nil,math.huge
 for i=math.max(0,a-5),math.min(self.SX-1,a+5) do
  for j=math.max(0,b-5),math.min(self.SZ-1,b+5) do
   local n=self:number(i,j)
   local p=self.points[n]
   local d=(p.x-x)^2+(p.z-z)^2
   if self.links[n] and d<dist then best=n dist=d end
  end
 end
 return best
end
function Nav:flow(goal)
 local flow={[goal]=goal}
 local dist={[goal]=0}
 local q={goal}
 local k=1
 while k<=#q do
  local a=q[k]
  k+=1
  for _,j in self.links[a] do
   if not flow[j] then flow[j]=a dist[j]=dist[a]+1 table.insert(q,j) end
  end
 end
 return {next=flow,d=dist,goal=goal}
end
return Nav
