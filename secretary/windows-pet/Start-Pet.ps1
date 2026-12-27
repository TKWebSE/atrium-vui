# Native, offline desktop companion; deliberately does not alter the wallpaper or register startup.
[CmdletBinding()]
param(
    [string]$ImagePath = '',
    [string]$SpriteSheetPath = '',
    [switch]$Static,
    [switch]$NoLaunch,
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
function Get-PetFrameRows([string]$Path) {
    $file = Get-Item -LiteralPath $Path
    if ($file.PSIsContainer -or $file.Extension -ine '.png' -or $file.Length -gt 20MB -or $file.FullName.StartsWith('\\')) { throw 'Select a local pet atlas PNG (20 MB maximum).' }
    $atlasStream = [IO.File]::OpenRead($file.FullName)
    try {
        $d = [Windows.Media.Imaging.PngBitmapDecoder]::new($atlasStream,[Windows.Media.Imaging.BitmapCreateOptions]::PreservePixelFormat,[Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
        $sheet = $d.Frames[0]
        if ($sheet.PixelWidth -ne 1536 -or $sheet.PixelHeight -notin @(1872,2288)) { throw 'Unsupported pet atlas dimensions.' }
        $sheet.Freeze()
        $idle=@(); $wave=@()
        for ($i=0; $i -lt 6; $i++) {
            $cell = [Windows.Media.Imaging.CroppedBitmap]::new($sheet,[Windows.Int32Rect]::new(($i*192),0,192,208))
            $cell.Freeze()
            $idle+=$cell
        }
        for ($i=0; $i -lt 4; $i++) {
            $cell = [Windows.Media.Imaging.CroppedBitmap]::new($sheet,[Windows.Int32Rect]::new(($i*192),624,192,208))
            $cell.Freeze()
            $wave+=$cell
        }
        [pscustomobject]@{Idle=$idle; Wave=$wave}
    } finally { $atlasStream.Dispose() }
}
$script:idleFrames = @(); $script:waveFrames = @()
if (-not $Static -and (Test-Path -LiteralPath $SpriteSheetPath -PathType Leaf)) {
    $rows = Get-PetFrameRows $SpriteSheetPath
    $script:idleFrames = @($rows.Idle); $script:waveFrames=@($rows.Wave)
}
$script:idleIndex=0
$script:idlePaused=$false
$script:idleTimer=$null
$script:picture=$null
$script:gestureActive=$false
$script:gestureTimer=$null
$script:gesturePhase=0
$script:gestureLaunch=$false
$script:gestureTest=$false
$script:gestureCard=$null
$script:gestureCardText=$null
$script:gestureBubble=$null
$script:gesturePanel=$null
$script:gesturePanelText=$null
function Test-FrameRow($Frames,[int]$Required,[string]$Label) {
    if ($Frames.Count -eq 0) { return }
    if ($Frames.Count -ne $Required) { throw "Unexpected frame count: $Label" }
    $hashes = @()
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        foreach ($frame in $Frames) {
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
    Write-Output "PASS: $Required 192x208 transparent $Label frames, $distinct distinct pixel hashes."
}
function Test-IdleFrames { Test-FrameRow $script:idleFrames 6 'idle' }
function Test-WaveFrames { Test-FrameRow $script:waveFrames 4 'wave' }
function Advance-IdleFrame {
    if ($script:gestureActive -or $script:idleFrames.Count -ne 6 -or $null -eq $script:picture) { return }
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
    if ($script:gestureActive -or $script:idlePaused -or -not $script:window.IsVisible -or $script:quitting) { $script:idleTimer.Stop() }
    elseif (-not $script:idleTimer.IsEnabled) { $script:idleTimer.Start() }
}


# Explicit local gesture: a separate icon layer follows the raised right wing.
# This is a 2D overlay cue, not a rigged grasp. No network in preview.
function Set-GestureCoordinate($Property,[double]$Value) {
    $from=[double]$script:gestureCard.GetValue($Property)
    $script:gestureCard.BeginAnimation($Property,$null)
    $script:gestureCard.SetValue($Property,$Value)
    if (-not $script:gestureTest -and -not [double]::IsNaN($from)) {
        $motion=[Windows.Media.Animation.DoubleAnimation]::new($from,$Value,[Windows.Duration]::new([TimeSpan]::FromMilliseconds(180)))
        $motion.FillBehavior='Stop'
        $script:gestureCard.BeginAnimation($Property,$motion)
    }
}
function Place-NotionCard([double]$X,[double]$Y,[double]$W,[double]$H,[string]$Label,[double]$FontSize) {
    Set-GestureCoordinate ([Windows.Controls.Canvas]::LeftProperty) $X
    Set-GestureCoordinate ([Windows.Controls.Canvas]::TopProperty) $Y
    Set-GestureCoordinate ([Windows.FrameworkElement]::WidthProperty) $W
    Set-GestureCoordinate ([Windows.FrameworkElement]::HeightProperty) $H
    $script:gestureCardText.Text=$Label
    $script:gestureCardText.FontSize=$FontSize
}
function Render-NotionPhase {
    $phase=$script:gesturePhase
    switch ($phase) {
        0 { $script:picture.Source=$script:waveFrames[0]; Place-NotionCard 128 120 29 30 'N' 22; $ms=260 }
        1 { $script:picture.Source=$script:waveFrames[1]; Place-NotionCard 139 101 30 31 'N' 22; $ms=300 }
        2 { $script:picture.Source=$script:waveFrames[2]; Place-NotionCard 141 68 33 34 'N' 23; $ms=330 }
        3 { $script:picture.Source=$script:waveFrames[2]; Place-NotionCard 145 39 39 40 'N' 25; $ms=280 }
        4 {
            $script:picture.Source=$script:waveFrames[3]
            $script:gestureCard.Visibility='Collapsed'
            $script:gesturePanel.Visibility='Visible'
            if (-not $script:gestureTest) {
                $panelScale=[Windows.Media.ScaleTransform]::new(1,1)
                $script:gesturePanel.RenderTransform=$panelScale
                $grow=[Windows.Media.Animation.DoubleAnimation]::new(0.5,1,[Windows.Duration]::new([TimeSpan]::FromMilliseconds(180)))
                $grow.FillBehavior='Stop'
                $panelScale.BeginAnimation([Windows.Media.ScaleTransform]::ScaleXProperty,$grow)
                $panelScale.BeginAnimation([Windows.Media.ScaleTransform]::ScaleYProperty,$grow)
            }
            $ms=650
        }
        default { throw 'Unknown gesture phase' }
    }
    $script:gestureTimer.Interval=[TimeSpan]::FromMilliseconds($ms)
}
function Cancel-NotionGesture {
    if ($null -ne $script:gestureTimer) { $script:gestureTimer.Stop() }
    $script:gestureActive=$false; $script:gestureLaunch=$false
    if ($null -ne $script:gestureCard) {
        foreach ($prop in @([Windows.Controls.Canvas]::LeftProperty,[Windows.Controls.Canvas]::TopProperty,[Windows.FrameworkElement]::WidthProperty,[Windows.FrameworkElement]::HeightProperty)) {$script:gestureCard.BeginAnimation($prop,$null)}
        $script:gestureCard.Visibility='Collapsed'; $script:gestureBubble.Visibility='Collapsed'; $script:gesturePanel.Visibility='Collapsed'
    }
    if ($null -ne $script:picture -and $script:idleFrames.Count -eq 6) { $script:picture.Source=$script:idleFrames[$script:idleIndex] }
    Sync-IdleMotion
}
function Advance-NotionGesture {
    if (-not $script:gestureActive) { return }
    if (-not $script:gestureTest -and -not $script:window.IsVisible) { Cancel-NotionGesture; return }
    if ($script:gesturePhase -ge 4) {
        $shouldOpen=$script:gestureLaunch -and -not $script:gestureTest -and -not $NoLaunch -and $script:window.IsVisible
        Cancel-NotionGesture
        if ($shouldOpen) {
            # One allowlisted destination, only from the explicit browser tray item.
            # No browser login automation or credential access.
            try { Start-Process -FilePath 'https://www.notion.so/' -ErrorAction Stop } catch { Write-Warning 'Unable to open Notion in the default browser.' }
        }
        return
    }
    $script:gesturePhase++
    Render-NotionPhase
}
function Start-NotionGesture([bool]$OpenBrowser,[bool]$TestMode=$false) {
    if ($script:waveFrames.Count -ne 4 -or $script:gestureActive -or $script:quitting) { return }
    $script:gestureTest=$TestMode
    if (-not $TestMode -and -not $script:window.IsVisible) {return}
    $script:gestureActive=$true; $script:gestureLaunch=$OpenBrowser; $script:gesturePhase=0
    Sync-IdleMotion
    # No transition from the last hidden card location.
    $script:gestureCard.BeginAnimation([Windows.Controls.Canvas]::LeftProperty,$null)
    $script:gestureCard.BeginAnimation([Windows.Controls.Canvas]::TopProperty,$null)
    [Windows.Controls.Canvas]::SetLeft($script:gestureCard,128)
    [Windows.Controls.Canvas]::SetTop($script:gestureCard,120)
    $script:gestureCard.Width=29; $script:gestureCard.Height=30
    $script:gestureCard.Visibility='Visible'; $script:gestureBubble.Visibility='Visible'; $script:gesturePanel.Visibility='Collapsed'
    Render-NotionPhase
    if (-not $TestMode) {$script:gestureTimer.Start()}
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
    Test-WaveFrames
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
    Cancel-NotionGesture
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
    $canvas=[Windows.Controls.Canvas]::new()
    $canvas.Width=192; $canvas.Height=208; $canvas.ClipToBounds=$true
    $script:picture.Width=192; $script:picture.Height=208
    [void]$canvas.Children.Add($script:picture)
    $script:gestureCard=[Windows.Controls.Border]::new()
    $script:gestureCard.Background=[Windows.Media.Brushes]::White
    $script:gestureCard.BorderBrush=[Windows.Media.Brushes]::Black
    $script:gestureCard.BorderThickness=[Windows.Thickness]::new(1.5)
    $script:gestureCard.CornerRadius=[Windows.CornerRadius]::new(6)
    $script:gestureCard.IsHitTestVisible=$false; $script:gestureCard.Visibility='Collapsed'
    $script:gestureCardText=[Windows.Controls.TextBlock]::new()
    $script:gestureCardText.Foreground=[Windows.Media.Brushes]::Black; $script:gestureCardText.FontWeight=[Windows.FontWeights]::Bold
    $script:gestureCardText.TextAlignment='Center'; $script:gestureCardText.VerticalAlignment='Center'
    $script:gestureCardText.TextWrapping='Wrap'; $script:gestureCard.Child=$script:gestureCardText
    [void]$canvas.Children.Add($script:gestureCard)
    $script:gesturePanel=[Windows.Controls.Border]::new()
    $script:gesturePanel.Width=80; $script:gesturePanel.Height=63
    $script:gesturePanel.Background=[Windows.Media.Brushes]::White
    $script:gesturePanel.BorderBrush=[Windows.Media.Brushes]::Black
    $script:gesturePanel.BorderThickness=[Windows.Thickness]::new(1)
    $script:gesturePanel.CornerRadius=[Windows.CornerRadius]::new(6)
    $script:gesturePanel.IsHitTestVisible=$false; $script:gesturePanel.Visibility='Collapsed'
    $script:gesturePanel.RenderTransformOrigin=[Windows.Point]::new(1,1)
    $script:gesturePanelText=[Windows.Controls.TextBlock]::new()
    $script:gesturePanelText.Text="Notion`nPreview"
    $script:gesturePanelText.FontSize=12; $script:gesturePanelText.FontWeight=[Windows.FontWeights]::SemiBold
    $script:gesturePanelText.Foreground=[Windows.Media.Brushes]::Black
    $script:gesturePanelText.TextAlignment='Center'; $script:gesturePanelText.VerticalAlignment='Center'
    $script:gesturePanelText.TextWrapping='Wrap'
    $script:gesturePanel.Child=$script:gesturePanelText
    [Windows.Controls.Canvas]::SetLeft($script:gesturePanel,111); [Windows.Controls.Canvas]::SetTop($script:gesturePanel,2)
    [void]$canvas.Children.Add($script:gesturePanel)
    $script:gestureBubble=[Windows.Controls.Border]::new()
    $script:gestureBubble.Background=[Windows.Media.Brushes]::White
    $script:gestureBubble.BorderBrush=[Windows.Media.Brushes]::Black
    $script:gestureBubble.BorderThickness=[Windows.Thickness]::new(1)
    $script:gestureBubble.CornerRadius=[Windows.CornerRadius]::new(7)
    $script:gestureBubble.Padding=[Windows.Thickness]::new(5,2,5,2)
    $script:gestureBubble.IsHitTestVisible=$false; $script:gestureBubble.Visibility='Collapsed'
    $shout=[Windows.Controls.TextBlock]::new()
    # Japanese text: "Notion!" (ASCII script remains compatible with PowerShell 5.1).
    $shout.Text=-join @([char]0x30CE,[char]0x30FC,[char]0x30B7,[char]0x30E7,[char]0x30F3,[char]0x3063,[char]0xFF01)
    $shout.FontSize=12; $shout.FontWeight=[Windows.FontWeights]::SemiBold; $shout.Foreground=[Windows.Media.Brushes]::Black
    $script:gestureBubble.Child=$shout
    [Windows.Controls.Canvas]::SetLeft($script:gestureBubble,2); [Windows.Controls.Canvas]::SetTop($script:gestureBubble,3)
    [void]$canvas.Children.Add($script:gestureBubble)
    $view=[Windows.Controls.Viewbox]::new(); $view.Stretch='Uniform'; $view.Child=$canvas
    $script:window.Content=$view
    if ($script:waveFrames.Count -eq 4) {
        $script:gestureTimer=[Windows.Threading.DispatcherTimer]::new()
        $script:gestureTimer.Add_Tick({ Advance-NotionGesture })
    }
    if ($script:idleFrames.Count -eq 6) {
        $script:picture.Source=$script:idleFrames[0]
        $script:idleTimer=[Windows.Threading.DispatcherTimer]::new()
        $script:idleTimer.Interval=[TimeSpan]::FromMilliseconds(3200)
        $script:idleTimer.Add_Tick({ Advance-IdleFrame })
        $script:window.Add_IsVisibleChanged({ if (-not $script:window.IsVisible) { Cancel-NotionGesture }; Sync-IdleMotion })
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
        if ($script:waveFrames.Count -eq 4) {
            Test-WaveFrames
            Start-NotionGesture $true $true
            if (-not $script:gestureActive -or $script:gestureBubble.Visibility -ne 'Visible' -or $script:gestureCardText.Text -ne 'N') { throw 'Gesture start failed.' }
            Advance-NotionGesture; Advance-NotionGesture
            if ($script:gesturePhase -ne 2 -or -not [object]::ReferenceEquals($script:picture.Source,$script:waveFrames[2])) {throw 'Raised wave pose failed.'}
            Advance-NotionGesture; Advance-NotionGesture
            if ($script:gesturePhase -ne 4 -or $script:gesturePanelText.Text -notlike 'Notion*' -or $script:gesturePanel.Visibility -ne 'Visible' -or $script:gestureCard.Visibility -ne 'Collapsed') {throw 'Mock open card failed.'}
            Advance-NotionGesture
            if ($script:gestureActive -or $script:gestureLaunch -or $script:gestureTimer.IsEnabled -or $script:gestureCard.Visibility -ne 'Collapsed' -or $script:gesturePanel.Visibility -ne 'Collapsed') {throw 'Gesture cleanup failed.'}
            Start-NotionGesture $true $true; Cancel-NotionGesture
            if ($script:gestureLaunch -or $script:gestureActive -or $script:gestureTimer.IsEnabled) {throw 'Cancellation failed.'}
            Write-Output 'PASS: 5-phase Notion gesture, raised wave, mock card, caption, completion and cancellation (NoLaunch).'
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
    $demo=$menu.Items.Add('Notion gesture (preview)'); $demo.Enabled=($script:waveFrames.Count -eq 4)
    $demo.Add_Click({ if (-not $script:window.IsVisible) { Place-Pet; $script:window.Show() }; Start-NotionGesture $false })
    $openNotion=$menu.Items.Add('Open Notion (browser)'); $openNotion.Enabled=($script:waveFrames.Count -eq 4 -and -not $NoLaunch)
    $openNotion.Add_Click({ if (-not $script:window.IsVisible) { Place-Pet; $script:window.Show() }; Start-NotionGesture $true })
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
    if ($null -ne $script:gestureTimer) { $script:gestureTimer.Stop() }
    if ($null -ne $script:idleTimer) { $script:idleTimer.Stop() }
    if ($null -ne $script:tray) { $script:tray.Visible=$false; $script:tray.Dispose() }
    if ($null -ne $script:window -and -not $script:quitting) { $script:quitting=$true; $script:window.Close() }
    if ($null -ne $mutex) { $mutex.ReleaseMutex(); $mutex.Dispose() }
}
