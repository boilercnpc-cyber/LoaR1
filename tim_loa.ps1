# Tim loa Phicomm R1 trong mang: quet song song cong 5555 tren cac mang may tinh dang noi
# (ca song "Phicomm_R1_xxxx" lan WiFi nha), roi hoi loa xem dung R1 khong. Mat khoang 1-3 giay.
# Dung chung cho cai.ps1 va go.ps1 (nap bang: . (Join-Path $PSScriptRoot 'tim_loa.ps1')).

function MangDangNoi {
    $ds = @()
    foreach ($nic in [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()) {
        if ($nic.OperationalStatus -ne 'Up' -or $nic.NetworkInterfaceType -eq 'Loopback') { continue }
        foreach ($u in $nic.GetIPProperties().UnicastAddresses) {
            if ($u.Address.AddressFamily -ne 'InterNetwork') { continue }
            $s = $u.Address.ToString()
            if ($s -like '169.254.*' -or $s -like '127.*') { continue }
            $p = $s.Split('.')
            $ds += "$($p[0]).$($p[1]).$($p[2])"
        }
    }
    $ds | Select-Object -Unique
}

# Tra ve cac IP dang mo cong 5555 (thu ca loat cung luc, cho toi da $ms mili giay)
function CongMo($ips, $ms = 700) {
    $thu = foreach ($ip in $ips) {
        $c = New-Object System.Net.Sockets.TcpClient
        try { [pscustomobject]@{ ip = $ip; c = $c; ar = $c.BeginConnect($ip, 5555, $null, $null) } } catch { $c.Close() }
    }
    $han = [DateTime]::Now.AddMilliseconds($ms)
    while ([DateTime]::Now -lt $han -and ($thu | Where-Object { -not $_.ar.IsCompleted })) { Start-Sleep -Milliseconds 50 }
    foreach ($t in $thu) {
        if ($t.ar.IsCompleted) { try { $t.c.EndConnect($t.ar); $t.ip } catch {} }
        $t.c.Close()
    }
}

# Noi adb toi 1 IP, tra ve "ip:5555" neu dung loa Phicomm R1, khong thi $null
function NoiLoa($ip) {
    $may = "${ip}:5555"
    for ($i = 1; $i -le 3; $i++) {
        & $adb connect $may 2>$null | Out-Null
        $st = (& $adb -s $may get-state 2>$null | Out-String).Trim()
        if ($st -eq 'device') {
            $model = (& $adb -s $may shell getprop ro.product.model 2>$null | Out-String).Trim()
            $host1 = (& $adb -s $may shell getprop ro.build.host 2>$null | Out-String).Trim()
            if ($host1 -match 'phicomm' -or $model -match 'rk322x') { return $may }
            break
        }
        Start-Sleep -Milliseconds 500
    }
    & $adb disconnect $may 2>$null | Out-Null
    return $null
}

# Tim tat ca loa R1 dang thay duoc. Tra ve danh sach "ip:5555".
function TimLoa {
    $ips = foreach ($m in MangDangNoi) { 1..254 | ForEach-Object { "$m.$_" } }
    if (-not $ips) { return @() }
    $mo = @(CongMo $ips)
    # Mang cham: thu them 1 lan cho lau hon
    if (-not $mo) { $mo = @(CongMo $ips 1500) }
    @(foreach ($ip in $mo) { NoiLoa $ip })
}

# Tu tim lien tuc cho toi khi thay loa (khong can bam phim). Nguoi dung van co the go IP
# bat cu luc nao. Tra ve "ip:5555".
function ChonLoa {
    Doc ''
    Doc ' Dang tim loa trong mang...'
    $lan = 0
    while ($true) {
        $ds = @(TimLoa | Where-Object { $_ })
        if ($ds.Count -eq 1) { return $ds[0] }
        if ($ds.Count -gt 1) {
            Doc ''
            Doc ' Thay nhieu loa Phicomm R1:' Yellow
            for ($i = 0; $i -lt $ds.Count; $i++) {
                $mac = (& $adb -s $ds[$i] shell cat /sys/class/net/wlan0/address 2>$null | Out-String).Trim()
                Doc "   $($i + 1)) $($ds[$i].Split(':')[0])   MAC $mac"
            }
            $so = (Read-Host ' Go so thu tu loa can cai').Trim()
            if ($so -match '^\d+$' -and [int]$so -ge 1 -and [int]$so -le $ds.Count) { return $ds[[int]$so - 1] }
            continue
        }
        $lan++
        if ($lan -eq 1) {
            Doc ''
            Doc ' Chua thay loa, bo cai dang tu tim lai lien tuc...' Yellow
            Doc ' - Loa moi: giu nut tron tren dinh loa ~6 giay, roi cho may tinh noi song "Phicomm_R1_xxxx".'
            Doc ' - Loa da vao WiFi nha: may tinh phai noi cung WiFi do.'
            Doc ' - Neu biet IP loa: go IP roi bam Enter.' DarkGray
        }
        # Cho 3 giay roi tim lai; trong luc cho ma nguoi dung go phim thi doc IP
        $han = [DateTime]::Now.AddSeconds(3)
        while ([DateTime]::Now -lt $han) {
            $phim = $false
            try { $phim = [Console]::KeyAvailable } catch {}
            if ($phim) {
                $ip = (Read-Host ' IP loa').Trim()
                if ($ip) {
                    $may = NoiLoa $ip
                    if ($may) { return $may }
                    Doc " Dia chi $ip khong phai loa Phicomm R1 hoac khong noi duoc. Van dang tu tim..." Red
                }
                break
            }
            Start-Sleep -Milliseconds 200
        }
    }
}

# Cua so bo cai: gon vao goc trai man hinh cho de nhin (khong doi kich thuoc)
try {
    Add-Type -Namespace LoaR1 -Name CuaSo -ErrorAction Stop -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern System.IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr h, out KhungCs r);
[DllImport("user32.dll")] public static extern bool MoveWindow(System.IntPtr h, int x, int y, int w, int c, bool ve);
public struct KhungCs { public int Trai, Tren, Phai, Duoi; }
'@
} catch {}

