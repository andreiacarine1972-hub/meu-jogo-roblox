local A={}
local function block(m,name,size,cf,color,material,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;if shape then p.Shape=shape end;p.Parent=m;return p
end
function A.Brick(item,index)
 local m=Instance.new("Model");m.Name=item.Name
 local c=item.Color;local dark=c:Lerp(Color3.new(0,0,0),.45);local light=c:Lerp(Color3.new(1,1,1),.45);local tier=item.Tier
 local function b(n,x,y,z,sx,sy,sz,col,mat,shape) return block(m,n,Vector3.new(sx,sy,sz),CFrame.new(x,y,z),col,mat or item.Material,shape) end
 local core
 if index==2 then
  for _,x in {-0.59,0,.59} do b("Clay rib",x,0,0,.20,.58,.78,c) end
  for _,z in {-.34,.34} do b("Clay wall",0,0,z,1.38,.58,.17,c) end
  core=b("Pivot",0,0,0,.05,.05,.05,c);core.Transparency=1
 else core=b("Core",0,0,0,1.38,.58,.78,c) end
 m.PrimaryPart=core
 if tier==1 then for k=-2,2 do b("Grain",0,.30,k*.13,1.14,.018,.025,dark) end
 elseif tier==2 then if index~=2 then for x=-1,1 do b("Inset",x*.42,.30,0,.27,.045,.49,dark) end end
 elseif tier==3 then for k=-1,1 do local q=b("Facet",k*.38,.31,0,.30,.12,.6,light);q.CFrame*=CFrame.Angles(0,0,math.rad(k*12)) end
 elseif tier==4 then for _,x in {-.48,.48} do b("Brace",x,0,0,.13,.66,.86,dark,Enum.Material.Metal) end;for k=-2,2 do b("Stud",k*.22,.32,.24,.06,.06,.06,light,Enum.Material.Metal,Enum.PartType.Ball) end
 else for _,x in {-.56,.56} do b("Armor",x,0,0,.22,.68,.86,dark,Enum.Material.Metal) end;b("Energy core",0,.35,0,.45,.12,.45,light,Enum.Material.Neon,Enum.PartType.Ball);for _,z in {-.31,.31} do b("Rail",0,.32,z,.9,.08,.09,light,Enum.Material.Metal) end end
 if item.Zone>=4 then
  for k=1,math.min(item.Zone-2,5) do local a=k*math.pi*2/math.min(item.Zone-2,5);local q=b("Crystal",math.cos(a)*.48,.34,math.sin(a)*.25,.14,.22,.14,light,item.Zone>=7 and Enum.Material.Neon or item.Material);q.CFrame*=CFrame.Angles(.25,0,a) end
 end
 return m
end
function A.Pet(index,color)
 local m=Instance.new("Model");m.Name="Pet";local body=block(m,"Body",Vector3.new(1.1,.85,.85),CFrame.new(),color,Enum.Material.SmoothPlastic,index%2==0 and Enum.PartType.Ball or nil);m.PrimaryPart=body
 for _,x in {-.24,.24} do block(m,"Eye",Vector3.new(.16,.20,.08),CFrame.new(x,.1,-.44),Color3.new(.04,.07,.11),Enum.Material.SmoothPlastic) end
 for _,x in {-.4,.4} do block(m,"Ear",Vector3.new(.25,.42,.25),CFrame.new(x,.55,0)*CFrame.Angles(0,0,-x),color:Lerp(Color3.new(1,1,1),.35),Enum.Material.SmoothPlastic) end
 if index>=4 then for _,x in {-.8,.8} do block(m,"Wing",Vector3.new(.6,.18,.6),CFrame.new(x,.15,.1)*CFrame.Angles(0,0,x),color,Enum.Material.Neon) end end
 return m
end
return A
