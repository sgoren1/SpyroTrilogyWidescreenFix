<#
  SpyroUltrawide_Launcher.ps1  (v3)  -  21:9 launcher for Spyro Reignited Trilogy (Steam)

  Small window that launches the game and applies, in the game's MEMORY only, the same
  fixes as the Flawless Widescreen script (BBFix1, BBFix2, FOV):
   BB1  (1 byte)    camera: ignore the forced 16:9 rectangle (bConstrainAspectRatio)
   BB2  (15 bytes)  game area fixed at 1920 wide: size neutralized (same rule as FWS)
   FOV  (72 bytes)  "Hor+" field of view (16:9 vertical view kept, image widened on the
                    sides) + live "extra field of view" setting.
                       A = width/height ; Y = min(A, 16/9) * s ; X = Y / A ; s = 1/(1+extra)
  Nothing is written to the game folder, no network access. The checkboxes apply or
  remove the fixes live. Before every write, the script checks that the bytes are exactly
  the expected ones; otherwise it touches nothing.
  Files created next to the script: SpyroUltrawide.log (log), SpyroUltrawide.json (settings).

  -Auto : no window. Waits for the game (5 min max), applies the saved settings
          (SpyroUltrawide.json), keeps watching them, then exits with the game.
          Used by Spyro_Auto.bat from the Steam launch options.
#>
param([switch]$Auto)
$ErrorActionPreference = 'Stop'
$Here        = $PSScriptRoot
$LogFile     = Join-Path $Here 'SpyroUltrawide.log'
$CfgFile     = Join-Path $Here 'SpyroUltrawide.json'
$SteamAppId  = 996580
$ProcessName = 'Spyro-Win64-Shipping'
$IniPath     = Join-Path $env:LOCALAPPDATA 'Falcon\Saved\Config\WindowsNoEditor\Engine.ini'
$OldIniLine  = 'AspectRatioAxisConstraint=AspectRatio_MaintainYFOV'   # added by v1
$FovMinusBb1 = 0xCF       # expected distance between BB1 and FOV (same engine function)
$FovScaleOff = 0x38       # offset of the s factor inside the 72-byte FOV patch

$AllDefs = @(
    [pscustomobject]@{ Name='BB1'; Group='bars'
        Sig ='F6 41 2C 01 49 8B D9'; Off=3
        Orig='01'; New='00' },
    [pscustomobject]@{ Name='BB2'; Group='bars'
        Sig ='74 0F F2 0F 10 41 08 F2 0F 11 03 48 83 C4 20 5B C3 F2 0F 10 05 ?? ?? ?? ?? F2 0F 11 03 48 83 C4 20 5B C3'; Off=2
        Orig='F2 0F 10 41 08 F2 0F 11 03 48 83 C4 20 5B C3'
        New ='F2 0F 10 41 08 81 79 08 00 00 F0 44 75 09 90' },
    [pscustomobject]@{ Name='FOV'; Group='fov'
        Sig ='3B C1 7E 05 80 3A 02 74 26 80 3A 01 74 21 80 7F 30 01 74 1B 66 44 0F 6E D1 44 0F 28 DF 66 0F 6E C0 45 0F 5B D2 0F 5B C0 F3 44 0F 5E D0 EB 19 66 44 0F 6E D8 44 0F 28 D7 66 0F 6E C1 45 0F 5B DB 0F 5B C0 F3 44 0F 5E D8'; Off=0
        Orig='3B C1 7E 05 80 3A 02 74 26 80 3A 01 74 21 80 7F 30 01 74 1B 66 44 0F 6E D1 44 0F 28 DF 66 0F 6E C0 45 0F 5B D2 0F 5B C0 F3 44 0F 5E D0 EB 19 66 44 0F 6E D8 44 0F 28 D7 66 0F 6E C1 45 0F 5B DB 0F 5B C0 F3 44 0F 5E D8'
        New ='F3 0F 2A C0 F3 0F 2A C9 F3 0F 5E C1 44 0F 28 D8 80 7F 30 01 74 12 F3 44 0F 5D 1D 15 00 00 00 F3 44 0F 59 1D 10 00 00 00 45 0F 28 D3 F3 44 0F 5E D0 EB 15 CC 39 8E E3 3F 00 00 80 3F CC CC CC CC CC CC CC CC CC CC CC CC' }
)

