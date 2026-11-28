-- BrickSmash original procedural animation player. Visual only; gameplay stays server authoritative.
local M={}
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Clips=require(RS:WaitForChild("AnimationClips"))
local Config=require(RS:WaitForChild("Config"))
local Art=require(RS:WaitForChild("Art"))
local localPlayer=Players.LocalPlayer
local states={}
local names={RS={"RightShoulder","Right Shoulder"},LS={"LeftShoulder","Left Shoulder"},RE={"RightElbow"},LE={"LeftElbow"},W={"Waist","RootJoint"},N={"Neck"}}
local keys={"RS","LS","RE","LE","W","N"}
local zero={0,0,0}
local function reset(s)
 for _,j in pairs(s.joints) do if j.motor.Parent then j.motor.C0=j.base end end
 if s.prop then s.prop:Destroy();s.prop=nil end
end
local function setup(p)
 local old=states[p];if old then reset(old) end
 local char=p.Character;if not char then states[p]=nil;return end
 local joints={}
 for _,o in char:GetDescendants() do
  if o:IsA("Motor6D") then for k,variants in pairs(names) do if table.find(variants,o.Name) then joints[k]={motor=o,base=o.C0} end end end
 end
 local s={char=char,joints=joints,clip="Hold",start=os.clock(),pose={},prop=nil,brick=0}
 states[p]=s;return s
end
local function lerp(a,b,t) return {a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t} end
local function pose(clip,t)
 local fs=clip.frames;local last=fs[#fs][1];if clip.loop then t=t%last end
 local a,b=fs[1],fs[#fs]
 for i=2,#fs do if t<=fs[i][1] then a=fs[i-1];b=fs[i];break elseif i==#fs then a=b end end
 local span=b[1]-a[1];local f=span>0 and math.clamp((t-a[1])/span,0,1) or 0;f=f*f*(3-2*f)
 local result={};for _,k in keys do result[k]=lerp(a[2][k] or zero,b[2][k] or zero,f) end
 return result
end
function M.Play(p,name)
 if not p or not Clips[name] then return end
 local s=states[p];if not s or s.char~=p.Character then s=setup(p) end
 if not s then return end
 if s.clip==name and os.clock()-s.start<.23 then return end
 s.previous=s.pose;s.clip=name;s.start=os.clock()
end
function M.Stop(p) M.Play(p,"Hold") end
local function prop(s,p,show)
 local hand=s.char:FindFirstChild("RightHand") or s.char:FindFirstChild("Right Arm")
 if not show or not hand or not p:GetAttribute("Ready") then if s.prop then s.prop:Destroy();s.prop=nil end;return end
 local index=p:GetAttribute("Equipped") or 1;local item=Config.Bricks[index];if not item then return end
 if not s.prop or s.brick~=index then if s.prop then s.prop:Destroy() end;s.prop=Art.Brick(item,index);s.prop.Name="HeldBrickVisual";s.prop:ScaleTo(.78);s.prop.Parent=workspace;s.brick=index end
 local offset=hand.Name=="Right Arm" and -hand.Size.Y*.47 or -hand.Size.Y*.18
 s.prop:PivotTo(hand.CFrame*CFrame.new(0,offset,-.42)*CFrame.Angles(0,math.rad(90),0))
end
local function bind(p)
 p.CharacterAdded:Connect(function(char) task.spawn(function() char:WaitForChild("Humanoid",5);task.wait(.4);if p.Character==char then setup(p) end end) end)
 p.CharacterRemoving:Connect(function() local s=states[p];if s then reset(s);states[p]=nil end end)
 if p.Character then task.defer(setup,p) end
end
for _,p in Players:GetPlayers() do bind(p) end
Players.PlayerAdded:Connect(bind)
Players.PlayerRemoving:Connect(function(p) local s=states[p];if s then reset(s) end;states[p]=nil end)
local accumulated=0
Run.PreSimulation:Connect(function(dt)
 accumulated+=dt;if accumulated<1/30 then return end;accumulated=0
 local myRoot=localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
 for p,s in pairs(states) do
  local root=s.char:FindFirstChild("HumanoidRootPart");local hum=s.char:FindFirstChildOfClass("Humanoid")
  if not root or not hum or hum.Health<=0 or (p~=localPlayer and (not myRoot or (myRoot.Position-root.Position).Magnitude>100)) then
   if not s.inactive then reset(s);s.inactive=true end
  else
   s.inactive=false
   if not s.joints.RS then
    if not s.lastRetry or os.clock()-s.lastRetry>1 then s.lastRetry=os.clock();for _,o in s.char:GetDescendants() do if o:IsA("Motor6D") then for k,variants in pairs(names) do if table.find(variants,o.Name) and not s.joints[k] then s.joints[k]={motor=o,base=o.C0} end end end end end
   end
   local t=os.clock()-s.start
   local clip=Clips[s.clip]
   if s.clip=="Aim" and t>=.18 then s.previous=s.pose;s.clip="Charge";s.start=os.clock();clip=Clips.Charge;t=0
   elseif s.clip~="Charge" and not clip.loop and t>=clip.frames[#clip.frames][1] then s.previous=s.pose;s.clip="Hold";s.start=os.clock();clip=Clips.Hold;t=0 end
   local nextPose=pose(clip,t);local blend=math.clamp(t/.10,0,1)
   local moving=hum.MoveDirection.Magnitude>.12
   for k,j in pairs(s.joints) do
    local v=nextPose[k];if s.previous then v=lerp(s.previous[k] or zero,v,blend) end
    if moving and s.clip=="Hold" and (k=="W" or k=="N" or k=="LS" or k=="LE") then v=zero end
    if not s.joints.RE and k=="RS" then v={v[1]+(nextPose.RE[1] or 0)*.35,v[2],v[3]} end
    if not s.joints.LE and k=="LS" then v={v[1]+(nextPose.LE[1] or 0)*.35,v[2],v[3]} end
    local rot=CFrame.Angles(math.rad(v[1]),math.rad(v[2]),math.rad(v[3]))
    if j.motor.Parent then j.motor.C0=CFrame.new(j.base.Position)*rot*j.base.Rotation end
    s.pose[k]=v
   end
   local show=s.clip=="Hold" or s.clip=="Aim" or s.clip=="Charge" or (clip.release and t<clip.release)
   prop(s,p,show)
  end
 end
end)
return M
