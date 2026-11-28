local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local CAS=game:GetService("ContextActionService")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local Run=game:GetService("RunService")
local Debris=game:GetService("Debris")

local p=Players.LocalPlayer;local C=require(RS:WaitForChild("Config"));local remote=RS:WaitForChild("BrickAction");local fx=RS:WaitForChild("BrickFX")
local Art=require(RS:WaitForChild("Art"))
local Anim=require(RS:WaitForChild("AnimationController"))
local gui=Instance.new("ScreenGui");gui.Name="BrickHUD";gui.ResetOnSpawn=false;gui.Parent=p:WaitForChild("PlayerGui")
local rgb=Color3.fromRGB;local navy=rgb(21,35,54);local mint=rgb(91,224,173);local white=rgb(245,249,255)
local function corner(o,n) local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,n or 12);c.Parent=o end
local function frame(parent,size,pos,color) local f=Instance.new("Frame");f.Size=size;f.Position=pos;f.BackgroundColor3=color;f.BorderSizePixel=0;f.Parent=parent;corner(f);return f end
local function label(parent,txt,size,pos,ts) local l=Instance.new("TextLabel");l.Text=txt;l.Size=size;l.Position=pos;l.BackgroundTransparency=1;l.TextColor3=white;l.Font=Enum.Font.GothamBold;l.TextSize=ts or 17;l.TextWrapped=true;l.Parent=parent;return l end
local function button(parent,txt,size,pos,fn) local b=Instance.new("TextButton");b.Text=txt;b.Size=size;b.Position=pos;b.BackgroundColor3=rgb(48,79,104);b.TextColor3=white;b.Font=Enum.Font.GothamBold;b.TextSize=16;b.TextWrapped=true;b.Parent=parent;corner(b);b.Activated:Connect(fn);return b end
local hud=frame(gui,UDim2.fromOffset(276,112),UDim2.fromOffset(16,16),navy)
local money=label(hud,"INSURANCE  $0",UDim2.new(1,0,0,35),UDim2.fromOffset(0,5),23);money.TextColor3=mint
local stats=label(hud,"Loading...",UDim2.new(1,-14,0,55),UDim2.fromOffset(7,44),15)
local menu=frame(gui,UDim2.fromOffset(112,98),UDim2.fromOffset(16,140),navy)
local shop=frame(gui,UDim2.new(.86,0,.68,0),UDim2.fromScale(.5,.5),navy);shop.AnchorPoint=Vector2.new(.5,.5);shop.Visible=false
local max=Instance.new("UISizeConstraint");max.MaxSize=Vector2.new(470,480);max.Parent=shop
label(shop,"BRICK WORKSHOP",UDim2.new(1,-70,0,52),UDim2.fromOffset(10,0),23)
button(shop,"X",UDim2.fromOffset(40,35),UDim2.new(1,-48,0,8),function() shop.Visible=false end)
button(menu,"BRICKS",UDim2.new(1,-12,0,39),UDim2.fromOffset(6,6),function() shop.Visible=not shop.Visible end)
button(menu,"TRAIN",UDim2.new(1,-12,0,39),UDim2.fromOffset(6,52),function() remote:FireServer("Train") end)
local scroll=Instance.new("ScrollingFrame");scroll.Size=UDim2.new(1,-20,1,-65);scroll.Position=UDim2.fromOffset(10,55);scroll.BackgroundTransparency=1;scroll.ScrollBarThickness=5;scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;scroll.CanvasSize=UDim2.new();scroll.Parent=shop
local list=Instance.new("UIListLayout");list.Padding=UDim.new(0,7);list.Parent=scroll
local rows={}
for i,item in ipairs(C.Bricks) do
 local card=frame(scroll,UDim2.new(1,-6,0,65),UDim2.new(),rgb(36,55,77));card.LayoutOrder=i
 local vp=Instance.new("ViewportFrame");vp.Size=UDim2.fromOffset(46,46);vp.Position=UDim2.fromOffset(4,9);vp.BackgroundTransparency=1;vp.Parent=card;local cam=Instance.new("Camera");cam.CFrame=CFrame.lookAt(Vector3.new(2,1.6,2.5),Vector3.zero);cam.Parent=vp;vp.CurrentCamera=cam;local mesh=Art.Brick(item,i);mesh.Parent=vp
 local l=label(card,item.Name.."\nDMG "..item.Damage,UDim2.new(1,-155,1,0),UDim2.fromOffset(50,0),15);l.TextXAlignment=Enum.TextXAlignment.Left
 local b=button(card,"$"..item.Cost,UDim2.fromOffset(92,42),UDim2.new(1,-99,0,11),function() remote:FireServer("Buy",i) end);rows[i]=b
