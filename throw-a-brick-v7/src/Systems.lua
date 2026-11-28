local X={}
X.BaseNames={"Starter Workshop","Industrial Workshop","Luxury Headquarters","Cyber Laboratory","Cosmic Fortress"}
X.BaseCosts={0,5000,100000,2500000,50000000}
X.UpgradeKeys={"Damage","ThrowSpeed","CriticalChance","CriticalDamage","ImpactRadius","ReloadSpeed","CashMultiplier"}
X.Contracts={{Name="Window Rookie",Key="Smashed",Goal=20,Cash=800,Gems=5},{Name="Heavy Impact",Key="TotalDamage",Goal=10000,Cash=4000,Gems=15},{Name="Critical Expert",Key="Criticals",Goal=25,Cash=6000,Gems=20},{Name="Boss Hunter",Key="Bosses",Goal=1,Cash=10000,Gems=30},{Name="Combo Master",Key="Best",Goal=25,Cash=15000,Gems=40}}
X.Achievements={{Name="First Smash",Key="Smashed",Goal=1,Gems=5},{Name="100 Windows",Key="Smashed",Goal=100,Gems=25},{Name="1000 Windows",Key="Smashed",Goal=1000,Gems=100},{Name="First Boss",Key="Bosses",Goal=1,Gems=25},{Name="First Rebirth",Key="Rebirths",Goal=1,Gems=50}}
X.BossNames={"","Window Golem","Glass Titan","Royal Crystal King","Industrial Destroyer","Frost Colossus","Cyber Overlord","Infinity Glass King"}
X.Season=1
X.Codes={} -- Add authorized public promo codes here: ["CODE"]={Cash=100,Gems=5}.
X.GraphicModes={"Low","Medium","High"}
X.EventTypes={"Double Cash","Golden Windows","Critical Frenzy","Mega Brick","Rainbow Windows","Glass Storm","Giant Window","Boss Rush","Frozen District","Cosmic Energy"}
X.Themes={Color3.fromRGB(72,101,126),Color3.fromRGB(42,154,182),Color3.fromRGB(205,166,77),Color3.fromRGB(154,82,216),Color3.fromRGB(62,176,112)}
local function number(n,lo,hi,default) if type(n)~="number" or n~=n or math.abs(n)==math.huge then return default end return math.clamp(math.floor(n),lo,hi) end
local function dict(t) return type(t)=="table" and t or {} end
function X.Normalize(d,b)
 b.Cosmetics=number(d.Cosmetics,1,5,1);b.CosmeticOwned={["1"]=true};for i=2,5 do if dict(d.CosmeticOwned)[tostring(i)]==true then b.CosmeticOwned[tostring(i)]=true end end
 if not b.CosmeticOwned[tostring(b.Cosmetics)] then b.Cosmetics=1 end
 b.Codes={};for k,v in pairs(dict(d.Codes)) do if type(k)=="string" and #k<=40 and v==true then b.Codes[k]=true end end
 b.GraphicMode=number(d.GraphicMode,1,3,2)
 b.Gems=number(d.Gems,0,1e12,0);b.BaseLevel=number(d.BaseLevel,1,5,1);b.BaseTheme=number(d.BaseTheme,1,5,1)
 b.Upgrades={};for _,k in X.UpgradeKeys do b.Upgrades[k]=number(dict(d.Upgrades)[k],0,20,0) end
 b.Criticals=number(d.Criticals,0,1e12,0);b.VIPDaily=number(d.VIPDaily,0,1e12,0)
 b.PassXP=d.PassSeason==X.Season and number(d.PassXP,0,5000,0) or 0;b.PassSeason=X.Season
 b.PassFree={};b.PassPremium={};b.Achievements={};b.LockedPets={}
 for i=1,50 do local k=tostring(i);if d.PassSeason==X.Season then if dict(d.PassFree)[k]==true then b.PassFree[k]=true end;if dict(d.PassPremium)[k]==true then b.PassPremium[k]=true end end end
 for i in ipairs(X.Achievements) do local k=tostring(i);if dict(d.Achievements)[k]==true then b.Achievements[k]=true end end
 for k in pairs(b.Pets) do if dict(d.LockedPets)[k]==true then b.LockedPets[k]=true end end
 b.ContractDay=number(d.ContractDay,0,1e12,0);b.ContractClaims={};b.ContractStart={}
 for i in ipairs(X.Contracts) do local k=tostring(i);b.ContractClaims[k]=dict(d.ContractClaims)[k]==true;b.ContractStart[k]=number(dict(d.ContractStart)[k],0,1e12,0) end
 return b
end
function X.ContractSync(d)
 local day=math.floor(os.time()/86400)
 if d.ContractDay~=day then
  d.ContractDay=day;d.ContractClaims={};d.ContractStart={}
  for i,c in ipairs(X.Contracts) do d.ContractStart[tostring(i)]=d[c.Key] or 0 end
 end
end
function X.Progress(d,i)
 local c=X.Contracts[i];if not c then return 0 end
 if c.Key=="Best" then return math.min(c.Goal,d.Best) end
 return math.clamp((d[c.Key] or 0)-(d.ContractStart[tostring(i)] or 0),0,c.Goal)
end
function X.UpgradeCost(d,k) return math.floor(250*1.65^(d.Upgrades[k] or 0)) end
function X.Level(d) return math.min(50,math.floor(d.PassXP/100)) end
function X.PassReward(i,premium) return i*100*(premium and 2 or 1),i*(premium and 3 or 1) end
function X.Combo(n)
 if n>=500 then return 3 elseif n>=250 then return 2.5 elseif n>=100 then return 2 elseif n>=50 then return 1.5 elseif n>=25 then return 1.35 elseif n>=10 then return 1.2 elseif n>=5 then return 1.1 end return 1
end
return X