# ---------------------------------------------------------------- helpers
function HexToBytes([string]$s) { [byte[]]@($s.Split(' ', [StringSplitOptions]::RemoveEmptyEntries) | ForEach-Object { [Convert]::ToByte($_, 16) }) }
function SigMask([string]$s)    { [bool[]]@($s.Split(' ', [StringSplitOptions]::RemoveEmptyEntries) | ForEach-Object { $_ -ne '??' }) }
function SigBytes([string]$s)   { [byte[]]@($s.Split(' ', [StringSplitOptions]::RemoveEmptyEntries) | ForEach-Object { if ($_ -eq '??') { 0 } else { [Convert]::ToByte($_, 16) } }) }
function SameBytes([byte[]]$a, [byte[]]$b, [int]$skipFrom = -1, [int]$skipLen = 0) {
    if ($null -eq $a -or $null -eq $b -or $a.Length -ne $b.Length) { return $false }
    for ($i = 0; $i -lt $a.Length; $i++) {
        if ($skipFrom -ge 0 -and $i -ge $skipFrom -and $i -lt ($skipFrom + $skipLen)) { continue }
        if ($a[$i] -ne $b[$i]) { return $false }
    }
    return $true
}

function Log([string]$msg) {
    $line = '{0:HH:mm:ss}  {1}' -f (Get-Date), $msg
    try { Add-Content -Path $LogFile -Value $line -Encoding UTF8 } catch { }
    if ($script:txtLog) { $script:txtLog.AppendText($line + "`r`n") }
}

function Load-Config {
    $c = [pscustomobject]@{ Bars = $true; Fov = $true; Extra = 30 }   # defaults: bars removed, Hor+, +30 % extra FOV
    try {
        if (Test-Path $CfgFile) {
            $j = Get-Content -Raw -Path $CfgFile | ConvertFrom-Json
            if ($null -ne $j.Bars)  { $c.Bars  = [bool]$j.Bars }
            if ($null -ne $j.Fov)   { $c.Fov   = [bool]$j.Fov }
            if ($null -ne $j.Extra) { $c.Extra = [Math]::Max(0, [Math]::Min(30, [int]$j.Extra)) }
        }
    } catch { }
    return $c
}
function Save-Config {
    try { $script:Want | ConvertTo-Json | Set-Content -Path $CfgFile -Encoding UTF8 } catch { }
}

function Remove-OldIniLine {
    try {
        if (-not (Test-Path $IniPath)) { return }
        $lines = [System.IO.File]::ReadAllLines($IniPath)
        $kept  = @($lines | Where-Object { $_.Trim() -ne $OldIniLine })
        if ($kept.Count -ne $lines.Count) {
            [System.IO.File]::WriteAllLines($IniPath, [string[]]$kept, (New-Object System.Text.UTF8Encoding($false)))
            Log 'Engine.ini: removed the line added by v1 (no longer needed).'
        }
    } catch { Log ("Engine.ini: could not read it ({0})." -f $_.Exception.Message) }
}

# ---------------------------------------------------------------- patches
function FovBytes([int]$extraPct) {
    [byte[]]$b = HexToBytes $AllDefs[2].New
    $s = [float](1.0 / (1.0 + $extraPct / 100.0))
    [Array]::Copy([BitConverter]::GetBytes($s), 0, $b, $FovScaleOff, 4)
    return ,$b
}
function Is-Patched($def, [byte[]]$cur) {
    if ($def.Name -eq 'FOV') { return (SameBytes $cur (HexToBytes $def.New) $FovScaleOff 4) }
    return (SameBytes $cur (HexToBytes $def.New))
}
function Wanted($def) {
    if ($def.Group -eq 'bars') {
        if ($script:Want.Bars) { return ,(HexToBytes $def.New) } else { return ,(HexToBytes $def.Orig) }
    }
    if ($script:Want.Fov) { return ,(FovBytes $script:Want.Extra) } else { return ,(HexToBytes $def.Orig) }
}