end
local tip=label(gui,"Hold to charge • release to throw",UDim2.new(1,0,0,24),UDim2.new(0,0,1,-86),16)
local meter=frame(gui,UDim2.fromOffset(230,14),UDim2.new(.5,-115,1,-55),navy);local fill=frame(meter,UDim2.fromScale(0,1),UDim2.new(),mint)
local cross=label(gui,"+",UDim2.fromOffset(36,36),UDim2.new(.5,-18,.5,-18),32)
local notice=label(gui,"",UDim2.new(.8,0,0,54),UDim2.new(.1,0,.13,0),22);notice.TextColor3=mint
local version=0
local function announce(msg) version+=1;local v=version;notice.Text=msg;task.delay(2.5,function() if v==version then notice.Text="" end end) end
local function refresh()
 local i=p:GetAttribute("Equipped") or 1;money.Text="INSURANCE  $"..(p:GetAttribute("Cash") or 0)
 stats.Text=C.Bricks[i].Name.."  |  STR "..(p:GetAttribute("Strength") or 0).."\nCOMBO x"..(p:GetAttribute("Combo") or 0).."  •  SMASHED "..(p:GetAttribute("Smashed") or 0)
 for j,b in ipairs(rows) do b.Text=j==i and "EQUIPPED" or p:GetAttribute("Owned"..j) and "EQUIP" or "$"..C.Bricks[j].Cost;b.BackgroundColor3=j==i and rgb(33,137,106) or rgb(48,79,104) end
end
for _,a in {"Cash","Strength","Equipped","Combo","Smashed","Ready","Owned1","Owned2","Owned3","Owned4","Owned5"} do p:GetAttributeChangedSignal(a):Connect(refresh) end;refresh()
local started=nil
local function aim()
 local cam=workspace.CurrentCamera;local pos=cam.ViewportSize/2
 if UIS.MouseEnabled and not UIS.TouchEnabled then pos=UIS:GetMouseLocation()-Vector2.new(0,game:GetService("GuiService"):GetGuiInset().Y) end
 local ray=cam:ViewportPointToRay(pos.X,pos.Y);local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances=p.Character and {p.Character} or {}
 local h=workspace:Raycast(ray.Origin,ray.Direction*160,params);return h and h.Position or ray.Origin+ray.Direction*110
end
local function throw(_,inputState)
 if inputState==Enum.UserInputState.Begin then
  if shop.Visible or gui:GetAttribute("MenuOpen") or not p:GetAttribute("Ready") then return Enum.ContextActionResult.Pass end
  if not started then started=os.clock();Anim.Play(p,"Aim");remote:FireServer("Begin") end
 elseif inputState==Enum.UserInputState.End then
  if started then local held=os.clock()-started;started=nil;local item=C.Bricks[p:GetAttribute("Equipped") or 1];Anim.Play(p,item.Tier>=4 and "Heavy" or held>=C.ChargeTime*.98 and "Perfect" or "Throw");remote:FireServer("Throw",aim());fill.Size=UDim2.fromScale(0,1) end
 elseif inputState==Enum.UserInputState.Cancel then started=nil;Anim.Stop(p);remote:FireServer("Cancel");fill.Size=UDim2.fromScale(0,1) end
 return Enum.ContextActionResult.Sink
