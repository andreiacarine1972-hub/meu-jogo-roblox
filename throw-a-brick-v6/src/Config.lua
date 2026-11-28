local C={}
C.MaxRange=120; C.Gravity=32; C.Cooldown=.8; C.ChargeTime=1.15
C.Zones={"Starter Neighborhood","Suburban District","Downtown","Luxury City","Industrial Zone","Frozen City","Cyber City","Cosmic District"}
C.ZoneCost={0,10000,100000,1000000,10000000,100000000,1000000000,10000000000}
C.ZoneColors={Color3.fromRGB(104, 180, 105),Color3.fromRGB(146, 184, 125),Color3.fromRGB(122, 142, 162),Color3.fromRGB(211, 205, 181),Color3.fromRGB(111, 105, 97),Color3.fromRGB(205, 234, 245),Color3.fromRGB(49, 47, 88),Color3.fromRGB(54, 61, 84)}
local names={"Broken","Red","Stone","Concrete","Heavy","Reinforced","Steel","Double","Industrial","Mega","Bronze","Silver","Golden","Titanium","Platinum","Emerald","Sapphire","Ruby","Diamond","Royal","Magnetic","Electric","Reactor","Plasma","Atomic","Ice","Frost","Glacier","Absolute Zero","Crystal Titan","Cyber","Neon","Quantum","Holographic","Void","Meteor","Galaxy","Black Hole","Infinity","Universal Destroyer"}
local initialDamage={20,34,55,86,132};local initialCost={0,90,330,900,2200}
local initialColor={Color3.fromRGB(159,99,49),Color3.fromRGB(186,76,43),Color3.fromRGB(105,120,135),Color3.fromRGB(173,177,172),Color3.fromRGB(99,145,176)}
local mats={Enum.Material.Wood,Enum.Material.Brick,Enum.Material.Slate,Enum.Material.Concrete,Enum.Material.Metal}
C.Rarities={"Common","Uncommon","Rare","Epic","Legendary","Mythic","Secret","Divine","Exclusive"}
C.Bricks={}
for i,n in ipairs(names) do
 local z=math.ceil(i/5);local tier=(i-1)%5+1;local base=initialDamage[tier];local cost=z==1 and initialCost[tier] or math.floor(C.ZoneCost[z]*(.10+tier*tier*.045))
 C.Bricks[i]={Name=n..(i==40 and "" or " Brick"),Zone=z,Tier=tier,Cost=cost,Damage=math.floor(base*7.5^(z-1)),Speed=100+tier*7+z*2,Color=initialColor[i] or Color3.fromHSV((z*.115+tier*.057)%1,.45+tier*.065,.78+tier*.04),Material=z==1 and mats[i] or (z>=7 and Enum.Material.Neon or mats[tier]),Rarity=C.Rarities[math.min(8,tier+math.floor((z-1)/3))],Crit=.04+tier*.02}
end
C.Windows={{HP=45,Reward=30,Name="Basic Glass"},{HP=85,Reward=55,Name="Double Glass"},{HP=145,Reward=95,Name="Reinforced Glass"}}
C.Windows[4]={HP=60,Reward=42,Name="Kitchen Window",Color=Color3.fromRGB(122,207,190)}
C.Windows[5]={HP=100,Reward=72,Name="Garden Window",Color=Color3.fromRGB(155,222,160)}
C.Windows[6]={HP=125,Reward=85,Name="Office Window",Color=Color3.fromRGB(116,168,239)}
C.Windows[7]={HP=165,Reward=120,Name="Tinted Glass",Color=Color3.fromRGB(94,116,165)}
C.Windows[8]={HP=190,Reward=145,Name="Garage Window",Color=Color3.fromRGB(197,218,231)}
C.Windows[9]={HP=220,Reward=180,Name="Crystal Window",Color=Color3.fromRGB(192,160,250)}
C.Windows[10]={HP=280,Reward=240,Name="Security Glass",Color=Color3.fromRGB(225,198,115)}
C.WindowNames={"Basic Glass","Reinforced Glass","Commercial Glass","Royal Crystal","Industrial Glass","Frozen Glass","Cyber Glass","Cosmic Glass"}
C.Pets={"Dog","Cat","Raccoon","Fox","Rabbit","Bulldog","Robot Dog","Urban Panther","Mechanical Eagle","Golden Lion","Diamond Cat","Royal Griffin","Industrial Robot","Steel Scorpion","Reactor Golem","Ice Wolf","Frost Yeti","Glacial Dragon","Cyber Fox","Neon Hydra","Quantum Dragon","Galaxy Cat","Cosmic Phoenix","Infinity Dragon"}
C.Mutations={"Golden","Frozen","Burning","Rainbow","Toxic","Electric","Galactic","Void","Divine","Corrupted","Prismatic","Glitched"}
C.Passes={Insurance={Id=0,Price=49},Strength={Id=0,Price=49},VIP={Id=0,Price=79},PetSlot={Id=0,Price=19},Loadout={Id=0,Price=39},Inventory={Id=0,Price=29},WindowPass={Id=0,Price=69}}
C.Products={CashSmall={Id=0,Cash=2500},CashLarge={Id=0,Cash=20000}}
C.AdminIds={} -- insert authorized numeric IDs for group-owned places
C.EventNames={"BRICK RAIN","GOLDEN NEIGHBORHOOD","WINDOW APOCALYPSE","METEOR BRICKS","MUTATION CHAOS","DIAMOND INVASION","GIANT BRICK EVENT","VOID TAKEOVER","BOSS RUSH","FINAL CHAOS"}
return C
