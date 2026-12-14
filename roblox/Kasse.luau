-- Dauerhafte Medaillen, Wiederbelebungen, Kill- und Todeszähler. Skins laufen über Game Pässe.
local Store={}
Store.__index=Store
function Store.new(db,demo)
 return setmetatable({db=db,demo=demo,memory={}},Store)
end
function Store:update(user,change)
 local key="u"..tostring(user)
 local function fresh() return {tokens=0,best=0,receipts={},revision=0} end
 local function apply(old)
  local v=old or fresh()
  change(v)
  v.revision+=1
  return v
 end
 if self.demo then
  if change then self.memory[key]=apply(self.memory[key]) end
  return self.memory[key] or fresh()
 end
 local ok,v=pcall(function()
  if not change then return self.db:GetAsync(key) or fresh() end
  return self.db:UpdateAsync(key,apply)
 end)
 if ok then return v end
 warn("Profil nicht verfügbar",v)
 return nil
end
function Store:credit(user,receipt)
 return self:update(user,function(v)
  if not v.receipts[receipt] then
   v.receipts[receipt]=true
   v.tokens+=1
  end
 end)
end
function Store:redeem(user,request)
 return self:update(user,function(v)
  if v.last==request or v.tokens<1 then return end
  v.tokens-=1
  v.last=request
 end)
end
function Store:save(user,wave)
 return self:update(user,function(v) v.best=math.max(wave,v.best) end)
end
-- Gesamtzahlen für freispielbare Skins und den Todeszähler
function Store:tally(user,kills)
 return self:update(user,function(v) v.kills=(v.kills or 0)+kills end)
end
function Store:died(user)
 return self:update(user,function(v) v.deaths=(v.deaths or 0)+1 end)
end
function Store.resolve(market,product)
 if product.id>0 then return product.id end
 local id=nil
 local pages=market:GetDeveloperProductsAsync()
 repeat
  for _,p in pages:GetCurrentPage() do
   if p.Name==product.name then
    if id then return nil end
    id=tonumber(p.ProductId or p.DeveloperProductId)
   end
  end
  if pages.IsFinished then break end
  pages:AdvanceToNextPageAsync()
 until false
 return id
end
return Store
