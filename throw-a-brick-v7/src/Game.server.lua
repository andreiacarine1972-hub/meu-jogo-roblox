local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local DS=game:GetService("DataStoreService")
local Http=game:GetService("HttpService")
local C=require(RS:WaitForChild("Config"))
local remote=Instance.new("RemoteEvent");remote.Name="BrickAction";remote.Parent=RS
local fx=Instance.new("RemoteEvent");fx.Name="BrickFX";fx.Parent=RS
-- Local/unpublished Studio places cannot obtain a DataStore. Never abort world startup.
local function getStore(name)
 if Run:IsStudio() and game.PlaceId==0 then return nil end
 local ok,result=pcall(function() return DS:GetDataStore(name) end)
 if ok then return result end
 warn("BrickSmash DataStore unavailable:",name,result)
 return nil
end
local store=getStore(Run:IsStudio() and "BrickSmash_dev_v6_linear" or "BrickSmash_live_v6_linear")
local session=Http:GenerateGUID(false)
local profiles, windows, cooldown, charging, combo, inflight, saving={},{},{},{},{},{},{}
local closing=false
local P=require(RS:WaitForChild("Progression"))
local X=require(RS:WaitForChild("Systems"))
local syncExtended,onLoaded
local function int(n,lo,hi,default)
 if type(n)~="number" or n~=n or math.abs(n)==math.huge then return default end
 return math.clamp(math.floor(n),lo,hi)
