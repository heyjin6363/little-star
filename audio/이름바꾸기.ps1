# AI 음성 서비스에서 받은 mp3 파일들을, 앱이 쓰는 이름으로 한꺼번에 바꿔 주는 도우미
#
# 쓰는 법 (PowerShell에서):
#   1) 미리보기:  .\이름바꾸기.ps1 -Folder 낱말 -From "C:\Users\...\Downloads\낱말"
#   2) 실제 복사: .\이름바꾸기.ps1 -Folder 낱말 -From "C:\Users\...\Downloads\낱말" -Run
#
# - 받은 파일은 이름 속 숫자 순서(1, 2, 3 ...)대로 '목록-낱말.txt'의 줄 순서와 짝지어요.
# - 받은 파일은 지우지 않고, audio\낱말 폴더로 '복사'만 해요.
param(
  [Parameter(Mandatory = $true)][ValidateSet('낱말', '자모', '문장')][string]$Folder,
  [Parameter(Mandatory = $true)][string]$From,
  [switch]$Run
)
$root = $PSScriptRoot
$rows = @(Import-Csv (Join-Path $root '목록.csv') -Encoding UTF8 | Where-Object { $_.'폴더' -eq $Folder })
$files = @(Get-ChildItem -LiteralPath $From -File | Where-Object { $_.Extension -ieq '.mp3' } |
  Sort-Object @{ Expression = { $m = [regex]::Match($_.BaseName, '\d+'); if ($m.Success) { [int]$m.Value } else { 0 } } }, Name)

Write-Host ("목록 '{0}': {1}줄 / 받은 mp3 파일: {2}개" -f $Folder, $rows.Count, $files.Count)
if ($files.Count -ne $rows.Count) {
  Write-Host '개수가 달라요. 목록의 모든 줄을 파일로 받았는지 확인해 주세요. (mp3 파일만 세요)' -ForegroundColor Yellow
  if ($files.Count -eq 0) { exit 1 }
}
$n = [Math]::Min($files.Count, $rows.Count)
$plan = for ($i = 0; $i -lt $n; $i++) {
  [pscustomobject]@{ '순서' = $i + 1; '받은 파일' = $files[$i].Name; '읽을 말' = $rows[$i].'읽을 말'; '새 이름' = $rows[$i].'파일 이름' + '.mp3' }
}
$plan | Format-Table -AutoSize | Out-String -Width 200 | Write-Host

if (-not $Run) {
  Write-Host '미리보기만 했어요. 짝이 맞으면 끝에 -Run 을 붙여 다시 실행하세요.' -ForegroundColor Cyan
  exit 0
}
$dest = Join-Path $root $Folder
New-Item -ItemType Directory -Force $dest | Out-Null
for ($i = 0; $i -lt $n; $i++) {
  Copy-Item -LiteralPath $files[$i].FullName -Destination (Join-Path $dest ($rows[$i].'파일 이름' + '.mp3')) -Force
}
Write-Host ("{0}개 파일을 {1} 폴더에 넣었어요. 앱의 설정 화면에서 '소리 파일' 숫자를 확인해 보세요." -f $n, $dest) -ForegroundColor Green
