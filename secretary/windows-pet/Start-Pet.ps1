# Native, offline desktop companion; deliberately does not alter the wallpaper or register startup.
[CmdletBinding()]
param(
    [string]$ImagePath = '',
    [ValidateRange(96,384)][int]$Size = 208,
    [switch]$ValidateOnly,
    [switch]$SmokeTest
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($ImagePath)) { $ImagePath = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'hoshiguga.png' }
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
    Write-Output "PASS: local PNG decoded, dimensions $($bitmap.PixelWidth)x$($bitmap.PixelHeight); positioning self-check."
    return
}
$mutex = [Threading.Mutex]::new($false,'Local\AtriumNativePet')
if (-not $mutex.WaitOne(0)) { $mutex.Dispose(); throw 'ATRIUM desktop pet is already open. Use the tray icon.' }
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
    $picture = [Windows.Controls.Image]::new()
    $picture.Source=$bitmap; $picture.Stretch='Uniform'; $picture.IsHitTestVisible=$false
    $script:window.Content=$picture
    $script:window.Add_Closing({ param($sender,$eventArgs) if (-not $script:quitting) { $eventArgs.Cancel=$true; $script:window.Hide() } })
    $script:hwnd = ([Windows.Interop.WindowInteropHelper]::new($script:window)).EnsureHandle()
    Set-PetClickThrough
    Place-Pet
    if ($SmokeTest) { # Never show a window, tray, or enter the dispatcher.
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
    if ($null -ne $script:tray) { $script:tray.Visible=$false; $script:tray.Dispose() }
    if ($null -ne $script:window -and -not $script:quitting) { $script:quitting=$true; $script:window.Close() }
    $mutex.ReleaseMutex(); $mutex.Dispose()
}
