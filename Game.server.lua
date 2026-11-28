local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local DS=game:GetService("DataStoreService")
local Http=game:GetService("HttpService")
local C=require(RS:WaitForChild("Config"))
local remote=Instance.new("RemoteEvent");remote.Name="BrickAction";remote.Parent=RS
local fx=Instance.new("RemoteEvent");fx.Name="BrickFX";fx.Parent=RS
local store=DS:GetDataStore(Run:IsStudio() and "BrickSmash_dev_v1" or "BrickSmash_live_v1")
local session=Http:GenerateGUID(false)
local profiles, windows, cooldown, charging, combo, inflight, saving={},{},{},{},{},{},{}
local closing=false
local P=require(RS:WaitForChild("Progression"))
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
 local ok,out=pcall(function() return store:UpdateAsync("u"..p.UserId,function(old)
  if type(old)=="table" and old.Session and old.Session~=session and (tonumber(old.Lease) or 0)>os.time() then return nil end
  return {Data=normalize(type(old)=="table" and old.Data or nil),Session=session,Lease=os.time()+180,Version=1}
 end) end)
 if not ok or not out then
  if Run:IsStudio() and not ok then warn("Studio: temporary data only; API unavailable");profiles[p]={data=normalize(),ephemeral=true}
  else p:Kick("Data unavailable. Please rejoin.");return end
 else profiles[p]={data=normalize(out.Data)} end
 if not p.Parent then save(p,true);profiles[p]=nil;return end
 if onLoaded then onLoaded(p) else state(p) end;p:SetAttribute("Ready",true)
end
-- load connection moved after initialization
-- initial loads moved after initialization
Players.PlayerRemoving:Connect(function(p) save(p,true);profiles[p]=nil;cooldown[p]=nil;charging[p]=nil;combo[p]=nil;inflight[p]=nil end)
task.spawn(function() while not closing do task.wait(55);for p in pairs(profiles) do task.spawn(function() if not save(p,false) and p.Parent then p:Kick("Saving unavailable. Please rejoin.") end end) end end end)
game:BindToClose(function() closing=true;local n=0;for p in pairs(profiles) do n+=1;task.spawn(function() save(p,true);n-=1 end) end;local t=os.clock();while n>0 and os.clock()-t<25 do task.wait(.1) end end)
local world=Instance.new("Folder");world.Name="StarterNeighborhood";world.Parent=workspace
local function part(name,sz,cf,col,mat,parent)
 local p=Instance.new("Part");p.Name=name;p.Size=sz;p.CFrame=cf;p.Color=col;p.Material=mat or Enum.Material.SmoothPlastic;p.Anchored=true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent or world;return p
end
local function b(n,x,y,z,sx,sy,sz,col,m,parent) return part(n,Vector3.new(sx,sy,sz),CFrame.new(x,y,z),col,m,parent) end
local rgb=Color3.fromRGB
b("Grass",0,-.5,0,170,1,160,rgb(104,180,105),Enum.Material.Grass)
b("Road",0,.05,0,23,.2,145,rgb(54,62,72),Enum.Material.Asphalt)
for i=-6,6 do b("Lane",0,.17,i*10, .45,.03,4,rgb(255,213,102)) end
for _,x in {-15,15} do b("Sidewalk",x,.3,0,6,.6,145,rgb(198,204,210),Enum.Material.Concrete) end
local function sign(txt,pos,sz)
 local p=part("Sign",sz,CFrame.new(pos),rgb(25,42,65));local g=Instance.new("SurfaceGui");g.Face=Enum.NormalId.Front;g.PixelsPerStud=40;g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;g.Parent=p
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=1;l.Text=txt;l.TextScaled=true;l.Font=Enum.Font.GothamBold;l.TextColor3=rgb(255,229,125);l.Parent=g
end
sign("BRICK SMASH  /  STARTER DISTRICT",Vector3.new(0,9,60),Vector3.new(23,3,.5))
local spawn=Instance.new("SpawnLocation");spawn.Name="Start";spawn.Size=Vector3.new(7,.4,7);spawn.Position=Vector3.new(0,.6,49);spawn.Anchored=true;spawn.Neutral=true;spawn.Color=rgb(80,207,165);spawn.Parent=world
local function pane(x,z,y,t,parent)
 local w=C.Windows[t]
 local p=b(w.Name,x,y,z,5,5,.32,w.Color or rgb(116,218,244),Enum.Material.Glass,parent);p.Transparency=.34
 local h={HP=w.HP,Max=w.HP,Reward=w.Reward,Hits={},Pane=p,Alive=true,Zone=1,BaseColor=w.Color or rgb(116,218,244)};windows[p]=h;p:SetAttribute("HP",h.HP);p:SetAttribute("MaxHP",h.Max)
 local g=Instance.new("BillboardGui");g.Size=UDim2.fromOffset(115,34);g.StudsOffset=Vector3.new(0,3.1,0);g.MaxDistance=65;g.Parent=p
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundColor3=rgb(20,35,52);l.BackgroundTransparency=.2;l.TextColor3=rgb(255,255,255);l.TextScaled=true;l.Font=Enum.Font.GothamBold;l.Text=w.HP.." / "..w.HP;l.Parent=g;h.Label=l
 return p
