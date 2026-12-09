# 把源码打包成 zip，方便拷到 Mac / 上传 GitHub
$ErrorActionPreference = 'Stop'
$src = 'D:\A\work\xiaomiao_ios'
$dst = 'D:\A\work\xiaomiao_ios_src.zip'
if (Test-Path $dst) { Remove-Item $dst }
$tmp = Join-Path $env:TEMP ('xmp_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
robocopy $src $tmp /E /XD build .dart_tool .git /NFL /NDL /NJH /NJS /NP | Out-Null
Compress-Archive -Path (Join-Path $tmp '*') -DestinationPath $dst -CompressionLevel Optimal
Remove-Item $tmp -Recurse -Force
Get-Item $dst | Select-Object FullName, @{n='MB';e={[math]::Round($_.Length/1MB,2)}}