end
local function normalize(d)
 d=type(d)=="table" and d or {}
 local own={["1"]=true}
 if type(d.Owned)=="table" then for i=2,#C.Bricks do if d.Owned[tostring(i)]==true then own[tostring(i)]=true end end end
 local equip=int(d.Equipped,1,#C.Bricks,1);if not own[tostring(equip)] then equip=1 end
 return P.Normalize(d,{Cash=int(d.Cash,0,1000000000000000,0),Strength=int(d.Strength,0,100000,0),Equipped=equip,Owned=own,Smashed=int(d.Smashed,0,1000000000,0),Best=int(d.Best,0,1000000000,0)})
end
local function state(p)
 local q=profiles[p];if not q then return end
 local d=q.data;p:SetAttribute("Cash",d.Cash);p:SetAttribute("Strength",d.Strength);p:SetAttribute("Equipped",d.Equipped);p:SetAttribute("Smashed",d.Smashed);p:SetAttribute("BestCombo",d.Best)
 for i=1,#C.Bricks do p:SetAttribute("Owned"..i,d.Owned[tostring(i)]==true) end; if syncExtended then syncExtended(p) end
end
local function save(p,release)
 local q=profiles[p];if not q or q.ephemeral then return true end
 while saving[p] do task.wait(.1) end
 if profiles[p]~=q then return false end
 saving[p]=true
 local snap=normalize(q.data)
 local ok,out=pcall(function() return store:UpdateAsync("u"..p.UserId,function(old)
  if type(old)~="table" or old.Session~=session then return nil end
  return {Data=snap,Session=not release and session or nil,Lease=not release and os.time()+180 or 0,Version=1}
 end) end)
 saving[p]=nil
 if not ok or not out then warn("BrickSmash save rejected",p.UserId);return false end
 return true
end
local function load(p)
 if not store and not Run:IsStudio() then p:Kick("Data unavailable. Please rejoin.");return end
 local ok,out=pcall(function() return store:UpdateAsync("u"..p.UserId,function(old)
  if type(old)=="table" and old.Session and old.Session~=session and (tonumber(old.Lease) or 0)>os.time() then return nil end
  return {Data=normalize(type(old)=="table" and old.Data or nil),Session=session,Lease=os.time()+180,Version=1}
 end) end)
 if not ok or not out then
  if Run:IsStudio() and not ok then warn("Studio: temporary data only; API unavailable");profiles[p]={data=normalize(),ephemeral=true}
  else p:Kick("Data unavailable. Please rejoin.");return end
 else profiles[p]={data=normalize(out.Data)} end
 if not p.Parent then save(p,true);profiles[p]=nil;return end
 if onLoaded then onLoaded(p) else state(p) end;if p.Parent and p:GetAttribute("BaseName") then p:SetAttribute("Ready",true) end
end
-- load connection moved after initialization
-- initial loads moved after initialization
Players.PlayerRemoving:Connect(function(p) save(p,true);profiles[p]=nil;cooldown[p]=nil;charging[p]=nil;combo[p]=nil;inflight[p]=nil end)
task.spawn(function() while not closing do task.wait(55);for p in pairs(profiles) do task.spawn(function() if not save(p,false) and p.Parent then p:Kick("Saving unavailable. Please rejoin.") end end) end end end)
game:BindToClose(function() closing=true;local n=0;for p in pairs(profiles) do n+=1;task.spawn(function() save(p,true);n-=1 end) end;local t=os.clock();while n>0 and os.clock()-t<25 do task.wait(.1) end end)
-- Static world is authored into the RBXLX; only register gameplay state.
local world=workspace:WaitForChild("StarterNeighborhood")
local rgb=Color3.fromRGB
local spawn=world:FindFirstChild("Start",true)
assert(spawn and spawn:IsA("SpawnLocation"),"Static spawn missing")
local function labelWindow(p,w)
 local g=Instance.new("BillboardGui");g.Size=UDim2.fromOffset(115,34);g.StudsOffset=Vector3.new(0,p.Size.Y/2+.6,0);g.MaxDistance=65;g.Parent=p
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundColor3=rgb(20,35,52);l.BackgroundTransparency=.2;l.TextColor3=rgb(255,255,255);l.TextScaled=true;l.Font=Enum.Font.GothamBold;l.Text=w.HP.." / "..w.Max;l.Parent=g;w.Label=l
end
local function sign(p,text)
 local g=Instance.new("SurfaceGui");g.Face=Enum.NormalId.Front;g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;g.PixelsPerStud=30;g.Parent=p
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=1;l.Text=text;l.TextScaled=true;l.Font=Enum.Font.GothamBold;l.TextColor3=rgb(255,229,125);l.Parent=g
end
local registered=0
for _,p in world:GetDescendants() do
 if not p:IsA("BasePart") then continue end
 local zone,t,id=p.Name:match("^Window_(%d+)_(%d+)_(%d+)$")
 local boss=p.Name:match("^Boss_(%d+)$")
 if zone or boss then
  zone=tonumber(zone or boss);t=tonumber(t) or 3;id=tonumber(id) or 1
  local wcfg=C.Windows[t];local hp,reward,name
  if boss then hp=math.floor(1600*7.5^(zone-1));reward=math.floor(900*7.5^(zone-1));name="BOSS: "..X.BossNames[zone]
  elseif zone==1 then hp=wcfg.HP;reward=wcfg.Reward;name=wcfg.Name
  else hp=math.floor(65*7.5^(zone-1)*(1+id*.05));reward=math.floor(42*7.5^(zone-1)*(1+id*.045));name=C.WindowNames[zone] end
  p.Name=name;p.Material=Enum.Material.Glass;p.Transparency=.34;p.CanCollide=true;p.CanQuery=true
  local w={HP=hp,Max=hp,Reward=reward,Hits={},Pane=p,Alive=true,Zone=zone,BaseColor=p.Color,Boss=boss~=nil}
  windows[p]=w;p:SetAttribute("HP",hp);p:SetAttribute("MaxHP",hp);labelWindow(p,w);registered+=1
 elseif p.Name=="District Sign" then local z=math.floor((p.Position.X-190)/300+.5)+1;sign(p,C.Zones[z]:upper())
 elseif p.Name=="TrainingTarget" then
  local w={HP=100,Max=100,Reward=0,Hits={},Pane=p,Alive=true,Zone=1,BaseColor=p.Color,Training=true,Base=p.Parent}
  windows[p]=w;labelWindow(p,w)
 elseif p.Name=="Training Sign" then sign(p,"THROW A BRICK")
 end
end
assert(registered>=128,"Static windows missing")
print("BrickSmash: static map ready;",registered,"destructible windows")
local function notify(p,msg) fx:FireClient(p,"Notice",msg) end
local MS=game:GetService("MarketplaceService")
local Messaging=game:GetService("MessagingService")

local official={}
local friends={}
local currentZone={}
local bases=world.CentralPlaza.PlayerBases
local ownedBase={}
local function decorateBase(p,b,d)
 local tag=tostring(d.BaseLevel)..":"..tostring(d.BaseTheme)
 if b:GetAttribute("VisualVersion")==tag then return end
 b:SetAttribute("VisualVersion",tag)
 local previous=b:FindFirstChild("Evolution");if previous then previous:Destroy() end
 local model=Instance.new("Model");model.Name="Evolution";model.Parent=b
 local center=b.BaseSpawn.Position-Vector3.new(20,0,0)
 local color=X.Themes[d.BaseTheme]
 local function block(name,offset,size,mat,col)
  local a=Instance.new("Part");a.Name=name;a.Anchored=true;a.CanCollide=false;a.CanTouch=false;a.CanQuery=false;a.Size=size;a.Position=center+offset;a.Material=mat;a.Color=col;a.Parent=model
 end
 for _,a in b:GetChildren() do if a:IsA("BasePart") and (a.Name=="Back Wall" or a.Name=="Side Wall" or a.Name=="Front Column") then a.Color=color end end
 if d.BaseLevel>=2 then
  for _,z in {-32,32} do block("Steel Truss",Vector3.new(0,11,z),Vector3.new(80,1,2),Enum.Material.Metal,color) end
  for _,z in {-27,27} do block("Workshop Machine",Vector3.new(-30,2,z),Vector3.new(5,4,5),Enum.Material.Metal,color) end
 end
 if d.BaseLevel>=3 then
  block("Mezzanine Roof",Vector3.new(0,13,0),Vector3.new(82,1,70),Enum.Material.Marble,color)
  for _,z in {-30,30} do block("Gold Canopy",Vector3.new(40,11,z),Vector3.new(8,1,8),Enum.Material.Metal,Color3.fromRGB(218,179,88)) end
 end
 if d.BaseLevel>=4 then
  for _,z in {-29,29} do block("Energy Rail",Vector3.new(0,9,z),Vector3.new(70,.35,.35),Enum.Material.Neon,color) end
  block("Hologram Tower",Vector3.new(-30,16,0),Vector3.new(4,8,4),Enum.Material.Neon,color)
 end
 if d.BaseLevel>=5 then
  for i=1,6 do local a=i*math.pi/3;block("Cosmic Spire",Vector3.new(math.cos(a)*30,16,math.sin(a)*27),Vector3.new(2,8,2),Enum.Material.Neon,color) end
 end
 local g=b.OwnerSign:FindFirstChildOfClass("BillboardGui")
 if g then g.Owner.Text=p.DisplayName.." | "..X.BaseNames[d.BaseLevel].." | R"..d.Rebirths end
end
local function assignBase(p)
 for _,b in bases:GetChildren() do
  if not b:GetAttribute("OwnerId") then
   b:SetAttribute("OwnerId",p.UserId);ownedBase[p]=b
   p:SetAttribute("BaseName",b.Name)
   local loc=b:FindFirstChild("BaseSpawn")
   loc.Enabled=true;p.RespawnLocation=loc
   local g=b.OwnerSign:FindFirstChildOfClass("BillboardGui")
   if not g then
    g=Instance.new("BillboardGui");g.Size=UDim2.fromOffset(240,50);g.AlwaysOnTop=true;g.MaxDistance=80;g.Parent=b.OwnerSign
    local t=Instance.new("TextLabel");t.Name="Owner";t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=.2;t.BackgroundColor3=rgb(22,38,55);t.TextColor3=rgb(255,255,255);t.TextScaled=true;t.Parent=g
   end
   g.Owner.Text=p.DisplayName.."'s Workshop"
   return true
  end
 end
 return false
end
local function home(p)
 local b=ownedBase[p];local c=p.Character
 if b and c then c:PivotTo(b.BaseSpawn.CFrame+Vector3.new(0,4,0));currentZone[p]=1;p:SetAttribute("CurrentZone",1) end
end
Players.PlayerRemoving:Connect(function(p)
 local b=ownedBase[p]
 if b then b:SetAttribute("OwnerId",nil);b.BaseSpawn.Enabled=false;local g=b.OwnerSign:FindFirstChildOfClass("BillboardGui");if g then g.Owner.Text="AVAILABLE" end end
 if b then local m=b:FindFirstChild("Evolution");if m then m:Destroy() end;b:SetAttribute("VisualVersion",nil);for _,a in b:GetChildren() do if a:IsA("BasePart") and (a.Name=="Back Wall" or a.Name=="Side Wall" or a.Name=="Front Column") then a.Color=rgb(58,82,104) end end end
 ownedBase[p]=nil
end)
for _,b in bases:GetChildren() do b.BaseSpawn.Enabled=false end
local eventStore=getStore(Run:IsStudio() and "BrickSmash_events_dev" or "BrickSmash_events_live")
local event={Name="",Until=0,Mult=1,Id=""}
local eventTopic=Run:IsStudio() and "BrickSmash_event_dev_v2" or "BrickSmash_event_live_v2"
local function applyEvent(e)
 if type(e)~="table" or type(e.Until)~="number" or type(e.Mult)~="number" or type(e.Id)~="string" or type(e.Name)~="string" then return end
 if e.Until>os.time()+600 or e.Mult<1 or e.Mult>1000 then return end
 event=e;workspace:SetAttribute("EventName",e.Until>os.time() and e.Name or "");workspace:SetAttribute("EventUntil",e.Until);workspace:SetAttribute("EventMult",e.Mult)
end
local function pullEvent() if not eventStore then return end;local ok,e=pcall(function() return eventStore:GetAsync("active") end);if ok and e then applyEvent(e) end end
task.spawn(function() if eventStore then pcall(function() Messaging:SubscribeAsync(eventTopic,function() pullEvent() end) end) end;pullEvent();while not closing do task.wait(35);pullEvent();if event.Until<=os.time() then workspace:SetAttribute("EventName","") end end end)
local function mult() return event.Until>os.time() and event.Name~="Double Cash" and event.Name~="Critical Frenzy" and event.Mult or 1 end
local function has(p,key) local q=profiles[p];return q and P.Has(q.data,key,official[p]) or false end
local function slots(p) return has(p,"PetSlot") and 4 or 3 end
local function petBonus(p) return P.PetBonus(profiles[p].data,slots(p)) end
local function refreshPasses(p)
 local o={};official[p]=o
 for key,item in pairs(C.Passes) do if item.Id>0 then local ok,bought=pcall(function() return MS:UserOwnsGamePassAsync(p.UserId,item.Id) end);o[key]=ok and bought or false end end
 if profiles[p] then state(p) end
end
MS.PromptGamePassPurchaseFinished:Connect(function(p,id,bought) if bought then task.spawn(refreshPasses,p) end end)
local function friendCount(p)
 local count=0
 for _,other in Players:GetPlayers() do
  if other~=p then local ok,isFriend=pcall(function() return p:IsFriendsWith(other.UserId) end);if ok and isFriend then count+=1 end end
 end
 if p.Parent then friends[p]=math.min(3,count);p:SetAttribute("FriendBoost",1+friends[p]*.10) end
end
task.spawn(function() while not closing do for _,p in Players:GetPlayers() do task.spawn(friendCount,p) end;task.wait(35) end end)
Players.PlayerRemoving:Connect(function(p) friends[p]=nil end)
local function cashAdd(d,v) d.Cash=math.clamp(d.Cash+math.floor(v),0,1e15) end
local function zoneAt(pos)
 if math.abs(pos.Z)>170 or pos.X< -170 then return nil end
 local z=math.max(1,math.floor((pos.X-170)/300)+1)
 if z>#C.Zones then return nil end
 return z
end
local function teleport(p,z)
 local c=p.Character;if c then c:PivotTo(CFrame.new(205+(z-1)*300,4,0)) end
 currentZone[p]=z;p:SetAttribute("CurrentZone",z)
end
syncExtended=function(p)
 local q=profiles[p];if not q then return end
 local d=q.data;P.SyncPeriod(d);X.ContractSync(d)
 p:SetAttribute("Graphics",d.GraphicMode);p:SetAttribute("Cosmetic",d.Cosmetics)
 for i=1,5 do p:SetAttribute("CosmeticOwned"..i,d.CosmeticOwned[tostring(i)]==true) end
 p:SetAttribute("Gems",d.Gems);p:SetAttribute("BaseLevel",d.BaseLevel);p:SetAttribute("BaseTheme",d.BaseTheme);p:SetAttribute("PassXP",d.PassXP);p:SetAttribute("PassLevel",X.Level(d));p:SetAttribute("VIPLeft",math.max(0,d.VIPDaily+86400-os.time()));p:SetAttribute("TotalDamage",d.TotalDamage)
 for _,k in X.UpgradeKeys do p:SetAttribute("Upgrade"..k,d.Upgrades[k]);p:SetAttribute("Cost"..k,X.UpgradeCost(d,k)) end
 for i in ipairs(X.Contracts) do p:SetAttribute("ContractProgress"..i,X.Progress(d,i));p:SetAttribute("ContractClaim"..i,d.ContractClaims[tostring(i)]==true) end
 for i in ipairs(X.Achievements) do p:SetAttribute("Achievement"..i,d.Achievements[tostring(i)]==true) end
 for i=1,50 do p:SetAttribute("Free"..i,d.PassFree[tostring(i)]==true);p:SetAttribute("Premium"..i,d.PassPremium[tostring(i)]==true) end
 for i=1,#C.Pets do p:SetAttribute("PetLock"..i,d.LockedPets[tostring(i)]==true) end
 if ownedBase[p] then decorateBase(p,ownedBase[p],d) end
 p:SetAttribute("Zone",d.Zone);p:SetAttribute("Rebirths",d.Rebirths);p:SetAttribute("RebirthCost",P.RebirthCost(d));p:SetAttribute("TrainCost",P.TrainCost(d));p:SetAttribute("DailyLeft",math.max(0,d.Daily+86400-os.time()));p:SetAttribute("QuestProgress",math.clamp(d.Smashed-d.QuestBase,0,10));p:SetAttribute("QuestClaim",d.QuestClaim);p:SetAttribute("WeekProgress",math.clamp(d.Smashed-d.WeekBase,0,100));p:SetAttribute("WeekClaim",d.WeekClaim);p:SetAttribute("Played",d.Played);p:SetAttribute("PlayClaim",d.PlayClaim);p:SetAttribute("OfflinePending",d.OfflinePending);p:SetAttribute("Perfect",d.Perfect);p:SetAttribute("Bosses",d.Bosses);p:SetAttribute("Tutorial",d.Tutorial);p:SetAttribute("LowFX",d.Settings.LowFX);p:SetAttribute("Admin",P.IsAdmin(p));p:SetAttribute("PetSlots",slots(p))
 for i=1,#C.Pets do p:SetAttribute("Pet"..i,d.Pets[tostring(i)] or 0);p:SetAttribute("PetEq"..i,table.find(d.PetEquip,i)~=nil) end
 for i=1,#C.Bricks do p:SetAttribute("Mutation"..i,d.Mutations[tostring(i)] or 0) end
 for i=1,#C.Zones do p:SetAttribute("Seen"..i,d.Index[tostring(i)]==true) end
 for k in pairs(C.Passes) do p:SetAttribute("Pass"..k,has(p,k)) end
end
onLoaded=function(p)
 local q=profiles[p];if not q then return end;local d=q.data
 if d.LastSeen>0 then d.OfflinePending=math.min(100000,d.OfflinePending+math.min(3600,math.max(0,os.time()-d.LastSeen))*math.max(1,d.Zone-1)) end
 d.LastSeen=os.time();P.SyncPeriod(d);currentZone[p]=1;p:SetAttribute("CurrentZone",1);task.spawn(refreshPasses,p);task.spawn(friendCount,p)
  if not assignBase(p) then p:Kick("All four bases are occupied. Please join another server.");return end
 local function placeCharacter(char)
  task.spawn(function()
   local root=char:WaitForChild("HumanoidRootPart",10)
   if root and profiles[p] and p.Character==char then home(p) end
  end)
 end
 p.CharacterAdded:Connect(placeCharacter)
 if p.Character then placeCharacter(p.Character) end
 state(p)
end
task.spawn(function()
 while not closing do task.wait(15)
  for p,q in pairs(profiles) do
   local d=q.data;d.Played+=15;d.LastSeen=os.time()
   local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart");if root then local z=zoneAt(root.Position);if not z or z>d.Zone or root.Position.Y< -8 then teleport(p,currentZone[p] or 1) else currentZone[p]=z;p:SetAttribute("CurrentZone",z) end end
   state(p)
  end
 end
end)
Players.PlayerRemoving:Connect(function(p) official[p]=nil;currentZone[p]=nil end)
task.spawn(function()
 while not closing do task.wait(.25)
  for p,q in pairs(profiles) do
   local r=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
   if r and ownedBase[p] then
    local z=zoneAt(r.Position)
    if not z or z>q.data.Zone or r.Position.Y< -8 then
     if r.Position.X<170 then home(p) else teleport(p,math.clamp(currentZone[p] or 1,1,q.data.Zone)) end
    else currentZone[p]=z;p:SetAttribute("CurrentZone",z) end
   end
  end
 end
end)
local function admin(p,arg)
 if not P.IsAdmin(p) or type(arg)~="table" or type(arg.Cmd)~="string" then return end
 local cmd=arg.Cmd
 if cmd=="Event" or cmd=="Stop" then
  local index=int(arg.Event,1,#C.EventNames,1);local duration=int(arg.Duration,10,600,60);local multiplier=int(arg.Mult,1,1000,2)
  if multiplier>25 and arg.Confirm~="CONFIRM" then notify(p,"Confirm extreme multiplier first");return end
  local e={Name=cmd=="Stop" and "" or C.EventNames[index],Until=cmd=="Stop" and 0 or os.time()+duration,Mult=cmd=="Stop" and 1 or multiplier,Id=Http:GenerateGUID(false)}
  local ok=pcall(function() eventStore:UpdateAsync("active",function() return e end) end)
  if ok or Run:IsStudio() then applyEvent(e);if ok then pcall(function() Messaging:PublishAsync(eventTopic,e.Id) end) end;notify(p,"Event updated") else notify(p,"Global event unavailable") end
  return
 end
 local id=int(arg.UserId,1,9007199254740991,0);if id==0 then return end
 local key=arg.Key;local amount=int(arg.Amount,0,1000000000,0)
 local function edit(d)
  if cmd=="Cash" then cashAdd(d,amount)
  elseif cmd=="Strength" then d.Strength=math.min(100000,d.Strength+amount)
  elseif cmd=="Brick" and C.Bricks[amount] then d.Owned[tostring(amount)]=true;d.Zone=math.max(d.Zone,C.Bricks[amount].Zone)
  elseif cmd=="Pet" and C.Pets[amount] then local k=tostring(amount);d.Pets[k]=math.min(999,(d.Pets[k] or 0)+1)
  elseif (cmd=="Grant" or cmd=="Revoke") and type(key)=="string" and C.Passes[key] then if cmd=="Revoke" then d.Entitlements[key]=nil else d.Entitlements[key]=amount==0 and true or os.time()+math.min(amount,31536000) end
  else return false end
  return true
 end
 local target=Players:GetPlayerByUserId(id);local q=target and profiles[target]
 if q then if edit(q.data) then state(target);task.spawn(save,target,false);notify(p,"Administrative grant applied");warn("Admin",p.UserId,cmd,id,amount,key) end
 else
  local ok,out=pcall(function() return store:UpdateAsync("u"..id,function(old)
   if type(old)=="table" and old.Session and (old.Lease or 0)>os.time() then return nil end
   local d=normalize(type(old)=="table" and old.Data or nil);if not edit(d) then return nil end
   return {Data=d,Version=2,Lease=0}
  end) end);notify(p,ok and out and "Offline grant saved" or "Offline grant unavailable / active elsewhere");if ok and out then warn("Offline admin",p.UserId,cmd,id,amount,key) end
 end
end
local function progression(p,action,arg)
 local q=profiles[p];local d=q.data
 if action=="Graphics" then
  if type(arg)=="number" and X.GraphicModes[arg] then d.GraphicMode=arg;d.Settings.LowFX=arg==1;state(p) end
 elseif action=="Cosmetic" then
  if type(arg)=="number" and X.Themes[arg] then local k=tostring(arg);local cost=arg*25
   if not d.CosmeticOwned[k] then if d.Gems<cost then return true end;d.Gems-=cost;d.CosmeticOwned[k]=true end
   d.Cosmetics=arg;state(p)
  end
 elseif action=="Code" then
  if type(arg)~="string" or #arg>40 then return true end
  local code=string.upper(arg);local reward=X.Codes[code]
  if reward and not d.Codes[code] then d.Codes[code]=true;cashAdd(d,reward.Cash or 0);d.Gems=math.min(1e12,d.Gems+(reward.Gems or 0));state(p);notify(p,"Code redeemed") else notify(p,"Invalid or already redeemed code") end
 elseif action=="PassAll" then
  local totalCash,totalGems=0,0
  for i=1,X.Level(d) do
   local k=tostring(i)
   if not d.PassFree[k] then d.PassFree[k]=true;local c,g=X.PassReward(i,false);totalCash+=c;totalGems+=g end
   if has(p,"WindowPass") and not d.PassPremium[k] then d.PassPremium[k]=true;local c,g=X.PassReward(i,true);totalCash+=c;totalGems+=g end
  end
  cashAdd(d,totalCash);d.Gems=math.min(1e12,d.Gems+totalGems);state(p)
 elseif action=="BaseUpgrade" then
  local nextLevel=d.BaseLevel+1;local cost=X.BaseCosts[nextLevel]
  if cost and d.Cash>=cost then d.Cash-=cost;d.BaseLevel=nextLevel;state(p);notify(p,"Workshop upgraded!") end
 elseif action=="BaseTheme" then
  if type(arg)=="number" and arg%1==0 and X.Themes[arg] then d.BaseTheme=arg;state(p) end
 elseif action=="Upgrade" then
  if type(arg)=="string" and d.Upgrades[arg] and d.Upgrades[arg]<20 then local cost=X.UpgradeCost(d,arg);if d.Cash>=cost then d.Cash-=cost;d.Upgrades[arg]+=1;state(p) end end
 elseif action=="Contract" then
  X.ContractSync(d);local c=type(arg)=="number" and X.Contracts[arg];local k=tostring(arg)
  if c and not d.ContractClaims[k] and X.Progress(d,arg)>=c.Goal then d.ContractClaims[k]=true;cashAdd(d,c.Cash);d.Gems=math.min(1e12,d.Gems+c.Gems);d.PassXP=math.min(5000,d.PassXP+100);state(p) end
 elseif action=="Achievement" then
  local c=type(arg)=="number" and X.Achievements[arg];local k=tostring(arg)
  if c and not d.Achievements[k] and (d[c.Key] or 0)>=c.Goal then d.Achievements[k]=true;d.Gems=math.min(1e12,d.Gems+c.Gems);state(p) end
 elseif action=="PassClaim" then
  if type(arg)~="table" or type(arg.Level)~="number" or arg.Level%1~=0 or arg.Level<1 or arg.Level>X.Level(d) or type(arg.Premium)~="boolean" then return true end
  if arg.Premium and not has(p,"WindowPass") then return true end
  local claims=arg.Premium and d.PassPremium or d.PassFree;local k=tostring(arg.Level)
  if not claims[k] then claims[k]=true;local cash,gems=X.PassReward(arg.Level,arg.Premium);cashAdd(d,cash);d.Gems=math.min(1e12,d.Gems+gems);state(p) end
 elseif action=="VIPDaily" then
  if has(p,"VIP") and os.time()-d.VIPDaily>=86400 then d.VIPDaily=os.time();cashAdd(d,1000*d.Zone);d.Gems=math.min(1e12,d.Gems+10);state(p) end
 elseif action=="PetLock" then
  if type(arg)=="number" and C.Pets[arg] and d.Pets[tostring(arg)] then local k=tostring(arg);d.LockedPets[k]=not d.LockedPets[k] or nil;state(p) end
 elseif action=="PetDelete" then
  if type(arg)=="table" and arg.Confirm=="DELETE" and type(arg.Id)=="number" and C.Pets[arg.Id] then local k=tostring(arg.Id);local n=d.Pets[k];if n and not d.LockedPets[k] then d.Pets[k]=n>1 and n-1 or nil;if not d.Pets[k] then local i=table.find(d.PetEquip,arg.Id);if i then table.remove(d.PetEquip,i) end end;state(p) end end
 elseif action=="Home" then home(p)
 elseif action=="Zone" then
  if type(arg)~="number" or arg%1~=0 or not C.Zones[arg] then return true end
  if arg>d.Zone then if arg~=d.Zone+1 or d.Cash<C.ZoneCost[arg] then notify(p,"Unlock previous zone / need more cash");return true end;d.Cash-=C.ZoneCost[arg];d.Zone=arg;d.Tutorial=math.max(d.Tutorial,6) end
  teleport(p,arg);state(p)
 elseif action=="Egg" then
  local z=d.Zone;local cost=math.max(250,math.floor(C.ZoneCost[z]*.12));if d.Cash<cost then notify(p,"Not enough cash");return true end
  local roll=math.random();local id=(z-1)*3+(roll<.65 and 1 or roll<.95 and 2 or 3);local k=tostring(id);if (d.Pets[k] or 0)>=999 then return true end;d.Cash-=cost;d.Pets[k]=(d.Pets[k] or 0)+1;notify(p,"HATCHED: "..C.Pets[id]);state(p);fx:FireAllClients("Pose",p.UserId,"Hatch")
 elseif action=="PetEquip" then
  if type(arg)=="number" and C.Pets[arg] and d.Pets[tostring(arg)] then local i=table.find(d.PetEquip,arg);if i then table.remove(d.PetEquip,i) elseif #d.PetEquip<slots(p) then table.insert(d.PetEquip,arg) end;state(p) end
 elseif action=="PetBest" then
  table.clear(d.PetEquip);for i=#C.Pets,1,-1 do if d.Pets[tostring(i)] then table.insert(d.PetEquip,i);if #d.PetEquip>=slots(p) then break end end end;state(p)
 elseif action=="Mutate" then
  local cost=math.max(500,math.floor(C.Bricks[d.Equipped].Cost*.35));if d.Cash<cost then notify(p,"Not enough cash");return true end
  d.Cash-=cost;d.Mutations[tostring(d.Equipped)]=math.random(1,#C.Mutations);notify(p,"MUTATION: "..C.Mutations[d.Mutations[tostring(d.Equipped)]]);state(p)
 elseif action=="Rebirth" then
  if arg~="CONFIRM" or d.Cash<P.RebirthCost(d) or d.Rebirths>=10000 then return true end
  d.Rebirths+=1;d.Cash=0;d.Strength=0;d.Zone=1;d.Owned={["1"]=true};d.Equipped=1;d.Mutations={};for _,k in X.UpgradeKeys do d.Upgrades[k]=0 end;home(p);state(p);notify(p,"REBIRTH COMPLETE!");fx:FireAllClients("Pose",p.UserId,"Rebirth")
 elseif action=="Daily" then
  if os.time()-d.Daily>=86400 then d.Daily=os.time();cashAdd(d,250*d.Zone);state(p);notify(p,"Daily reward claimed") end
 elseif action=="Quest" then
  P.SyncPeriod(d);if d.QuestClaim==0 and d.Smashed-d.QuestBase>=10 then d.QuestClaim=1;cashAdd(d,350*d.Zone);state(p);notify(p,"Daily quest completed!") end
 elseif action=="Weekly" then
  P.SyncPeriod(d);if d.WeekClaim==0 and d.Smashed-d.WeekBase>=100 then d.WeekClaim=1;cashAdd(d,2500*d.Zone);state(p) end
 elseif action=="Playtime" then
  local tier=math.floor(d.Played/600);if tier>d.PlayClaim then d.PlayClaim+=1;cashAdd(d,200*d.Zone);state(p) end
 elseif action=="Offline" then
  if d.OfflinePending>0 then cashAdd(d,d.OfflinePending);d.OfflinePending=0;state(p) end
 elseif action=="TutorialSkip" then d.Tutorial=7;state(p)
 elseif action=="LowFX" then d.Settings.LowFX=arg==true;state(p)
 elseif action=="Admin" then admin(p,arg)
 else return false end
 return true
end
local function prompt(part,caption,action,callback)
 local pr=Instance.new("ProximityPrompt");pr.ObjectText=caption;pr.ActionText=action;pr.MaxActivationDistance=10;pr.RequiresLineOfSight=false;pr.Parent=part
 pr.Triggered:Connect(function(p)
  local r=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
  if profiles[p] and not saving[p] and ownedBase[p] and r and (r.Position-part.Position).Magnitude<=14 then callback(p) end
 end)
end
for _,part in world:GetDescendants() do
 if not part:IsA("BasePart") then continue end
 local z=tonumber(part.Name:match("^Gate_(%d+)$"))
 local shop=part.Name:match("^Shop_(%a+)$")
 if part.Name=="VIPTerminal" then prompt(part,"VIP Daily Reward","Claim",function(p) if not has(p,"VIP") then notify(p,"VIP Block requires the VIP pass") else progression(p,"VIPDaily") end end)
 elseif z then prompt(part,C.Zones[z],"Unlock",function(p) progression(p,"Zone",z) end)
 elseif shop then
  prompt(part,shop,"Open",function(p) fx:FireClient(p,"OpenMenu",shop) end)
  local board=part.Parent:FindFirstChild("ShopSign")
  if board then local g=Instance.new("BillboardGui");g.Size=UDim2.fromOffset(180,42);g.MaxDistance=85;g.AlwaysOnTop=true;g.Parent=board;local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.Text=shop:upper();l.TextColor3=rgb(255,255,255);l.BackgroundColor3=rgb(22,38,55);l.TextScaled=true;l.Parent=g end
 elseif part.Name=="DailyReward" or part.Name=="InsuranceTerminal" or part.Name=="BrickDisplay" or part.Name=="PetStation" or part.Name=="UpgradeStation" or part.Name=="StatsStation" then
  local n=part.Name;local b=part.Parent
  prompt(part,n,"Use",function(p)
   if ownedBase[p]~=b then return end
   if n=="DailyReward" then progression(p,"Daily")
   else fx:FireClient(p,"OpenMenu",({InsuranceTerminal="Contracts",BrickDisplay="Bricks",PetStation="Pets",UpgradeStation="Upgrades",StatsStation="Stats"})[n]) end
  end)
 end
end
MS.ProcessReceipt=function(receipt)
 local p=Players:GetPlayerByUserId(receipt.PlayerId);local q=p and profiles[p];if not q or q.ephemeral then return Enum.ProductPurchaseDecision.NotProcessedYet end
 local item;for _,v in pairs(C.Products) do if v.Id>0 and v.Id==receipt.ProductId then item=v;break end end
 if not item then return Enum.ProductPurchaseDecision.NotProcessedYet end
 local key=tostring(receipt.PurchaseId);if q.data.Receipts[key] then return Enum.ProductPurchaseDecision.PurchaseGranted end
 while saving[p] do task.wait(.1) end
 if profiles[p]~=q or not p.Parent then return Enum.ProductPurchaseDecision.NotProcessedYet end
 if q.data.Receipts[key] then return Enum.ProductPurchaseDecision.PurchaseGranted end
 saving[p]=true;local snap=normalize(q.data);snap.Receipts[key]=true;cashAdd(snap,item.Cash)
 local ok,out=pcall(function() return store:UpdateAsync("u"..p.UserId,function(old)
  if type(old)~="table" or old.Session~=session then return nil end
  return {Data=snap,Session=session,Lease=os.time()+180,Version=2}
 end) end)
 if ok and out then if not q.data.Receipts[key] then cashAdd(q.data,item.Cash);q.data.Receipts[key]=true end;state(p) end
 saving[p]=nil
 return ok and out and Enum.ProductPurchaseDecision.PurchaseGranted or Enum.ProductPurchaseDecision.NotProcessedYet
end

local function hit(p,w,damage,quality)
 if not w.Alive or saving[p] then return end
 local q=profiles[p];if not q then return end
 if w.Training then
  if ownedBase[p]~=w.Base then return end
  fx:FireClient(p,"Impact",w.Pane.Position,damage,quality,false);w.Label.Text="DMG "..damage;return
 end
 if w.Zone>q.data.Zone then return end; X.ContractSync(q.data);if quality=="CRITICAL" then q.data.Criticals+=1 end;local dealt=math.min(w.HP,damage);w.HP-=dealt;w.Hits[p.UserId]=(w.Hits[p.UserId] or 0)+dealt;q.data.TotalDamage+=dealt;q.data.Index[tostring(w.Zone)]=true;q.data.Tutorial=math.max(q.data.Tutorial,1);if quality=="PERFECT" then q.data.Perfect+=1 end
 if w.HP<=0 then local c=combo[p] or {n=0,t=0};c.n=os.clock()-c.t<=8 and c.n+1 or 1;c.t=os.clock();combo[p]=c;q.data.Best=math.max(q.data.Best,c.n);p:SetAttribute("Combo",c.n) end
 w.Pane:SetAttribute("HP",w.HP);w.Label.Text=w.HP.." / "..w.Max;w.Pane.Color=w.BaseColor:Lerp(rgb(230,240,255),1-w.HP/w.Max)
 fx:FireAllClients("Impact",w.Pane.Position,dealt,quality,w.HP<=0)
 if w.HP<=0 then
  w.Alive=false;w.Pane.Transparency=1;w.Pane.CanCollide=false;w.Pane.CanQuery=false;w.Label.Visible=false
  for _,other in Players:GetPlayers() do
   local amount=w.Hits[other.UserId];local o=profiles[other]
   if amount and o then
    local cc=combo[other];local mult=X.Combo(cc and cc.n or 0)*(1+o.data.Upgrades.CashMultiplier*.08)*(1+(friends[other] or 0)*.10)
    local reward=math.max(1,math.floor(w.Reward*amount/w.Max*mult*(1+o.data.Rebirths*.15+petBonus(other))*(has(other,"Insurance") and 2 or 1)*(has(other,"VIP") and 1.15 or 1)*((event.Until>os.time() and event.Name~="Critical Frenzy" and event.Name~="Mega Brick") and event.Mult or 1)));cashAdd(o.data,reward);if other==p then o.data.Smashed+=1;o.data.PassXP=math.min(5000,o.data.PassXP+10);o.data.Tutorial=math.max(o.data.Tutorial,2) end;if w.Boss then o.data.Bosses+=1;o.data.Gems=math.min(1e12,o.data.Gems+5*w.Zone);o.data.PassXP=math.min(5000,o.data.PassXP+50);fx:FireAllClients("Pose",other.UserId,"Victory") end;state(other);notify(other,"WINDOW DESTROYED!  +$"..reward.." INSURANCE")
   end
  end
  task.delay(w.Boss and 35 or 5,function() w.HP=w.Max;w.Hits={};w.Alive=true;w.Pane.CanCollide=true;w.Pane.CanQuery=true;w.Pane.Transparency=.34;w.Pane.Color=w.BaseColor;w.Pane:SetAttribute("HP",w.Max);w.Label.Text=w.Max.." / "..w.Max;w.Label.Visible=true end)
 end
 state(p)
end
local function validVec(v) return typeof(v)=="Vector3" and v.X==v.X and v.Y==v.Y and v.Z==v.Z and math.abs(v.X)<100000 and math.abs(v.Y)<100000 and math.abs(v.Z)<100000 end
local limits={}
remote.OnServerEvent:Connect(function(p,action,arg)
 local q=profiles[p];if not q or closing or type(action)~="string" then return end
 local now=os.clock();local rate=limits[p] or {t=now,n=0};if now-rate.t>=1 then rate={t=now,n=0} end;rate.n+=1;limits[p]=rate;if rate.n>12 then return end
 local d=q.data
 if saving[p] and action~="Cancel" then return end;if inflight[p] and (action=="Rebirth" or action=="Zone" or action=="Home" or action=="Buy") then return end; if progression(p,action,arg) then return end
 if action=="Buy" then
  if type(arg)~="number" or arg%1~=0 or not C.Bricks[arg] then return end
  local key=tostring(arg);local item=C.Bricks[arg];if item.Zone>d.Zone then notify(p,"Zone locked");return end;if not d.Owned[key] then if d.Cash<item.Cost then notify(p,"Not enough Insurance Cash");return end;d.Cash-=item.Cost;d.Owned[key]=true;d.Tutorial=math.max(d.Tutorial,3) end;d.Equipped=arg;state(p);notify(p,item.Name.." equipped")
 elseif action=="Train" then
  local cost=50+d.Strength*25;if d.Cash>=cost and d.Strength<100000 then d.Cash-=cost;d.Strength=math.min(100000,d.Strength+(has(p,"Strength") and 2 or 1));d.Tutorial=math.max(d.Tutorial,4);state(p);notify(p,"Strength +1");fx:FireAllClients("Pose",p.UserId,"Train") else notify(p,"Training unavailable / insufficient cash") end
 elseif action=="Begin" then
  if not inflight[p] and now-(cooldown[p] or -100)>=math.max(.22,C.Cooldown/(1+d.Upgrades.ReloadSpeed*.08)) and not charging[p] then charging[p]=now;fx:FireAllClients("Pose",p.UserId,"Aim") end
 elseif action=="Cancel" then charging[p]=nil;fx:FireAllClients("Pose",p.UserId,"Hold")
 elseif action=="Throw" then
  local start=charging[p];charging[p]=nil; if start and now-start>8 then return end
  if not start or inflight[p] or now-(cooldown[p] or -100)<math.max(.22,C.Cooldown/(1+d.Upgrades.ReloadSpeed*.08)) or not validVec(arg) then return end
  local char=p.Character;local root=char and char:FindFirstChild("HumanoidRootPart");local hum=char and char:FindFirstChildOfClass("Humanoid");if not root or not hum or hum.Health<=0 then return end
  local z=zoneAt(root.Position);if not z or z>d.Zone then return end;local origin=root.Position+Vector3.new(0,1.5,0);local delta=arg-origin;if delta.Magnitude<1 then return end
  local dir=delta.Unit;local item=C.Bricks[d.Equipped];local power=math.clamp((now-start)/C.ChargeTime,.20,1)
  local quality=power>=.98 and "PERFECT" or power>=.78 and "GREAT" or power>=.45 and "GOOD" or "WEAK"
  local crit=math.random()<math.min(.65,item.Crit+d.Upgrades.CriticalChance*.015+(event.Until>os.time() and event.Name=="Critical Frenzy" and .25 or 0));if crit then quality="CRITICAL" end
  local damage=math.max(1,math.floor((item.Damage+d.Strength*3)*(.6+.65*power)*(crit and (1.5+d.Upgrades.CriticalDamage*.08) or 1)*(1+d.Upgrades.Damage*.10)*(1+petBonus(p)+d.Rebirths*.10)*(d.Mutations[tostring(d.Equipped)] and 1.12 or 1)*mult()))
  local vel=dir*item.Speed*(.65+.35*power)*(1+d.Upgrades.ThrowSpeed*.025)+Vector3.new(0,3,0)
  cooldown[p]=now;inflight[p]=true;fx:FireAllClients("Pose",p.UserId,item.Tier>=4 and "Heavy" or quality=="PERFECT" and "Perfect" or "Throw");task.wait(.13);if not profiles[p] or closing then inflight[p]=nil;return end;fx:FireAllClients("Throw",origin,vel,d.Equipped,p.UserId)
  task.spawn(function()
   local pos=origin;local distance=0;local elapsed=0;local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={world}
   local landed=false
   while elapsed<2 and distance<C.MaxRange and profiles[p] and not closing do
    local dt=math.min(Run.Heartbeat:Wait(),.1);elapsed+=dt;local nextPos=pos+vel*dt-Vector3.new(0,C.Gravity*dt*dt/2,0);local seg=nextPos-pos;local left=C.MaxRange-distance;if seg.Magnitude>left then seg=seg.Unit*left end
    local result=workspace:Raycast(pos,seg,params);if result then local w=windows[result.Instance];if w and w.Alive and w.Zone==z and q.data.Zone>=z then hit(p,w,damage,quality);landed=true
     if not w.Training and not w.Boss and d.Upgrades.ImpactRadius>0 then
      local radius=2+d.Upgrades.ImpactRadius*.45;local count=0
      for _,other in pairs(windows) do
       if other~=w and not other.Boss and not other.Training and other.Alive and other.Zone==z and (other.Pane.Position-w.Pane.Position).Magnitude<=radius then hit(p,other,math.floor(damage*.35),quality);count+=1;if count>=4 then break end end
      end
     end end;break end
    distance+=seg.Magnitude;pos=nextPos;vel-=Vector3.new(0,C.Gravity*dt,0)
   end
   if not landed and p.Parent then combo[p]=nil;p:SetAttribute("Combo",0) end
   inflight[p]=nil;fx:FireAllClients("Stop",p.UserId)
  end)
 end
end)
Players.PlayerRemoving:Connect(function(p) limits[p]=nil end)
task.spawn(function() while not closing do task.wait(.5);for p,c in pairs(combo) do if os.clock()-c.t>8 then combo[p]=nil;if p.Parent then p:SetAttribute("Combo",0) end end end;for p,t in pairs(charging) do if os.clock()-t>8 then charging[p]=nil;if p.Parent then fx:FireAllClients("Pose",p.UserId,"Hold") end end end end end)

-- Automatic, non-overlapping local rotation; manual global events take precedence.
task.spawn(function()
 local nextEvent=os.time()+300;local seq=0
 while not closing do task.wait(1);workspace:SetAttribute("NextEvent",nextEvent)
  if os.time()>=nextEvent and event.Until<=os.time() then
   seq=seq%3+1;applyEvent({Name=({"Double Cash","Critical Frenzy","Mega Brick"})[seq],Until=os.time()+60,Mult=2,Id=Http:GenerateGUID(false)});nextEvent=os.time()+300
  end
 end
end)
-- Boss attacks use server-generated telegraphs, only damage players inside the indicated radius.
task.spawn(function()
 while not closing do
  task.wait(8)
  for _,w in pairs(windows) do
   if w.Boss and w.Alive and w.HP<w.Max then
    local center=w.Pane.Position;local radius=w.HP/w.Max<.5 and 13 or 9
    local targets={}
    for p,q in pairs(profiles) do
     local r=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
     if r and q.data.Zone>=w.Zone and (r.Position-center).Magnitude<55 then table.insert(targets,p) end
    end
    if #targets>0 then
     local target=targets[math.random(1,#targets)];local r=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
     if r then
      local pos=Vector3.new(r.Position.X,.35,r.Position.Z)
      fx:FireAllClients("BossWarning",pos,radius,1.5)
      task.delay(1.5,function()
       if not w.Alive then return end
       fx:FireAllClients("BossImpact",pos,radius)
       for _,p in targets do local char=p.Character;local root=char and char:FindFirstChild("HumanoidRootPart");local h=char and char:FindFirstChildOfClass("Humanoid");if root and h and (Vector3.new(root.Position.X,0,root.Position.Z)-Vector3.new(pos.X,0,pos.Z)).Magnitude<=radius then h:TakeDamage(w.HP/w.Max<.5 and 25 or 15) end end
      end)
     end
    end
   end
  end
 end
end)
Players.PlayerAdded:Connect(load)
for _,p in Players:GetPlayers() do task.spawn(load,p) end
