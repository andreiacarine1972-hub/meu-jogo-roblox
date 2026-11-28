$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
[xml]$xml=Get-Content -Raw -LiteralPath 'backups\Original_V2.rbxlx'
function AddSource($parent,$class,$name,$file,$ref) {
  $item=$xml.CreateElement('Item');$item.SetAttribute('class',$class);$item.SetAttribute('referent',$ref)
  $props=$xml.CreateElement('Properties');[void]$item.AppendChild($props)
  $n=$xml.CreateElement('string');$n.SetAttribute('name','Name');$n.InnerText=$name;[void]$props.AppendChild($n)
  $s=$xml.CreateElement('ProtectedString');$s.SetAttribute('name','Source');$s.InnerText=[IO.File]::ReadAllText((Join-Path $PSScriptRoot $file));[void]$props.AppendChild($s)
  [void]$parent.AppendChild($item)
}
$rs=$xml.SelectSingleNode('//Item[@class="ReplicatedStorage"]')
$ss=$xml.SelectSingleNode('//Item[@class="ServerScriptService"]')
$sp=$xml.SelectSingleNode('//Item[@class="StarterPlayerScripts"]')
foreach($n in @($rs,$ss,$sp)){foreach($old in @($n.SelectNodes('Item[Properties/ProtectedString]'))){[void]$n.RemoveChild($old)}}
$i=100
foreach($name in @('Config','Progression','Art','AnimationClips','AnimationController')){AddSource $rs 'ModuleScript' $name ($name+'.lua') ('RBXV3'+$i);$i++}
AddSource $ss 'Script' 'BrickGame' 'Game.server.lua' 'RBXV3200'
AddSource $sp 'LocalScript' 'BrickClient' 'Game.client.lua' 'RBXV3201'
$out=Join-Path $PSScriptRoot 'builds\Throw_A_Brick_Through_The_Window.rbxlx'
$xml.Save($out)
[xml]$check=Get-Content -Raw -LiteralPath $out
if($check.SelectNodes('//Item[Properties/ProtectedString]').Count -ne 7){throw 'Source count mismatch'}
$check.SelectNodes('//Item[Properties/ProtectedString]') | ForEach-Object { Write-Output ($_.class+' '+$_.SelectSingleNode('Properties/string[@name="Name"]').InnerText) }
Get-Item $out | Select-Object FullName,Length