end
CAS:BindAction("BrickThrow",throw,true,Enum.UserInputType.MouseButton1,Enum.KeyCode.ButtonR2,Enum.KeyCode.F)
CAS:SetTitle("BrickThrow","THROW");CAS:SetPosition("BrickThrow",UDim2.new(1,-95,1,-155))
local visuals={};local shards={};local rng=Random.new()
local function piece(color,size)
 local o=Instance.new("Part");o.Size=size;o.Color=color;o.Anchored=true;o.CanCollide=false;o.CanTouch=false;o.CanQuery=false;o.Material=Enum.Material.Neon;o.Parent=workspace;return o
end
Run.RenderStepped:Connect(function(dt)
 if started then fill.Size=UDim2.fromScale(math.clamp((os.clock()-started)/C.ChargeTime,0,1),1) end
 for j=#visuals,1,-1 do local v=visuals[j];v.t+=dt;if v.t>1.15 then v.o:Destroy();table.remove(visuals,j) else local pos=v.origin+v.vel*v.t-Vector3.new(0,C.Gravity*v.t*v.t/2,0);v.o:PivotTo(CFrame.new(pos)*CFrame.Angles(v.t*8,v.t*4,0)) end end
end)
fx.OnClientEvent:Connect(function(kind,a,b,c,d)
 if kind=="Pose" then local who=Players:GetPlayerByUserId(a);if who then Anim.Play(who,b) end elseif kind=="Notice" then announce(a)
 elseif kind=="Throw" then
  if #visuals>=18 then return end;local item=C.Bricks[c];if not item then return end;local o=Art.Brick(item,c);o.Parent=workspace;table.insert(visuals,{o=o,origin=a,vel=b,t=0,owner=d})
 elseif kind=="Stop" then for j=#visuals,1,-1 do if visuals[j].owner==a then visuals[j].o:Destroy();table.remove(visuals,j) end end
 elseif kind=="Impact" then
  local n=p:GetAttribute("LowFX") and 3 or (d and 12 or 4)
  for i=1,n do
   local o=table.remove(shards) or piece(rgb(157,229,255),Vector3.new(.15,.45,.08));o.Parent=workspace;o.Transparency=.1;o.CFrame=CFrame.new(a)*CFrame.Angles(rng:NextNumber(),rng:NextNumber(),rng:NextNumber())
   local dest=a+Vector3.new(rng:NextNumber(-3,3),rng:NextNumber(-2,3),rng:NextNumber(-3,3));local t=Tween:Create(o,TweenInfo.new(.45),{Position=dest,Transparency=1});t:Play();t.Completed:Once(function() o.Parent=nil;if #shards<40 then table.insert(shards,o) else o:Destroy() end end)
  end
 end
end)


local MS=game:GetService("MarketplaceService")
local tabs=frame(gui,UDim2.fromOffset(112,272),UDim2.fromOffset(16,246),navy)
local panel=frame(gui,UDim2.new(.88,0,.74,0),UDim2.fromScale(.5,.5),navy);panel.AnchorPoint=Vector2.new(.5,.5);panel.Visible=false
local constraint=Instance.new("UISizeConstraint");constraint.MaxSize=Vector2.new(570,530);constraint.Parent=panel
local heading=label(panel,"",UDim2.new(1,-60,0,50),UDim2.fromOffset(8,0),24)
button(panel,"X",UDim2.fromOffset(40,34),UDim2.new(1,-48,0,8),function() panel.Visible=false end)
local content=Instance.new("ScrollingFrame");content.Size=UDim2.new(1,-20,1,-57);content.Position=UDim2.fromOffset(10,52);content.BackgroundTransparency=1;content.AutomaticCanvasSize=Enum.AutomaticSize.Y;content.CanvasSize=UDim2.new();content.ScrollBarThickness=5;content.Parent=panel
local layout=Instance.new("UIListLayout");layout.Padding=UDim.new(0,7);layout.Parent=content
local active=""
local function row(title,action,fn)
 local f=frame(content,UDim2.new(1,-7,0,53),UDim2.new(),rgb(36,55,77))
 if fn then local l=label(f,title,UDim2.new(1,-125,1,0),UDim2.fromOffset(7,0),15);l.TextXAlignment=Enum.TextXAlignment.Left;button(f,action,UDim2.fromOffset(110,39),UDim2.new(1,-117,0,7),fn)
 else label(f,title,UDim2.fromScale(1,1),UDim2.new(),15) end
end
local function attr(n) return p:GetAttribute(n) or 0 end
local function send(a,b) remote:FireServer(a,b) end
local function field(ph,default)
 local t=Instance.new("TextBox");t.Size=UDim2.new(1,-7,0,37);t.BackgroundColor3=rgb(36,55,77);t.TextColor3=white;t.Font=Enum.Font.Gotham;t.TextSize=16;t.PlaceholderText=ph;t.Text=default or "";t.ClearTextOnFocus=false;t.Parent=content;corner(t);return t
end
local function render(tab)
 active=tab;heading.Text=tab;shop.Visible=false;panel.Visible=true
 for _,o in content:GetChildren() do if o~=layout then o:Destroy() end end
 if tab=="ZONES" then
  for i,n in ipairs(C.Zones) do row(n.."  |  "..(i<=attr("Zone") and "Unlocked" or "$"..C.ZoneCost[i]),i<=attr("Zone") and "TRAVEL" or "UNLOCK",function() send("Zone",i) end) end
 elseif tab=="PETS" then
  row("Egg  |  $"..math.max(250,math.floor(C.ZoneCost[math.max(1,attr("Zone"))]*.12)),"HATCH",function() send("Egg") end);row("Slots: "..attr("PetSlots"),"BEST",function() send("PetBest") end)
  for i,n in ipairs(C.Pets) do row(n.."  x"..attr("Pet"..i),p:GetAttribute("PetEq"..i) and "UNEQUIP" or "EQUIP",function() send("PetEquip",i) end) end
 elseif tab=="REBIRTH" then
  row("Rebirths: "..attr("Rebirths").."  |  Cost $"..attr("RebirthCost"));row("Resets cash, strength, zones, bricks and mutations. Keeps pets and paid benefits.")
  row("Confirm reset of progression","CONFIRM",function() send("Rebirth","CONFIRM") end)
 elseif tab=="REWARDS" then
  row("Daily cooldown: "..math.ceil(attr("DailyLeft")/60).." min","CLAIM",function() send("Daily") end)
  row("Daily quest: "..attr("QuestProgress").."/10","CLAIM",function() send("Quest") end)
  row("Weekly quest: "..attr("WeekProgress").."/100","CLAIM",function() send("Weekly") end)
  row("Playtime: "..math.floor(attr("Played")/60).." min","CLAIM",function() send("Playtime") end)
  row("Offline: $"..attr("OfflinePending"),"CLAIM",function() send("Offline") end)
 elseif tab=="INDEX" then
  for i,n in ipairs(C.WindowNames) do row((p:GetAttribute("Seen"..i) and n or "???").."  |  Zone "..i) end
  row("Perfect throws: "..attr("Perfect"));row("Bosses: "..attr("Bosses"))
 elseif tab=="MORE" then
  row("Mutate equipped brick","MUTATE",function() send("Mutate") end)
  row("Effects: "..(p:GetAttribute("LowFX") and "LOW" or "FULL"),"TOGGLE",function() send("LowFX",not p:GetAttribute("LowFX")) end)
  row("Skip tutorial","SKIP",function() send("TutorialSkip") end)
  for _,key in {"Insurance","Strength","VIP","PetSlot"} do local v=C.Passes[key];row(key.."  |  "..(p:GetAttribute("Pass"..key) and "Owned" or v.Id==0 and "Unavailable" or v.Price.." Robux"),"BUY",function() if v.Id>0 and not p:GetAttribute("Pass"..key) then MS:PromptGamePassPurchase(p,v.Id) else announce("Not available / already owned") end end) end
  for key,v in pairs(C.Products) do row(key.."  |  $"..v.Cash,v.Id>0 and "BUY" or "UNAVAILABLE",function() if v.Id>0 then MS:PromptProductPurchase(p,v.Id) end end) end
 elseif tab=="ADMIN" and p:GetAttribute("Admin") then
  local id=field("Target UserId",tostring(p.UserId));local cmd=field("Cash / Strength / Brick / Pet / Grant / Revoke","Cash");local amount=field("Amount / index / duration","1000");local key=field("Pass key","Insurance")
  row("Apply administrative action","APPLY",function() send("Admin",{Cmd=cmd.Text,UserId=tonumber(id.Text),Amount=tonumber(amount.Text),Key=key.Text}) end)
  local eventId=field("Event index 1-10","1");local duration=field("Duration seconds 10-600","60");local multiplier=field("Multiplier 1-1000","2");local confirm=field("Type CONFIRM for >25x","")
  for i,n in ipairs(C.EventNames) do row(i.." - "..n) end
  row("Global event","START",function() send("Admin",{Cmd="Event",Event=tonumber(eventId.Text),Duration=tonumber(duration.Text),Mult=tonumber(multiplier.Text),Confirm=confirm.Text}) end)
  row("Emergency stop","STOP",function() send("Admin",{Cmd="Stop"}) end)
 end
end
for i,n in ipairs({"ZONES","PETS","REBIRTH","REWARDS","INDEX","MORE","ADMIN"}) do
 local b=button(tabs,n,UDim2.new(1,-12,0,33),UDim2.fromOffset(6,5+(i-1)*37),function() render(n) end)
 if n=="ADMIN" then b.Visible=p:GetAttribute("Admin")==true;p:GetAttributeChangedSignal("Admin"):Connect(function() b.Visible=p:GetAttribute("Admin")==true end) end
end
local pending=false
p.AttributeChanged:Connect(function()
 if panel.Visible and active~="ADMIN" and not pending then pending=true;task.delay(.35,function() pending=false;if panel.Visible and active~="ADMIN" then render(active) end end) end
end)
local eventLabel=label(gui,"",UDim2.new(.65,0,0,26),UDim2.new(.175,0,0,2),16);eventLabel.TextColor3=rgb(255,215,104)
task.spawn(function() while gui.Parent do local n=workspace:GetAttribute("EventName");local left=(workspace:GetAttribute("EventUntil") or 0)-os.time();eventLabel.Text=n and n~="" and left>0 and (n.."  |  x"..(workspace:GetAttribute("EventMult") or 1).."  |  "..left.."s") or "";task.wait(1) end end)
local petModels={}
local function rebuildPets()
 for _,o in petModels do o:Destroy() end;table.clear(petModels)
 for i=1,#C.Pets do if p:GetAttribute("PetEq"..i) and #petModels<math.max(3,attr("PetSlots")) then local m=Art.Pet(i,C.ZoneColors[math.ceil(i/3)]);m.Parent=workspace;table.insert(petModels,m) end end
end
for i=1,#C.Pets do p:GetAttributeChangedSignal("PetEq"..i):Connect(rebuildPets) end
p:GetAttributeChangedSignal("PetSlots"):Connect(rebuildPets);rebuildPets()
local elapsed=0
Run.Heartbeat:Connect(function(dt)
 elapsed+=dt;if elapsed<.06 then return end;elapsed=0
 local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart");if not root then return end
 for i,m in petModels do m:PivotTo(root.CFrame*CFrame.new((i-2)*1.7,.2+math.sin(os.clock()*4+i)*.22,3)) end
end)

panel:GetPropertyChangedSignal("Visible"):Connect(function() gui:SetAttribute("MenuOpen",panel.Visible) end)
for i=1,#C.Bricks do p:GetAttributeChangedSignal("Owned"..i):Connect(refresh) end
fx.OnClientEvent:Connect(function(kind,which)
 if kind~="OpenMenu" then return end
 if which=="Bricks" then panel.Visible=false;shop.Visible=true
 elseif which=="Upgrades" then remote:FireServer("Train")
 else render(({Pets="PETS",Rewards="REWARDS",Contracts="REWARDS",Rebirth="REBIRTH",Robux="MORE",Teleport="ZONES",Stats="INDEX"})[which] or "MORE") end
end)
button(gui,"RETURN TO BASE",UDim2.fromOffset(150,34),UDim2.new(1,-166,0,12),function() remote:FireServer("Home") end)
