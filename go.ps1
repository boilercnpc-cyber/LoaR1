# Go Tro ly AI, tra loa ve nhu cu (hien lai cac ung dung goc da an).
$ErrorActionPreference = 'Continue'
chcp 65001 > $null
$here = $PSScriptRoot
$adb = Join-Path $here 'adb.exe'
$goi = 'click.xiaozhivn.loar1'
function Doc($m, $c = 'White') { Write-Host $m -ForegroundColor $c }
function Loa($may, $lenh) { & $adb -s $may shell $lenh 2>$null }
. (Join-Path $here 'tim_loa.ps1')
GonCuaSo

Doc ''
Doc ' GO TRO LY AI XIAOZHI KHOI LOA' Cyan
Doc ''
Doc ' May tinh can noi cung WiFi voi loa (hoac dang noi song "Phicomm_R1_xxxx").' Yellow
& $adb kill-server 2>$null | Out-Null
& $adb start-server 2>$null | Out-Null
$may = ChonLoa
$ip = $may.Split(':')[0]
Doc ''
Doc " Da thay loa Phicomm R1 ($ip)." Green
if (-not (HoiCoKhong "Go Tro ly AI khoi loa $ip va tra loa ve nhu cu?`n`nLoa se tu khoi dong lai." 'Go cai dat loa R1')) {
    & $adb disconnect $may 2>$null | Out-Null
    & $adb kill-server 2>$null | Out-Null
    Doc ' Da huy, khong go gi ca.' Yellow
    exit 0
}
Doc ' Dang go...'

Loa $may "/system/bin/pm uninstall $goi" | Out-Null
# Hien lai ca danh sach mac dinh lan ghi chep cu (ung dung khong co thi bo qua)
$ds = @('info.dourok.voicebot', 'com.phicomm.speaker.device', 'com.phicomm.speaker.airskill',
        'com.phicomm.speaker.otaservice', 'com.phicomm.speaker.exceptionreporter',
        'com.phicomm.speaker.bugreport', 'com.phicomm.speaker.productiontest', 'com.phicomm.speaker.systemtool')
$luu = Join-Path $here 'da_an.txt'
if (Test-Path $luu) { $ds += Get-Content $luu | Where-Object { $_ } }
foreach ($a in ($ds | Select-Object -Unique)) { Loa $may "/system/bin/pm unhide $a" | Out-Null }
Remove-Item $luu -ErrorAction SilentlyContinue
Loa $may 'reboot' | Out-Null
& $adb disconnect $may 2>$null | Out-Null
& $adb kill-server 2>$null | Out-Null
Doc ''
Doc ' Da go. Loa dang khoi dong lai ve nhu cu.' Green