end
local wallColors={rgb(247,222,170),rgb(167,213,225),rgb(234,184,164),rgb(191,203,174)}
for i=1,8 do
 local x=i<=4 and -39 or 39;local z=-55+((i-1)%4)*29;local m=Instance.new("Model");m.Name="ChallengeHouse"..i;m.Parent=world
 local wall=wallColors[(i-1)%4+1];local trim=rgb(246,245,232);local front=z+8
 b("Foundation",x,.55,z,23,1.1,18,rgb(133,142,147),nil,m)
 b("Back",x,5,z-8,22,9,1,wall,nil,m)
 b("Left",x-10.5,5,z,1,9,16,wall,nil,m);b("Right",x+10.5,5,z,1,9,16,wall,nil,m)
 b("Front lower",x,1.4,front,22,1.8,1,wall,nil,m);b("Front upper",x,8.1,front,22,3,1,wall,nil,m)
 for _,dx in {-9,0,9} do b("Front pillar",x+dx,5,front,4,6,1,wall,nil,m) end
 for _,dx in {-4.5,4.5} do
  local wx=x+dx;pane(wx,front+.05,4.65,((i-1)*2+(dx>0 and 1 or 0))%#C.Windows+1,m)
  for _,dy in {-2.75,2.75} do b("Window trim",wx,4.65+dy,front+.25,5.7,.35,.65,trim,nil,m) end
  for _,dd in {-2.75,2.75} do b("Window trim",wx+dd,4.65,front+.25,.35,5.7,.65,trim,nil,m) end
 end
 for _,side in {-1,1} do local roof=part("Roof",Vector3.new(13,.7,20),CFrame.new(x+side*5.5,11,z)*CFrame.Angles(0,0,math.rad(-side*19)),rgb(63,83,107),Enum.Material.Slate,m) end
 b("Porch",x,.3,front+3,22,.6,6,rgb(173,174,175),nil,m)
 for _,dx in {-8,8} do b("Planter",x+dx,.55,front+5,2,1,2,rgb(160,105,73),nil,m);local leaf=b("Shrub",x+dx,1.6,front+5,2.2,2,2.2,rgb(67,143,82),Enum.Material.Grass,m);leaf.Shape=Enum.PartType.Ball end
end
for _,x in {-19,19} do for z=-65,65,26 do
 b("Lamp post",x,4,z,.42,8,.42,rgb(65,76,88),Enum.Material.Metal)
 b("Lamp",x,8,z,1.4,.5,1.4,rgb(255,233,168),Enum.Material.Neon)
 b("Tree trunk",x+math.sign(x)*5,2,z+9,.9,4,.9,rgb(113,79,50),Enum.Material.Wood)
 local leaf=b("Tree crown",x+math.sign(x)*5,5,z+9,5,5,5,rgb(59,149,79),Enum.Material.Grass);leaf.Shape=Enum.PartType.Ball
end end
local function decorateZone(z)
 local offset=(z-1)*250;local zoneColor=C.ZoneColors[z];local dark=zoneColor:Lerp(rgb(16,20,34),.50);local light=zoneColor:Lerp(rgb(255,255,255),.38)
 local m=Instance.new("Model");m.Name=C.Zones[z];m.Parent=world
 local function at(n,x,y,zz,sx,sy,sz,col,mat) return b(n,offset+x,y,zz,sx,sy,sz,col,mat,m) end
 at("Terrain",0,-.5,0,170,1,160,zoneColor,z==5 and Enum.Material.Snow or Enum.Material.Concrete)
 at("Central avenue",0,.12,0,23,.24,145,dark,Enum.Material.Asphalt)
 for i=-6,6 do at("Lane",0,.25,i*10,.45,.03,4,light,Enum.Material.SmoothPlastic) end
 for _,x in {-15,15} do at("Sidewalk",x,.3,0,6,.6,145,light,Enum.Material.Concrete) end
 sign(C.Zones[z]:upper(),Vector3.new(offset,9,60),Vector3.new(23,3,.5))
 for i=1,8 do
  local x=i<=4 and -39 or 39;local zz=-55+((i-1)%4)*29;local front=zz+8
  local h=z==2 and (15+i%3*5) or z==3 and 12 or z==4 and 13 or z==7 and (19+i%3*5) or z==9 and 14 or 11
  local facade=zoneColor:Lerp(i%2==0 and light or dark,.33)
  at("Foundation",x,.55,zz,23,1.1,18,dark,Enum.Material.Concrete)
  at("Back",x,h/2,zz-8,22,h,1,facade);at("Left",x-10.5,h/2,zz,1,h,16,facade);at("Right",x+10.5,h/2,zz,1,h,16,facade)
  at("Facade lower",x,1.4,front,22,1.8,1,facade);at("Facade upper",x,(h+7)/2,front,22,h-7,1,facade)
  for _,dx in {-9,0,9} do at("Columns",x+dx,5,front,4,6,1,dark,Enum.Material.Metal) end
  for _,dx in {-4.5,4.5} do
   local panePart=pane(offset+x+dx,front+.10,4.65,1,m);local w=windows[panePart];w.Zone=z;w.Max=math.floor(65*3.05^(z-1)*(1+i*.10));w.HP=w.Max;w.Reward=math.floor(42*3.25^(z-1)*(1+i*.09));w.BaseColor=light;panePart.Name=C.WindowNames[z];panePart.Color=light;panePart:SetAttribute("HP",w.HP);panePart:SetAttribute("MaxHP",w.Max);w.Label.Text=w.HP.." / "..w.Max
   for _,dy in {-2.75,2.75} do at("Header",x+dx,4.65+dy,front+.3,5.7,.35,.65,light,Enum.Material.Metal) end
   for _,dd in {-2.75,2.75} do at("Trim",x+dx+dd,4.65,front+.3,.35,5.7,.65,light,Enum.Material.Metal) end
  end
  at("Roof cap",x,h+.35,zz,24,.7,19,dark,Enum.Material.Metal)
  if z==2 or z==7 then for y=10,h-2,3 do at("Upper glass band",x,y,front+.6,17,1.8,.18,light,z==7 and Enum.Material.Neon or Enum.Material.Glass) end
  elseif z==3 then at("Pool",x, .22,zz+13,14,.4,5,rgb(78,198,225),Enum.Material.Glass);at("Canopy",x,8,front+2,21,.5,4,light)
  elseif z==4 or z==9 then for k=-1,1 do at("Vent stack",x+k*5,h+2,zz-3,2,4,2,light,Enum.Material.Metal) end
  elseif z==5 or z==6 or z==10 then for k=-1,1 do local o=at("Crystal spire",x+k*6,h+1.6,zz,1.8,3.3,1.8,light,Enum.Material.Neon);o.CFrame*=CFrame.Angles(.2,0,k*.25) end
  elseif z==8 then for k=-1,1 do at("Sky pillar",x+k*6,h+1.5,zz,1.6,3,1.6,light,Enum.Material.Marble) end end
 end
 for _,x in {-19,19} do for zz=-65,65,26 do at("Street light",x,4,zz,.45,8,.45,dark,Enum.Material.Metal);at("Glow",x,8,zz,1.4,.5,1.4,light,Enum.Material.Neon) end end
 local bp=pane(offset,-65,8,3,m);bp.Size=Vector3.new(15,12,.65);bp.Name="BOSS • "..C.WindowNames[z];bp.Color=light
 local bw=windows[bp];bw.Zone=z;bw.Boss=true;bw.BaseColor=light;bw.Max=math.floor(1600*3.05^(z-1));bw.HP=bw.Max;bw.Reward=math.floor(900*3.25^(z-1));bp:SetAttribute("HP",bw.Max);bp:SetAttribute("MaxHP",bw.Max);bw.Label.Text="BOSS "..bw.Max
 for _,x in {-8,8} do at("Boss pillar",x,8,-65,1.2,15,1.7,dark,Enum.Material.Metal) end
 at("Boss base",0,1,-65,18,2,4,dark,Enum.Material.Metal)
end
for z=2,#C.Zones do decorateZone(z) end

local function notify(p,msg) fx:FireClient(p,"Notice",msg) end
local MS=game:GetService("MarketplaceService")
local Messaging=game:GetService("MessagingService")

local official={}
local currentZone={}
local eventStore=DS:GetDataStore(Run:IsStudio() and "BrickSmash_events_dev" or "BrickSmash_events_live")
local event={Name="",Until=0,Mult=1,Id=""}
local eventTopic=Run:IsStudio() and "BrickSmash_event_dev_v2" or "BrickSmash_event_live_v2"
local function applyEvent(e)
 if type(e)~="table" or type(e.Until)~="number" or type(e.Mult)~="number" or type(e.Id)~="string" or type(e.Name)~="string" then return end
 if e.Until>os.time()+600 or e.Mult<1 or e.Mult>1000 then return end
 event=e;workspace:SetAttribute("EventName",e.Until>os.time() and e.Name or "");workspace:SetAttribute("EventUntil",e.Until);workspace:SetAttribute("EventMult",e.Mult)
end
local function pullEvent() local ok,e=pcall(function() return eventStore:GetAsync("active") end);if ok and e then applyEvent(e) end end
task.spawn(function() pcall(function() Messaging:SubscribeAsync(eventTopic,function() pullEvent() end) end);pullEvent();while not closing do task.wait(35);pullEvent();if event.Until<=os.time() then workspace:SetAttribute("EventName","") end end end)
local function mult() return event.Until>os.time() and event.Mult or 1 end
local function has(p,key) local q=profiles[p];return q and P.Has(q.data,key,official[p]) or false end
local function slots(p) return has(p,"PetSlot") and 4 or 3 end
local function petBonus(p) return P.PetBonus(profiles[p].data,slots(p)) end
local function refreshPasses(p)
 local o={};official[p]=o
 for key,item in pairs(C.Passes) do if item.Id>0 then local ok,bought=pcall(function() return MS:UserOwnsGamePassAsync(p.UserId,item.Id) end);o[key]=ok and bought or false end end
 if profiles[p] then state(p) end
end
MS.PromptGamePassPurchaseFinished:Connect(function(p,id,bought) if bought then task.spawn(refreshPasses,p) end end)
local function cashAdd(d,v) d.Cash=math.clamp(d.Cash+math.floor(v),0,1e15) end
local function zoneAt(pos)
 local z=math.floor((pos.X+125)/250)+1
 if z<1 or z>#C.Zones or math.abs(pos.X-(z-1)*250)>85 or math.abs(pos.Z)>82 then return nil end
 return z
end
local function teleport(p,z)
 local c=p.Character;if c then c:PivotTo(CFrame.new((z-1)*250,4,49)) end
 currentZone[p]=z;p:SetAttribute("CurrentZone",z)
end
syncExtended=function(p)
 local q=profiles[p];if not q then return end
 local d=q.data;P.SyncPeriod(d)
 p:SetAttribute("Zone",d.Zone);p:SetAttribute("Rebirths",d.Rebirths);p:SetAttribute("RebirthCost",P.RebirthCost(d));p:SetAttribute("TrainCost",P.TrainCost(d));p:SetAttribute("DailyLeft",math.max(0,d.Daily+86400-os.time()));p:SetAttribute("QuestProgress",math.clamp(d.Smashed-d.QuestBase,0,10));p:SetAttribute("QuestClaim",d.QuestClaim);p:SetAttribute("WeekProgress",math.clamp(d.Smashed-d.WeekBase,0,100));p:SetAttribute("WeekClaim",d.WeekClaim);p:SetAttribute("Played",d.Played);p:SetAttribute("PlayClaim",d.PlayClaim);p:SetAttribute("OfflinePending",d.OfflinePending);p:SetAttribute("Perfect",d.Perfect);p:SetAttribute("Bosses",d.Bosses);p:SetAttribute("Tutorial",d.Tutorial);p:SetAttribute("LowFX",d.Settings.LowFX);p:SetAttribute("Admin",P.IsAdmin(p));p:SetAttribute("PetSlots",slots(p))
 for i=1,#C.Pets do p:SetAttribute("Pet"..i,d.Pets[tostring(i)] or 0);p:SetAttribute("PetEq"..i,table.find(d.PetEquip,i)~=nil) end
 for i=1,#C.Bricks do p:SetAttribute("Mutation"..i,d.Mutations[tostring(i)] or 0) end
 for i=1,#C.Zones do p:SetAttribute("Seen"..i,d.Index[tostring(i)]==true) end
 for k in pairs(C.Passes) do p:SetAttribute("Pass"..k,has(p,k)) end
end
onLoaded=function(p)
 local q=profiles[p];if not q then return end;local d=q.data
 if d.LastSeen>0 then d.OfflinePending=math.min(100000,d.OfflinePending+math.min(3600,math.max(0,os.time()-d.LastSeen))*math.max(1,d.Zone-1)) end
 d.LastSeen=os.time();P.SyncPeriod(d);currentZone[p]=1;p:SetAttribute("CurrentZone",1);task.spawn(refreshPasses,p)
 p.CharacterAdded:Connect(function() task.wait(.4);if profiles[p] then teleport(p,currentZone[p] or 1) end end)
 state(p)
end
task.spawn(function()
 while not closing do task.wait(15)
  for p,q in pairs(profiles) do
   local d=q.data;d.Played+=15;d.LastSeen=os.time()
   local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart");if root then local z=zoneAt(root.Position);if not z or z>d.Zone then teleport(p,currentZone[p] or 1) else currentZone[p]=z;p:SetAttribute("CurrentZone",z) end end
   state(p)
  end
 end
end)
Players.PlayerRemoving:Connect(function(p) official[p]=nil;currentZone[p]=nil end)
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
 if action=="Zone" then
  if type(arg)~="number" or arg%1~=0 or not C.Zones[arg] then return true end
  if arg>d.Zone then if arg~=d.Zone+1 or d.Cash<C.ZoneCost[arg] then notify(p,"Unlock previous zone / need more cash");return true end;d.Cash-=C.ZoneCost[arg];d.Zone=arg;d.Tutorial=math.max(d.Tutorial,6) end
  teleport(p,arg);state(p)
 elseif action=="Egg" then
  local z=d.Zone;local cost=math.max(250,math.floor(C.ZoneCost[z]*.12));if d.Cash<cost then notify(p,"Not enough cash");return true end
  local id=math.random()<.2 and math.min(#C.Pets,z+1) or z;local k=tostring(id);if (d.Pets[k] or 0)>=999 then return true end;d.Cash-=cost;d.Pets[k]=(d.Pets[k] or 0)+1;notify(p,"HATCHED: "..C.Pets[id]);state(p);fx:FireAllClients("Pose",p.UserId,"Hatch")
 elseif action=="PetEquip" then
  if type(arg)=="number" and C.Pets[arg] and d.Pets[tostring(arg)] then local i=table.find(d.PetEquip,arg);if i then table.remove(d.PetEquip,i) elseif #d.PetEquip<slots(p) then table.insert(d.PetEquip,arg) end;state(p) end
 elseif action=="PetBest" then
  table.clear(d.PetEquip);for i=#C.Pets,1,-1 do if d.Pets[tostring(i)] then table.insert(d.PetEquip,i);if #d.PetEquip>=slots(p) then break end end end;state(p)
 elseif action=="Mutate" then
  local cost=math.max(500,math.floor(C.Bricks[d.Equipped].Cost*.35));if d.Cash<cost then notify(p,"Not enough cash");return true end
  d.Cash-=cost;d.Mutations[tostring(d.Equipped)]=math.random(1,#C.Mutations);notify(p,"MUTATION: "..C.Mutations[d.Mutations[tostring(d.Equipped)]]);state(p)
 elseif action=="Rebirth" then
  if arg~="CONFIRM" or d.Cash<P.RebirthCost(d) or d.Rebirths>=10000 then return true end
  d.Rebirths+=1;d.Cash=0;d.Strength=0;d.Zone=1;d.Owned={["1"]=true};d.Equipped=1;d.Mutations={};teleport(p,1);state(p);notify(p,"REBIRTH COMPLETE!");fx:FireAllClients("Pose",p.UserId,"Rebirth")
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
 if w.Zone>q.data.Zone then return end; local dealt=math.min(w.HP,damage);w.HP-=dealt;w.Hits[p.UserId]=(w.Hits[p.UserId] or 0)+dealt;q.data.TotalDamage+=dealt;q.data.Index[tostring(w.Zone)]=true;q.data.Tutorial=math.max(q.data.Tutorial,1);if quality=="PERFECT" then q.data.Perfect+=1 end
 local c=combo[p] or {n=0,t=0};c.n=os.clock()-c.t<=5 and c.n+1 or 1;c.t=os.clock();combo[p]=c;q.data.Best=math.max(q.data.Best,c.n);p:SetAttribute("Combo",c.n)
 w.Pane:SetAttribute("HP",w.HP);w.Label.Text=w.HP.." / "..w.Max;w.Pane.Color=w.BaseColor:Lerp(rgb(230,240,255),1-w.HP/w.Max)
 fx:FireAllClients("Impact",w.Pane.Position,dealt,quality,w.HP<=0)
 if w.HP<=0 then
  w.Alive=false;w.Pane.Transparency=1;w.Pane.CanCollide=false;w.Pane.CanQuery=false;w.Label.Visible=false
  for _,other in Players:GetPlayers() do
   local amount=w.Hits[other.UserId];local o=profiles[other]
   if amount and o then
    local cc=combo[other];local mult=1+math.min(cc and cc.n or 0,20)*.025
    local reward=math.max(1,math.floor(w.Reward*amount/w.Max*mult*(1+o.data.Rebirths*.15+petBonus(other))*(has(other,"Insurance") and 2 or 1)*(has(other,"VIP") and 1.15 or 1)*((event.Until>os.time()) and event.Mult or 1)));cashAdd(o.data,reward);if other==p then o.data.Smashed+=1;o.data.Tutorial=math.max(o.data.Tutorial,2) end;if w.Boss then o.data.Bosses+=1;fx:FireAllClients("Pose",other.UserId,"Victory") end;state(other);notify(other,"WINDOW DESTROYED!  +$"..reward.." INSURANCE")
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
 if saving[p] and action~="Cancel" then return end; if progression(p,action,arg) then return end
 if action=="Buy" then
  if type(arg)~="number" or arg%1~=0 or not C.Bricks[arg] then return end
  local key=tostring(arg);local item=C.Bricks[arg];if item.Zone>d.Zone then notify(p,"Zone locked");return end;if not d.Owned[key] then if d.Cash<item.Cost then notify(p,"Not enough Insurance Cash");return end;d.Cash-=item.Cost;d.Owned[key]=true;d.Tutorial=math.max(d.Tutorial,3) end;d.Equipped=arg;state(p);notify(p,item.Name.." equipped")
 elseif action=="Train" then
  local cost=50+d.Strength*25;if d.Cash>=cost and d.Strength<100000 then d.Cash-=cost;d.Strength=math.min(100000,d.Strength+(has(p,"Strength") and 2 or 1));d.Tutorial=math.max(d.Tutorial,4);state(p);notify(p,"Strength +1");fx:FireAllClients("Pose",p.UserId,"Train") else notify(p,"Training unavailable / insufficient cash") end
 elseif action=="Begin" then
  if not inflight[p] and now-(cooldown[p] or -100)>=C.Cooldown and not charging[p] then charging[p]=now;fx:FireAllClients("Pose",p.UserId,"Aim") end
 elseif action=="Cancel" then charging[p]=nil;fx:FireAllClients("Pose",p.UserId,"Hold")
 elseif action=="Throw" then
  local start=charging[p];charging[p]=nil; if start and now-start>8 then return end
  if not start or inflight[p] or now-(cooldown[p] or -100)<C.Cooldown or not validVec(arg) then return end
  local char=p.Character;local root=char and char:FindFirstChild("HumanoidRootPart");local hum=char and char:FindFirstChildOfClass("Humanoid");if not root or not hum or hum.Health<=0 then return end
  local z=zoneAt(root.Position);if not z or z>d.Zone then return end;local origin=root.Position+Vector3.new(0,1.5,0);local delta=arg-origin;if delta.Magnitude<1 then return end
  local dir=delta.Unit;local item=C.Bricks[d.Equipped];local power=math.clamp((now-start)/C.ChargeTime,.20,1)
  local quality=power>=.98 and "PERFECT" or power>=.78 and "GREAT" or power>=.45 and "GOOD" or "WEAK"
  local crit=math.random()<item.Crit;if crit then quality="CRITICAL" end
  local damage=math.max(1,math.floor((item.Damage+d.Strength*3)*(.6+.65*power)*(crit and 1.5 or 1)*(1+petBonus(p)+d.Rebirths*.10)*(d.Mutations[tostring(d.Equipped)] and 1.12 or 1)*mult()))
  local vel=dir*item.Speed*(.65+.35*power)+Vector3.new(0,3,0)
  cooldown[p]=now;inflight[p]=true;fx:FireAllClients("Pose",p.UserId,item.Tier>=4 and "Heavy" or quality=="PERFECT" and "Perfect" or "Throw");task.wait(.13);if not profiles[p] or closing then inflight[p]=nil;return end;fx:FireAllClients("Throw",origin,vel,d.Equipped,p.UserId)
  task.spawn(function()
   local pos=origin;local distance=0;local elapsed=0;local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={world}
   local landed=false
   while elapsed<2 and distance<C.MaxRange and profiles[p] and not closing do
    local dt=math.min(Run.Heartbeat:Wait(),.1);elapsed+=dt;local nextPos=pos+vel*dt-Vector3.new(0,C.Gravity*dt*dt/2,0);local seg=nextPos-pos;local left=C.MaxRange-distance;if seg.Magnitude>left then seg=seg.Unit*left end
    local result=workspace:Raycast(pos,seg,params);if result then local w=windows[result.Instance];if w and w.Alive and w.Zone==z then hit(p,w,damage,quality);landed=true end;break end
    distance+=seg.Magnitude;pos=nextPos;vel-=Vector3.new(0,C.Gravity*dt,0)
   end
   if not landed and p.Parent then combo[p]=nil;p:SetAttribute("Combo",0) end
   inflight[p]=nil;fx:FireAllClients("Stop",p.UserId)
  end)
 end
end)
Players.PlayerRemoving:Connect(function(p) limits[p]=nil end)
task.spawn(function() while not closing do task.wait(.5);for p,c in pairs(combo) do if os.clock()-c.t>5 then combo[p]=nil;if p.Parent then p:SetAttribute("Combo",0) end end end;for p,t in pairs(charging) do if os.clock()-t>8 then charging[p]=nil;if p.Parent then fx:FireAllClients("Pose",p.UserId,"Hold") end end end end end)

Players.PlayerAdded:Connect(load)
for _,p in Players:GetPlayers() do task.spawn(load,p) end