function KhungCuaSo {
    try {
        $r = New-Object LoaR1.CuaSo+KhungCs
        if ([LoaR1.CuaSo]::GetWindowRect([LoaR1.CuaSo]::GetConsoleWindow(), [ref]$r)) { return $r }
    } catch {}
    return $null
}

function GonCuaSo {
    $r = KhungCuaSo
    if ($r) { [void][LoaR1.CuaSo]::MoveWindow([LoaR1.CuaSo]::GetConsoleWindow(), 30, 100, $r.Phai - $r.Trai, $r.Duoi - $r.Tren, $true) }
}

# Hop hoi Co/Khong (bam chuot duoc, luon noi len tren cung, hien giua cua so bo cai)
function HoiCoKhong($noiDung, $tieuDe) {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $f = New-Object System.Windows.Forms.Form
    $f.Text = $tieuDe
    $f.TopMost = $true
    $f.FormBorderStyle = 'FixedDialog'
    $f.MaximizeBox = $false
    $f.MinimizeBox = $false
    $f.StartPosition = 'Manual'
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $f.ClientSize = New-Object System.Drawing.Size(400, 140)
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $noiDung
    $l.Location = New-Object System.Drawing.Point(18, 16)
    $l.Size = New-Object System.Drawing.Size(370, 70)
    $co = New-Object System.Windows.Forms.Button
    $co.Text = 'Co'
    $co.DialogResult = 'Yes'
    $co.Location = New-Object System.Drawing.Point(190, 94)
    $co.Size = New-Object System.Drawing.Size(92, 32)
    $kh = New-Object System.Windows.Forms.Button
    $kh.Text = 'Khong'
    $kh.DialogResult = 'No'
    $kh.Location = New-Object System.Drawing.Point(292, 94)
    $kh.Size = New-Object System.Drawing.Size(92, 32)
    $f.Controls.AddRange(@($l, $co, $kh))
    $f.AcceptButton = $kh   # bam Enter nham thi KHONG go
    $f.CancelButton = $kh
    $r = KhungCuaSo
    if ($r) {
        $f.Location = New-Object System.Drawing.Point([int](($r.Trai + $r.Phai) / 2 - $f.Width / 2), [int](($r.Tren + $r.Duoi) / 2 - $f.Height / 2))
    } else { $f.StartPosition = 'CenterScreen' }
    $kq = $f.ShowDialog()
    $f.Dispose()
    return $kq -eq 'Yes'
}