function Find-Patches($proc, $h) {
    try { $proc.Refresh(); $mod = $proc.MainModule } catch { return $null }
    $base = [long]$mod.BaseAddress; $end = $base + $mod.ModuleMemorySize
    $found = @()
    foreach ($d in $AllDefs) {
        $hits = [SpyroMem3]::Find($h, $base, $end, (SigBytes $d.Sig), (SigMask $d.Sig))
        if ($hits.Count -eq 0) { return $null }
        if ($hits.Count -gt 1) { throw ("{0}: sequence found {1} times (1 expected). Nothing modified." -f $d.Name, $hits.Count) }
        $found += [pscustomobject]@{ Def = $d; Addr = [long]($hits[0] + $d.Off); Rva = [long]($hits[0] + $d.Off - $base) }
    }
    if (($found[2].Addr - ($found[0].Addr - 3)) -ne $FovMinusBb1) {
        throw "BB1 and FOV are not at the expected distance: unexpected game version. Nothing modified."
    }
    return ,$found
}

# Puts the game's memory in the state requested by the settings.
function Sync-Patches($h) {
    $todo = @()
    foreach ($p in $script:Found) {
        $wantBytes = Wanted $p.Def
        $cur  = [SpyroMem3]::Read($h, $p.Addr, $wantBytes.Length)
        if ($null -eq $cur) { throw ("{0}: read failed." -f $p.Def.Name) }
        if (SameBytes $cur $wantBytes) { continue }
        if (-not ((SameBytes $cur (HexToBytes $p.Def.Orig)) -or (Is-Patched $p.Def $cur))) {
            throw ("{0}: unexpected bytes at 0x{1:X}. Nothing modified." -f $p.Def.Name, $p.Addr)
        }
        $todo += [pscustomobject]@{ P = $p; Data = $wantBytes; ToOrig = (SameBytes $wantBytes (HexToBytes $p.Def.Orig)) }
    }
    if ($todo.Count -eq 0) { return }
    [void][SpyroMem3]::Suspend($h)       # game paused for a few milliseconds during the write
    try {
        foreach ($t in $todo) {
            $err = [SpyroMem3]::Write($h, $t.P.Addr, $t.Data)
            if ($err) { throw ("{0}: {1}" -f $t.P.Def.Name, $err) }
        }
    } finally { [void][SpyroMem3]::Resume($h) }
    foreach ($t in $todo) {
        $what = if ($t.ToOrig) { "restored to original" } elseif ($t.P.Def.Name -eq 'FOV') { "applied (+{0} %)" -f $script:Want.Extra } else { 'applied' }
        Log ("{0} {1}." -f $t.P.Def.Name, $what)
    }
}

function Set-Status([string]$text, [string]$color) {
    if (-not $script:lblStatus) { return }
    $script:lblStatus.Text = $text
    $script:lblStatus.ForeColor = [System.Drawing.Color]::FromName($color)
}

