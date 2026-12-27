# Native, offline desktop companion; deliberately does not alter the wallpaper or register startup.
[CmdletBinding()]
param(
    [string]$ImagePath = '',
    [string]$SpriteSheetPath = '',
    [switch]$Static,
    [ValidateRange(96,384)][int]$Size = 208,
    [switch]$ValidateOnly,
    [switch]$SmokeTest
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$appDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if ([string]::IsNullOrWhiteSpace($ImagePath)) { $ImagePath = Join-Path $appDir 'hoshiguga.png' }
if ([string]::IsNullOrWhiteSpace($SpriteSheetPath)) { $SpriteSheetPath = Join-Path $appDir 'hoshiguga-spritesheet.png' }
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing
if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    throw 'Launch using Windows PowerShell 5.1 with -STA.'
}
if (-not [IO.Path]::IsPathRooted($ImagePath)) { $ImagePath = Join-Path $PWD.Path $ImagePath }
$asset = Get-Item -LiteralPath $ImagePath
# Do not load URLs, network shares, binaries, scripts or large images.
if ($asset.PSIsContainer -or $asset.Extension -ine '.png' -or $asset.Length -gt 10MB -or $asset.FullName.StartsWith('\\')) {
    throw 'Select a local PNG file (10 MB maximum).'
}
$stream = [IO.File]::OpenRead($asset.FullName)
try {
    $decoder = [Windows.Media.Imaging.PngBitmapDecoder]::new($stream,[Windows.Media.Imaging.BitmapCreateOptions]::PreservePixelFormat,[Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
    $bitmap = $decoder.Frames[0]
    if (($bitmap.PixelWidth -gt 4096) -or ($bitmap.PixelHeight -gt 4096)) { throw 'PNG dimensions exceed 4096 pixels.' }
    $bitmap.Freeze()
} finally { $stream.Dispose() }
# Reuse the unmodified owned pet atlas. Standard layout: 192x208, 8 columns,
# 9 (v1) or 11 (v2) rows. The idle row uses precisely columns 0-5.
function Get-IdleFrames([string]$Path) {
    $file = Get-Item -LiteralPath $Path
    if ($file.PSIsContainer -or $file.Extension -ine '.png' -or $file.Length -gt 20MB -or $file.FullName.StartsWith('\\')) { throw 'Select a local pet atlas PNG (20 MB maximum).' }
    $atlasStream = [IO.File]::OpenRead($file.FullName)
    try {
        $d = [Windows.Media.Imaging.PngBitmapDecoder]::new($atlasStream,[Windows.Media.Imaging.BitmapCreateOptions]::PreservePixelFormat,[Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
        $sheet = $d.Frames[0]
        if ($sheet.PixelWidth -ne 1536 -or $sheet.PixelHeight -notin @(1872,2288)) { throw 'Unsupported pet atlas dimensions.' }
        $sheet.Freeze()
        for ($i=0; $i -lt 6; $i++) {
            $cell = [Windows.Media.Imaging.CroppedBitmap]::new($sheet,[Windows.Int32Rect]::new(($i*192),0,192,208))
            $cell.Freeze()
            Write-Output $cell
        }
    } finally { $atlasStream.Dispose() }
}
$script:idleFrames = @()
if (-not $Static -and (Test-Path -LiteralPath $SpriteSheetPath -PathType Leaf)) {
    $script:idleFrames = @(Get-IdleFrames $SpriteSheetPath)
}
$script:idleIndex=0
$script:idlePaused=$false
$script:idleTimer=$null
$script:picture=$null
function Test-IdleFrames {
    if ($script:idleFrames.Count -eq 0) { return }
    if ($script:idleFrames.Count -ne 6) { throw 'Idle row must have six frames.' }
    $hashes = @()
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        foreach ($frame in $script:idleFrames) {
            if ($frame.PixelWidth -ne 192 -or $frame.PixelHeight -ne 208) { throw 'Unexpected idle-cell dimensions.' }
            $converted=[Windows.Media.Imaging.FormatConvertedBitmap]::new($frame,[Windows.Media.PixelFormats]::Bgra32,$null,0)
            $pixels=New-Object byte[] (192*208*4)
            $converted.CopyPixels($pixels,192*4,0)
            $visible=$false; $transparent=$false
            for ($j=3; $j -lt $pixels.Length; $j+=4) { if ($pixels[$j] -gt 0) {$visible=$true}; if ($pixels[$j] -eq 0) {$transparent=$true}; if ($visible -and $transparent) {break} }
            if (-not $visible -or -not $transparent) { throw 'Idle frame missing visible or transparent pixels.' }
            $hashes += [Convert]::ToBase64String($sha.ComputeHash($pixels))
        }
    } finally { $sha.Dispose() }
    $distinct = @($hashes | Select-Object -Unique).Count
    if ($distinct -lt 2) { throw 'Idle row contains no motion.' }
    Write-Output "PASS: six 192x208 transparent idle frames, $distinct distinct pixel hashes."
}
function Advance-IdleFrame {
    if ($script:idleFrames.Count -ne 6 -or $null -eq $script:picture) { return }
    $script:idleIndex=($script:idleIndex+1)%6
    $script:picture.Source=$script:idleFrames[$script:idleIndex]
    # Rest on frame zero, then a brief natural sequence with the original pixels.
    if ($null -ne $script:idleTimer) {
        $ms=if ($script:idleIndex -eq 0) {3200} else {180}
        $script:idleTimer.Interval=[TimeSpan]::FromMilliseconds($ms)
    }
}
function Sync-IdleMotion {
    if ($null -eq $script:idleTimer) { return }
    if ($script:idlePaused -or -not $script:window.IsVisible -or $script:quitting) { $script:idleTimer.Stop() }
    elseif (-not $script:idleTimer.IsEnabled) { $script:idleTimer.Start() }
}

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class AtriumWindow {
    [DllImport("user32.dll",EntryPoint="GetWindowLongW",SetLastError=true)]
    public static extern int GetStyle(IntPtr hwnd,int index);
    [DllImport("user32.dll",EntryPoint="SetWindowLongW",SetLastError=true)]
    public static extern int SetStyle(IntPtr hwnd,int index,int value);
    [DllImport("user32.dll",SetLastError=true)]
    public static extern bool SetWindowPos(IntPtr hwnd,IntPtr insertAfter,int x,int y,int width,int height,uint flags);
}
'@
function Get-PetBounds([Drawing.Rectangle]$Area,[int]$Width,[int]$Height,[string]$Corner) {
    $w = [Math]::Min($Width,$Area.Width); $h = [Math]::Min($Height,$Area.Height)
    $x = if ($Corner -like '*Left') { $Area.Left+8 } else { $Area.Right-$w-8 }
    $y = if ($Corner -like 'Top*') { $Area.Top+8 } else { $Area.Bottom-$h-8 }
    [pscustomobject]@{X=[Math]::Max($Area.Left,[Math]::Min($x,$Area.Right-$w)); Y=[Math]::Max($Area.Top,[Math]::Min($y,$Area.Bottom-$h)); Width=$w; Height=$h}
}
if ($ValidateOnly) {
    $area = [Drawing.Rectangle]::new(-1920,0,1920,1040)
    $right = Get-PetBounds $area 208 208 BottomRight
    $left = Get-PetBounds $area 208 208 TopLeft
    if ($right.X -ne -216 -or $right.Y -ne 824 -or $left.X -ne -1912 -or $left.Y -ne 8) { throw 'Window positioning self-check failed.' }
    Test-IdleFrames
    Write-Output "PASS: local PNG decoded, dimensions $($bitmap.PixelWidth)x$($bitmap.PixelHeight); positioning self-check."
    return
}
$mutex = $null
if (-not $SmokeTest) {
    $mutex = [Threading.Mutex]::new($false,'Local\AtriumNativePet')
    if (-not $mutex.WaitOne(0)) { $mutex.Dispose(); throw 'ATRIUM desktop pet is already open. Exit the previous version from the tray first.' }
}
$script:window = $null
$script:tray = $null
$script:hwnd = [IntPtr]::Zero
$script:corner = 'BottomRight'
$script:monitor = [Windows.Forms.Screen]::PrimaryScreen.DeviceName
$script:quitting = $false
function Place-Pet {
    $screen = @([Windows.Forms.Screen]::AllScreens | Where-Object DeviceName -eq $script:monitor)
    if ($screen.Count -ne 1) { $screen = @([Windows.Forms.Screen]::PrimaryScreen); $script:monitor = $screen[0].DeviceName }
    $source = [Windows.Interop.HwndSource]::FromHwnd($script:hwnd)
    $scale = $source.CompositionTarget.TransformToDevice
    $bounds = Get-PetBounds $screen[0].WorkingArea ([int]($Size*$scale.M11)) ([int]($Size*$scale.M22)) $script:corner
    # SWP_NOACTIVATE | SWP_NOZORDER; no focus steal or screen capture.
    if (-not [AtriumWindow]::SetWindowPos($script:hwnd,[IntPtr]::Zero,$bounds.X,$bounds.Y,$bounds.Width,$bounds.Height,0x0014)) {
        throw 'Unable to position desktop pet.'
    }
}
function Set-PetClickThrough {
    $flags = 0x080000A0 # NOACTIVATE | TOOLWINDOW | TRANSPARENT
    $old = [AtriumWindow]::GetStyle($script:hwnd,-20)
    [void][AtriumWindow]::SetStyle($script:hwnd,-20,($old -bor $flags))
    if (([AtriumWindow]::GetStyle($script:hwnd,-20) -band $flags) -ne $flags) { throw 'Unable to enable passive click-through.' }
}
function Exit-Pet {
    $script:quitting=$true
    Sync-IdleMotion
    if ($null -ne $script:tray) { $script:tray.Visible=$false }
    $script:window.Close()
    [Windows.Threading.Dispatcher]::CurrentDispatcher.BeginInvokeShutdown([Windows.Threading.DispatcherPriority]::Normal)
}
try {
    $script:window = [Windows.Window]::new()
    $script:window.Width=$Size; $script:window.Height=$Size
    $script:window.WindowStyle='None'; $script:window.ResizeMode='NoResize'
    $script:window.AllowsTransparency=$true
    $script:window.Background=[Windows.Media.Brushes]::Transparent
    $script:window.ShowActivated=$false; $script:window.ShowInTaskbar=$false
    $script:window.Topmost=$true; $script:window.Focusable=$false
    $script:picture = [Windows.Controls.Image]::new()
    $script:picture.Source=$bitmap; $script:picture.Stretch='Uniform'; $script:picture.IsHitTestVisible=$false
    $script:window.Content=$script:picture
    if ($script:idleFrames.Count -eq 6) {
        $script:picture.Source=$script:idleFrames[0]
        $script:idleTimer=[Windows.Threading.DispatcherTimer]::new()
        $script:idleTimer.Interval=[TimeSpan]::FromMilliseconds(3200)
        $script:idleTimer.Add_Tick({ Advance-IdleFrame })
        $script:window.Add_IsVisibleChanged({ Sync-IdleMotion })
    }
    $script:window.Add_Closing({ param($sender,$eventArgs) if (-not $script:quitting) { $eventArgs.Cancel=$true; $script:window.Hide() } })
    $script:hwnd = ([Windows.Interop.WindowInteropHelper]::new($script:window)).EnsureHandle()
    Set-PetClickThrough
    Place-Pet
    if ($SmokeTest) { # Never show a window, tray, or enter the dispatcher.
        if ($null -ne $script:idleTimer) {
            Test-IdleFrames
            $before=$script:picture.Source
            Advance-IdleFrame
            if ([object]::ReferenceEquals($before,$script:picture.Source) -or $script:idleIndex -ne 1) {throw 'Idle frame did not advance.'}
            for ($n=0; $n -lt 5; $n++) { Advance-IdleFrame }
            if ($script:idleIndex -ne 0 -or -not [object]::ReferenceEquals($before,$script:picture.Source)) {throw 'Idle loop did not wrap.'}
            Sync-IdleMotion
            if ($script:idleTimer.IsEnabled) {throw 'Hidden idle timer must be stopped.'}
            $script:idlePaused=$true; Sync-IdleMotion
            if ($script:idleTimer.IsEnabled) {throw 'Paused idle timer must be stopped.'}
            Write-Output 'PASS: six-frame loop advances and wraps; hidden and paused timer disabled.'
        }
        $script:quitting=$true; $script:window.Close()
        Write-Output 'PASS: hidden WPF HWND, click-through / no-activate styles, bounds; no desktop overlay shown.'
        return
    }
    $script:tray = [Windows.Forms.NotifyIcon]::new()
    $script:tray.Icon=[Drawing.SystemIcons]::Information
    $script:tray.Text='ATRIUM VUI - Desktop pet'
    $menu = [Windows.Forms.ContextMenuStrip]::new()
    $show = $menu.Items.Add('Show')
    $show.Add_Click({ Place-Pet; $script:window.Show() })
    $hide = $menu.Items.Add('Hide')
    $hide.Add_Click({ $script:window.Hide() })
    foreach ($entry in @(@('Bottom right','BottomRight'),@('Bottom left','BottomLeft'),@('Top right','TopRight'),@('Top left','TopLeft'))) {
        $item=$menu.Items.Add($entry[0]); $item.Tag=$entry[1]
        $item.Add_Click({ param($sender,$eventArgs) $script:corner=[string]$sender.Tag; Place-Pet })
    }
    $monitorItem=$menu.Items.Add('Move to current monitor')
    $monitorItem.Add_Click({ $script:monitor=[Windows.Forms.Screen]::FromPoint([Windows.Forms.Cursor]::Position).DeviceName; Place-Pet })
    $motion=$menu.Items.Add('Animate idle'); $motion.CheckOnClick=$true; $motion.Enabled=($script:idleFrames.Count -eq 6); $motion.Checked=$motion.Enabled
    $motion.Add_Click({ param($sender,$eventArgs) $script:idlePaused=-not $sender.Checked; Sync-IdleMotion })
    $top=$menu.Items.Add('Always on top'); $top.CheckOnClick=$true; $top.Checked=$true
    $top.Add_Click({ param($sender,$eventArgs) $script:window.Topmost=$sender.Checked })
    [void]$menu.Items.Add([Windows.Forms.ToolStripSeparator]::new())
    $exit=$menu.Items.Add('Exit'); $exit.Add_Click({ Exit-Pet })
    $script:tray.ContextMenuStrip=$menu
    $script:tray.Add_DoubleClick({ if ($script:window.IsVisible) {$script:window.Hide()} else {Place-Pet; $script:window.Show()} })
    $script:tray.Visible=$true
    $script:window.Show()
    Place-Pet
    [Windows.Threading.Dispatcher]::Run()
} finally {
    if ($null -ne $script:idleTimer) { $script:idleTimer.Stop() }
    if ($null -ne $script:tray) { $script:tray.Visible=$false; $script:tray.Dispose() }
    if ($null -ne $script:window -and -not $script:quitting) { $script:quitting=$true; $script:window.Close() }
    if ($null -ne $mutex) { $mutex.ReleaseMutex(); $mutex.Dispose() }
}
