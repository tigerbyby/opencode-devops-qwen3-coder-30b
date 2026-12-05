param([switch]$NonInteractive)
$ErrorActionPreference="Stop"; $Dir=$PSScriptRoot; $Dst=Join-Path $HOME ".config\opencode"; $V=@{}
if(Test-Path "$Dir\.env"){Get-Content "$Dir\.env"|?{$_ -match "=" -and $_ -notmatch "^#"}|%{$p=$_ -split "=",2;$V[$p[0]]=$p[1]}}
$Out=@(); Get-Content "$Dir\.env.example"|%{
  if([string]::IsNullOrWhiteSpace($_) -or $_ -match "^#"){$Out+=$_;return}
  $p=$_ -split "=",2;$k=$p[0];$d=$p[1].Replace("/home/user",$HOME.Replace("\","/"));$c=if($V[$k]){$V[$k]}else{$d}
  $val=if(-not $NonInteractive){$i=Read-Host "$k [$c]";if($i){$i}else{$c}}else{$c};$V[$k]=$val;$Out+="$k=$val"
}; $Out|Set-Content "$Dir\.env" -Encoding UTF8
Get-ChildItem "$Dir\template" -Recurse|%{
  $t=Join-Path $Dst $_.FullName.Substring("$Dir\template".Length)
  if($_.PSIsContainer){New-Item $t -ItemType Directory -Force|Out-Null}
  else{$txt=Get-Content $_.FullName -Raw -Encoding UTF8;$V.Keys|%{$txt=$txt.Replace("{{$_}}",$V[$_])};[IO.File]::WriteAllText($t,$txt)}
}; Write-Host "✅ Установлено в $Dst"
