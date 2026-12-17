$ErrorActionPreference='Stop'
$repo='https://github.com/ZheyaoWu/godot-together.git'
function Invoke-GameGit {
    & git @args
    if ($LASTEXITCODE -ne 0) { throw 'Git 操作未完成，请检查登录状态及网络。' }
}
$mode=Read-Host '1 发布草缸   2 发布戴戴的游戏   3 下载草缸   4 下载戴戴的游戏'
if ($mode -notin '1','2','3','4') { return }
$game=if ($mode -in '1','3') {'aquarium'} else {'daidai'}
$dest=Join-Path ([Environment]::GetFolderPath('MyDocuments')) ('GameRoom\'+$game+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
if ($mode -in '3','4') {
    Invoke-GameGit clone --depth 1 $repo $dest
    $folder=Join-Path $dest $game
    if (!(Test-Path -LiteralPath "$folder\project.godot")) {throw '这款游戏还没有发布。'}
    Write-Host "请在 Godot 导入 $folder\project.godot ，按 F5 试玩。"
    Invoke-Item -LiteralPath $folder
    return
}
$src=(Read-Host '请粘贴包含 project.godot 的游戏目录').Trim('"')
$src=(Resolve-Path -LiteralPath $src).Path
if (!(Test-Path -LiteralPath "$src\project.godot" -PathType Leaf)) { throw '没有找到 project.godot。' }
$msg=Read-Host '这次更新了什么'
if (!$msg.Trim()) {return}
$stage=Join-Path $env:TEMP ('godot-share-'+[guid]::NewGuid().ToString('N'))
Invoke-GameGit clone --depth 1 --no-checkout $repo $stage
Set-Location -LiteralPath $stage
Invoke-GameGit read-tree HEAD
Invoke-GameGit checkout HEAD -- .gitignore
robocopy $src "$stage\$game" /E /XJ /SL /XD .git .godot .import /XF .git .gitignore .gitattributes /R:1 /W:1 /NFL /NDL /NJH /NJS
if ($LASTEXITCODE -ge 8) {throw '未能完整复制，已停止发布。'}
Invoke-GameGit add -A -- $game
git diff --cached --quiet
if ($LASTEXITCODE -eq 0) {Write-Host '没有新改动。';return}
Invoke-GameGit -c core.quotepath=false diff --cached --name-status
if ((Read-Host "确认发布 $game 到双人私有仓库？输入 Y") -ne 'Y') {return}
Invoke-GameGit -c "user.name=$game" -c "user.email=$game@users.noreply.github.com" commit -m "$game - $msg"
Invoke-GameGit push origin HEAD:main
Write-Host '已发布，对方可以下载最新试玩版。'

