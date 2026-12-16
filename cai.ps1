# Bo cai Tro ly AI Xiaozhi cho loa Phicomm R1 - dung cho moi nguoi.
# Tu chay tu file "Cai Loa R1.bat". Khong can cai them gi, adb da di kem trong thu muc nay.
$ErrorActionPreference = 'Continue'
chcp 65001 > $null
$here = $PSScriptRoot
$adb = Join-Path $here 'adb.exe'
$apk = Join-Path $here 'LoaR1.apk'
$goi = 'click.xiaozhivn.loar1'
# Ung dung goc giu micro / nut bam: chi AN di (go cai dat se hien lai). EchoService (Bluetooth/AirPlay/DLNA) GIU NGUYEN.
$an = 'info.dourok.voicebot', 'com.phicomm.speaker.device', 'com.phicomm.speaker.airskill',
      'com.phicomm.speaker.otaservice', 'com.phicomm.speaker.exceptionreporter',
      'com.phicomm.speaker.bugreport', 'com.phicomm.speaker.productiontest', 'com.phicomm.speaker.systemtool'

function Doc($m, $c = 'White') { Write-Host $m -ForegroundColor $c }
function Loa($may, $lenh) { & $adb -s $may shell $lenh 2>$null }
. (Join-Path $here 'tim_loa.ps1')
GonCuaSo

Doc ''
Doc '==============================================================' Cyan
Doc '   CAI TRO LY AI XIAOZHI CHO LOA PHICOMM R1' Cyan
Doc '==============================================================' Cyan
Doc ''
Doc ' Chuan bi (chon 1 trong 2):' Yellow
Doc '  A) Loa DA vao WiFi nha: chi can may tinh noi cung WiFi do.'
Doc '  B) Loa moi: cam dien, cho khoi dong xong, giu nut tron tren dinh'
Doc '     loa ~6 giay den khi loa bao "da bat ket noi". Loa phat song WiFi'
Doc '     "Phicomm_R1_xxxx": cho may tinh noi vao song do (khong mat khau).'
Doc ''
Doc ' Bo cai se TU TIM loa va cai, khong can bam gi them.' Green

& $adb kill-server 2>$null | Out-Null
& $adb start-server 2>$null | Out-Null

$may = ChonLoa
$batDau = Get-Date
$ip = $may.Split(':')[0]
Doc ''
Doc " Da thay loa Phicomm R1 ($ip)." Green

# Chep APK vao loa roi cai (thu lai neu rot mang)
Loa $may 'settings put secure install_non_market_apps 1' | Out-Null
$ok = $false
for ($i = 1; $i -le 3; $i++) {
    Doc ' [1/3] Dang chep ung dung vao loa (khoang 20-40 giay)...'
    & $adb -s $may push $apk /data/local/tmp/LoaR1.apk 2>$null | Out-Null
    Doc ' [2/3] Dang cai (khoang 5-15 giay)...'
    $kq = (Loa $may '/system/bin/pm install -r /data/local/tmp/LoaR1.apk' | Out-String)
    if ($kq -match 'Success') { $ok = $true; break }
    Doc "  Lan $i chua duoc, thu lai..." Yellow
    # Rot mang thi noi lai
    & $adb connect $may 2>$null | Out-Null
    Start-Sleep 2
}
Loa $may 'rm /data/local/tmp/LoaR1.apk' | Out-Null
if (-not $ok) {
    & $adb kill-server 2>$null | Out-Null
    Doc ''
    Doc ' CAI CHUA THANH CONG. Loa van giu nguyen nhu cu. Hay thu lai tu dau.' Red
    exit 1
}

# An cac ung dung goc tranh micro/nut. Ghi lai de luc go hien lai; GIU danh sach cu
# (cai lai lan 2 thi ung dung da an tu truoc, khong duoc lam mat ghi chep).
Doc ' [3/3] Dang hoan tat...'
$luu = Join-Path $here 'da_an.txt'
$ds = @(if (Test-Path $luu) { Get-Content $luu | Where-Object { $_ } })
foreach ($a in $an) {
    $kq = (Loa $may "/system/bin/pm hide $a" | Out-String)
    if ($kq -match 'hidden state: true' -and $ds -notcontains $a) { $ds += $a }
}
if ($ds) { Set-Content -Path $luu -Value $ds -Encoding Ascii }

Loa $may "am start -n $goi/.may.ManHinh" | Out-Null
& $adb disconnect $may 2>$null | Out-Null
& $adb kill-server 2>$null | Out-Null
$giay = [int]((Get-Date) - $batDau).TotalSeconds

Doc ''
Doc '==============================================================' Green
Doc "   CAI XONG! (mat $giay giay)" Green
Doc '==============================================================' Green
Doc ''
Doc ' Mo trinh duyet tren dien thoai / may tinh (cung WiFi voi loa) va vao:' White
Doc "   http://${ip}:8088" Cyan
Doc ''
Doc ' Tai trang do:' White
Doc '  - Vao muc WiFi de cho loa ket noi WiFi nha ban.'
Doc '  - Loa doc ma 6 so / hien dia chi MAC: gui MAC cho admin de kich hoat.'
Doc '  - Noi "Hi Mimi" hoac bam nut tren dinh loa de noi chuyen.'
Doc ''
Doc ' (Neu vua cai qua song "Phicomm_R1_xxxx": vao muc WiFi cho loa vao mang nha,'
Doc '  sau do loa se co IP moi trong mang nha.)' DarkGray
Doc ''