function Tick {
    $procs = @(Get-Process -Name $ProcessName -ErrorAction SilentlyContinue)
    if ($procs.Count -eq 0) {
        if ($script:GamePid) { Log 'Game closed.' }
        $script:GamePid = $null; $script:Found = $null; $script:Broken = $false
        if ($script:btnLaunch) { $script:btnLaunch.Enabled = $true }
        Set-Status 'Game: not running' 'DimGray'
        return
    }
    $proc = $procs[0]
    if ($script:btnLaunch) { $script:btnLaunch.Enabled = $false }
    if ($proc.Id -ne $script:GamePid) {
        $script:GamePid = $proc.Id; $script:Found = $null; $script:Broken = $false; $script:FirstSeen = Get-Date
        Log ("Game detected (PID {0}). Searching for sequences..." -f $proc.Id)
        Set-Status 'Game: starting, searching for sequences...' 'DarkOrange'
    }
    if ($script:Broken) { return }
    $h = [SpyroMem3]::Open($proc.Id)
    if ($h -eq [IntPtr]::Zero) {
        Log "Cannot open the game process. If the game runs as administrator, run this launcher as administrator too."
        $script:Broken = $true; Set-Status "Error: access to the game denied (see log)" 'Firebrick'; return
    }
    try {
        if ($null -eq $script:Found) {
            $f = Find-Patches $proc $h
            if ($null -eq $f) {
                if (((Get-Date) - $script:FirstSeen).TotalSeconds -gt 120) {
                    Log "Sequences not found after 2 minutes: different game version. Nothing was modified."
                    $script:Broken = $true; Set-Status 'Unrecognized game version: nothing modified' 'Firebrick'
                }
                return
            }
            $script:Found = $f
            foreach ($p in $f) { Log ("  {0,-3} found at +0x{1:X}" -f $p.Def.Name, $p.Rva) }
        }
        Sync-Patches $h
        $bars = if ($script:Want.Bars) { 'removed' } else { 'original' }
        $fov  = if ($script:Want.Fov) { "Hor+ (+{0} %)" -f $script:Want.Extra } else { 'original' }
        Set-Status ("Game: running  -  black bars: {0}  -  field of view: {1}" -f $bars, $fov) 'ForestGreen'
    } catch {
        Log $_.Exception.Message
        $script:Broken = $true; Set-Status 'Error: nothing more will be modified (see log)' 'Firebrick'
    } finally { [SpyroMem3]::Close($h) }
}

