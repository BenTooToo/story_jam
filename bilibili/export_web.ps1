# 导出 B 站（Toy）网页版并打包（Windows 版，和 export_web.sh 做的事一样）。
#
#   powershell -ExecutionPolicy Bypass -File bilibili\export_web.ps1 -Godot "D:\Godot\Godot_v4.7-stable_win64_console.exe"
#
# -Godot：Godot 4.7 的 exe（用带 _console 的那个，能看到导出日志）。不填就用环境变量 GODOT，再不行就找 PATH 里的 godot。
# -Dest ：导出到哪里，默认「桌面\story_jam导出\B站版」。不放进工程目录，免得被 Godot 当成资源导入。
# 生成 Dest 下的 story_jam_web\ 和 story_jam_web.zip，上传 Toy 用这个 zip（index.html 在压缩包根目录）。
# 第一次用要在 Godot 编辑器里装好 Web 导出模板（编辑器 → 管理导出模板）。
# 每次发版先改 bilibili\VERSION。
param(
	[string]$Godot = $env:GODOT,
	[string]$Dest = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'story_jam导出\B站版')
)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot

if (-not $Godot) {
	$found = Get-Command godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
	if (-not $found) {
		throw '找不到 Godot：用 -Godot "...\Godot_v4.7-stable_win64_console.exe" 指定，或者设环境变量 GODOT。'
	}
	$Godot = $found.Source
}

$Out = Join-Path $Dest 'story_jam_web'
$Zip = Join-Path $Dest 'story_jam_web.zip'
if (Test-Path $Out) { Remove-Item -Recurse -Force $Out }
New-Item -ItemType Directory -Force -Path $Out | Out-Null

& $Godot --headless --path $Root --export-release 'Web' (Join-Path $Out 'index.html')
if ($LASTEXITCODE -ne 0) { throw "Godot 导出失败（退出码 $LASTEXITCODE）" }
if (-not (Test-Path (Join-Path $Out 'index.wasm'))) { throw '没导出 index.wasm：Web 导出模板装了吗？' }

# 加载画面、选线界面左上角的版本号：VERSION + 导出时间（北京时间）
$utf8 = New-Object System.Text.UTF8Encoding($false)
$ver = ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'VERSION'))).Trim()
$now = [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTime]::UtcNow, 'China Standard Time')
$version = "v$ver · " + $now.ToString('MM.dd HH:mm')
$html = Join-Path $Out 'index.html'
[IO.File]::WriteAllText($html, ([IO.File]::ReadAllText($html, $utf8)).Replace('__GAME_VERSION__', $version), $utf8)

# 加载画面用的标题画面
Copy-Item (Join-Path $PSScriptRoot 'splash.png') (Join-Path $Out 'splash.png')

# 引擎 gzip 成 index.wasm.gz.bin（Toy 的 CDN 对 .wasm 不压缩），shell.html 会边下边解压；原文件留着给老浏览器兜底
$src = [IO.File]::OpenRead((Join-Path $Out 'index.wasm'))
$dst = [IO.File]::Create((Join-Path $Out 'index.wasm.gz.bin'))
$gz = New-Object IO.Compression.GZipStream($dst, [IO.Compression.CompressionLevel]::Optimal)
$src.CopyTo($gz)
$gz.Dispose(); $dst.Dispose(); $src.Dispose()

if (Test-Path $Zip) { Remove-Item -Force $Zip }
Compress-Archive -Path (Join-Path $Out '*') -DestinationPath $Zip

Get-ChildItem $Out | Format-Table Name, @{ n = 'MB'; e = { [math]::Round($_.Length / 1MB, 2) } }
$mb = [math]::Round((Get-Item $Zip).Length / 1MB, 1)
Write-Host "zip: $Zip  ($mb MB)"
if ($mb -gt 50) {
	Write-Warning 'zip 超过 50MB：Toy 默认最大 50MB，要先在发布平台【创作者设置】申请更大包体。'
}
