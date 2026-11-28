local P={}
local RS=game:GetService("ReplicatedStorage")
local C=require(RS:WaitForChild("Config"))
local X=require(RS:WaitForChild("Systems"))
local function num(v,lo,hi,default) if type(v)~="number" or v~=v or math.abs(v)==math.huge then return default end return math.clamp(math.floor(v),lo,hi) end
local function dict(v) return type(v)=="table" and v or {} end
function P.Normalize(d,base)
 base.Zone=num(d.Zone,1,#C.Zones,1);base.Rebirths=num(d.Rebirths,0,10000,0);base.Pets={};base.PetEquip={};base.Mutations={};base.Entitlements={};base.Receipts={};base.Index={}
 for i=1,#C.Pets do local k=tostring(i);local n=num(dict(d.Pets)[k],0,999,0);if n>0 then base.Pets[k]=n end end
 for _,i in ipairs(dict(d.PetEquip)) do if type(i)=="number" and base.Pets[tostring(i)] and not table.find(base.PetEquip,i) and #base.PetEquip<4 then table.insert(base.PetEquip,i) end end
 for i=1,#C.Bricks do local k=tostring(i);local m=dict(d.Mutations)[k];if type(m)=="number" and C.Mutations[m] and base.Owned[k] then base.Mutations[k]=m end end
 for k in pairs(C.Passes) do local v=dict(d.Entitlements)[k];if v==true or (type(v)=="number" and v>os.time()) then base.Entitlements[k]=v end end
 for k,v in pairs(dict(d.Receipts)) do if type(k)=="string" and #k<150 and v==true then base.Receipts[k]=true end end
 for k,v in pairs(dict(d.Index)) do if type(k)=="string" and #k<40 and v==true then base.Index[k]=true end end
 for _,k in {"Daily","LastSeen","Played","QuestDay","QuestBase","QuestClaim","Perfect","Bosses","TotalDamage","Tutorial","Weekly","WeekBase","WeekClaim","PlayClaim","OfflinePending"} do base[k]=num(d[k],0,1000000000000,0) end
 base.Settings={LowFX=dict(d.Settings).LowFX==true}
 if C.Bricks[base.Equipped].Zone>base.Zone then base.Equipped=1 end
 return X.Normalize(d,base)
end
function P.Has(d,key,official) local v=d.Entitlements[key];return (official and official[key]==true) or v==true or (type(v)=="number" and v>os.time()) or false end
function P.PetBonus(d,slots) local n=0;for i,id in ipairs(d.PetEquip) do if i<=slots then n+=.05+id*.025 end end;return n end
function P.RebirthCost(d) return math.min(750000000,math.floor(18000*2.3^math.min(d.Rebirths,12))) end
function P.TrainCost(d) return 50+d.Strength*25 end
function P.IsAdmin(p) return (game.CreatorType==Enum.CreatorType.User and game.CreatorId>0 and p.UserId==game.CreatorId) or table.find(C.AdminIds,p.UserId)~=nil end
function P.SyncPeriod(d)
 local day=math.floor(os.time()/86400);local week=math.floor(day/7)
 if d.QuestDay~=day then d.QuestDay=day;d.QuestBase=d.Smashed;d.QuestClaim=0 end
 if d.Weekly~=week then d.Weekly=week;d.WeekBase=d.Smashed;d.WeekClaim=0 end
end
return P