# ---------------------------------------------------------------- user interface
try {
    if (-not ('SpyroMem3' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class SpyroMem3 {
    [StructLayout(LayoutKind.Sequential)]
    public struct MBI {
        public IntPtr BaseAddress; public IntPtr AllocationBase;
        public uint AllocationProtect; public ushort PartitionId;
        public IntPtr RegionSize; public uint State; public uint Protect; public uint Type;
    }
    [DllImport("kernel32.dll", SetLastError=true)] static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool ReadProcessMemory(IntPtr h, IntPtr a, byte[] b, IntPtr n, out IntPtr got);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool WriteProcessMemory(IntPtr h, IntPtr a, byte[] b, IntPtr n, out IntPtr got);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool VirtualProtectEx(IntPtr h, IntPtr a, IntPtr n, uint np, out uint op);
    [DllImport("kernel32.dll")] static extern bool FlushInstructionCache(IntPtr h, IntPtr a, IntPtr n);
    [DllImport("kernel32.dll")] static extern IntPtr VirtualQueryEx(IntPtr h, IntPtr a, out MBI m, IntPtr len);
    [DllImport("ntdll.dll")] static extern int NtSuspendProcess(IntPtr h);
    [DllImport("ntdll.dll")] static extern int NtResumeProcess(IntPtr h);

    // VM_OPERATION | VM_READ | VM_WRITE | QUERY_INFORMATION | SUSPEND_RESUME
    public static IntPtr Open(int pid) { return OpenProcess(0x8 | 0x10 | 0x20 | 0x400 | 0x800, false, pid); }
    public static void Close(IntPtr h) { CloseHandle(h); }
    public static int Suspend(IntPtr h) { return NtSuspendProcess(h); }
    public static int Resume(IntPtr h)  { return NtResumeProcess(h); }

    public static byte[] Read(IntPtr h, long addr, int len) {
        byte[] b = new byte[len]; IntPtr got;
        if (!ReadProcessMemory(h, (IntPtr)addr, b, (IntPtr)len, out got) || (int)got != len) return null;
        return b;
    }

    public static List<long> Find(IntPtr h, long start, long end, byte[] sig, bool[] mask) {
        List<long> res = new List<long>();
        int mbiSize = Marshal.SizeOf(typeof(MBI));
        const int CH = 4 * 1024 * 1024;
        byte[] buf = new byte[CH + sig.Length];
        long addr = start;
        while (addr < end) {
            MBI m;
            if (VirtualQueryEx(h, (IntPtr)addr, out m, (IntPtr)mbiSize) == IntPtr.Zero) break;
            long rb = (long)m.BaseAddress, rs = (long)m.RegionSize;
            if (rs <= 0) break;
            uint p = m.Protect;
            bool exec = m.State == 0x1000 && (p & 0x100) == 0 && (p & 0xF0) != 0;
            if (exec) {
                long rEnd = Math.Min(rb + rs, end);
                long pos = Math.Max(rb, start);
                while (pos < rEnd) {
                    int want = (int)Math.Min((long)CH + sig.Length - 1, rEnd - pos);
                    IntPtr got;
                    if (!ReadProcessMemory(h, (IntPtr)pos, buf, (IntPtr)want, out got)) break;
                    int n = (int)got;
                    for (int i = 0; i <= n - sig.Length; i++) {
                        if (buf[i] != sig[0]) continue;
                        bool ok = true;
                        for (int j = 1; j < sig.Length; j++) {
                            if (mask[j] && buf[i + j] != sig[j]) { ok = false; break; }
                        }
                        if (ok) res.Add(pos + i);
                    }
                    pos += CH;
                }
            }
            addr = rb + rs;
        }
        return res;
    }

    public static string Write(IntPtr h, long addr, byte[] data) {
        uint old, tmp; IntPtr got;
        if (!VirtualProtectEx(h, (IntPtr)addr, (IntPtr)data.Length, 0x40, out old))
            return "VirtualProtectEx failed (error " + Marshal.GetLastWin32Error() + ")";
        bool ok = WriteProcessMemory(h, (IntPtr)addr, data, (IntPtr)data.Length, out got);
        int err = Marshal.GetLastWin32Error();
        VirtualProtectEx(h, (IntPtr)addr, (IntPtr)data.Length, old, out tmp);
        FlushInstructionCache(h, (IntPtr)addr, (IntPtr)data.Length);
        if (!ok || (int)got != data.Length) return "write failed (error " + err + ")";
        return "";
    }
}
'@
    }

    $script:GamePid = $null; $script:Found = $null; $script:Broken = $false; $script:FirstSeen = Get-Date
    $script:Want = Load-Config
    $cfg = $script:Want

    if ($Auto) {
        # Automatic mode (Steam launch options): no window.
        Log '=== Spyro Ultrawide v3: automatic mode ==='
        Log ("Settings: remove black bars={0}, Hor+={1}, extra FOV={2} %" -f $cfg.Bars, $cfg.Fov, $cfg.Extra)
        $start = Get-Date; $seen = $false
        while ($true) {
            $script:Want = Load-Config      # re-read every loop: follows changes made in the window
            Tick
            if ($script:GamePid) { $seen = $true }
            elseif ($seen) { break }
            elseif (((Get-Date) - $start).TotalMinutes -gt 5) { Log "Game not detected within 5 minutes: automatic mode stopped."; break }
            Start-Sleep -Seconds 2
        }
        Log 'Automatic mode finished.'
        return
    }

    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()
    $font = New-Object System.Drawing.Font('Segoe UI', 10)

    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'Spyro Ultrawide'
    $form.ClientSize = New-Object System.Drawing.Size(560, 500)
    $form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false
    $form.StartPosition = 'CenterScreen'; $form.Font = $font

    $lblTitle = New-Object System.Windows.Forms.Label
    $lblTitle.Text = 'Spyro Reignited Trilogy  -  21:9'
    $lblTitle.Font = New-Object System.Drawing.Font('Segoe UI', 14, [System.Drawing.FontStyle]::Bold)
    $lblTitle.Location = New-Object System.Drawing.Point(16, 12); $lblTitle.AutoSize = $true

    $script:lblStatus = New-Object System.Windows.Forms.Label
    $script:lblStatus.Location = New-Object System.Drawing.Point(18, 50); $script:lblStatus.Size = New-Object System.Drawing.Size(530, 24)

    $script:btnLaunch = New-Object System.Windows.Forms.Button
    $script:btnLaunch.Text = 'Launch Spyro'
    $script:btnLaunch.Location = New-Object System.Drawing.Point(16, 82); $script:btnLaunch.Size = New-Object System.Drawing.Size(170, 38)

    $script:cbBars = New-Object System.Windows.Forms.CheckBox
    $script:cbBars.Text = 'Remove black bars'
    $script:cbBars.Location = New-Object System.Drawing.Point(18, 136); $script:cbBars.AutoSize = $true
    $script:cbBars.Checked = $cfg.Bars

    $script:cbFov = New-Object System.Windows.Forms.CheckBox
    $script:cbFov.Text = 'Hor+ field of view (image widened on the sides)'
    $script:cbFov.Location = New-Object System.Drawing.Point(18, 164); $script:cbFov.AutoSize = $true
    $script:cbFov.Checked = $cfg.Fov

    $lblFov = New-Object System.Windows.Forms.Label
    $lblFov.Location = New-Object System.Drawing.Point(18, 198); $lblFov.Size = New-Object System.Drawing.Size(530, 22)

    $script:tbFov = New-Object System.Windows.Forms.TrackBar
    $script:tbFov.Location = New-Object System.Drawing.Point(12, 222); $script:tbFov.Size = New-Object System.Drawing.Size(536, 45)
    $script:tbFov.Minimum = 0; $script:tbFov.Maximum = 30; $script:tbFov.TickFrequency = 5
    $script:tbFov.SmallChange = 1; $script:tbFov.LargeChange = 5
    $script:tbFov.Value = $cfg.Extra

    $lblNote = New-Object System.Windows.Forms.Label
    $lblNote.Text = "Everything happens in the game's memory: no game file is modified. Settings apply live. If you close this window, they stay active until the game is closed."
    $lblNote.ForeColor = [System.Drawing.Color]::DimGray
    $lblNote.Font = New-Object System.Drawing.Font('Segoe UI', 9)
    $lblNote.Location = New-Object System.Drawing.Point(18, 270); $lblNote.Size = New-Object System.Drawing.Size(530, 40)

    $script:txtLog = New-Object System.Windows.Forms.TextBox
    $script:txtLog.Multiline = $true; $script:txtLog.ReadOnly = $true; $script:txtLog.ScrollBars = 'Vertical'
    $script:txtLog.Font = New-Object System.Drawing.Font('Consolas', 9)
    $script:txtLog.Location = New-Object System.Drawing.Point(16, 318); $script:txtLog.Size = New-Object System.Drawing.Size(530, 168)

    $updateFovLabel = {
        $lblFov.Text = 'Extra field of view: +{0} %' -f $script:tbFov.Value
        $script:tbFov.Enabled = $script:cbFov.Checked
        $lblFov.Enabled = $script:cbFov.Checked
    }
    & $updateFovLabel

    $script:btnLaunch.Add_Click({
        Log "Launching through Steam (appid $SteamAppId)..."
        Start-Process "steam://rungameid/$SteamAppId"
        $script:btnLaunch.Enabled = $false
    })
    $script:cbBars.Add_CheckedChanged({ $script:Want.Bars = $script:cbBars.Checked; Save-Config; Tick })
    $script:cbFov.Add_CheckedChanged({ $script:Want.Fov = $script:cbFov.Checked; & $updateFovLabel; Save-Config; Tick })
    $script:tbFov.Add_ValueChanged({ $script:Want.Extra = $script:tbFov.Value; & $updateFovLabel; Save-Config; Tick })

    $form.Controls.AddRange(@($lblTitle, $script:lblStatus, $script:btnLaunch, $script:cbBars, $script:cbFov, $lblFov, $script:tbFov, $lblNote, $script:txtLog))

    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 1500
    $timer.Add_Tick({ Tick })
    $form.Add_Shown({ Log '=== Spyro Ultrawide v3 (launcher) ==='; Remove-OldIniLine; Tick; $timer.Start() })
    $form.Add_FormClosed({ $timer.Stop(); $timer.Dispose() })

    [void]$form.ShowDialog()
} catch {
    $msg = "The launcher hit an error:`r`n`r`n" + $_.Exception.Message + "`r`n`r`n(line " + $_.InvocationInfo.ScriptLineNumber + ")"
    try { Add-Content -Path $LogFile -Value ("ERROR: " + $msg) -Encoding UTF8 } catch { }
    if (-not $Auto) {
        try { Add-Type -AssemblyName System.Windows.Forms; [void][System.Windows.Forms.MessageBox]::Show($msg, 'Spyro Ultrawide') } catch { Write-Host $msg; Read-Host 'Press Enter to close' }
    }
}
