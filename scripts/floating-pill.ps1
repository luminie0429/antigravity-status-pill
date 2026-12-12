#Requires -Version 5.1
<#
.SYNOPSIS
  Agent Pulse v1.6 - Dynamic Island multi-session floating status pill for Antigravity.
  - Purple breathing dot for background tasks (Stop.fullyIdle === false) so interim updates never falsely show green "done".
  - Supports USER_CANCELED (gray) & ERROR (coral red) states from Stop.terminationReason.
  - 2-min soft timeout & 3-min auto-prune for stalled thinking turns; right-click reset + per-row "×" dismiss.
#>

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class AntigravityStatusPillWin32 {
    [DllImport("user32.dll")]
    public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
"@

# Single-instance guard
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, "Local\AntigravityStatusPillMutex", [ref]$createdNew)
if (-not $createdNew) {
    exit 0
}

$stateFile = Join-Path $env:USERPROFILE ".gemini\config\plugins\antigravity-status-pill\state.json"

$app = New-Object System.Windows.Application
$app.ShutdownMode = [System.Windows.ShutdownMode]::OnExplicitShutdown

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Antigravity Status Pill"
        SizeToContent="WidthAndHeight"
        WindowStartupLocation="Manual"
        WindowStyle="None"
        AllowsTransparency="True"
        Background="Transparent"
        Topmost="True"
        ShowInTaskbar="False"
        ResizeMode="NoResize"
        SnapsToDevicePixels="True">
    <Border x:Name="PillBorder"
            Margin="10"
            Padding="14,8,15,8"
            CornerRadius="18"
            Background="#EE14161D"
            BorderBrush="#40FFFFFF"
            BorderThickness="1"
            Cursor="SizeAll">
        <Border.Effect>
            <DropShadowEffect Color="#000000" BlurRadius="16" ShadowDepth="3" Opacity="0.48"/>
        </Border.Effect>
        <StackPanel Orientation="Vertical">
            <!-- Collapsed Dynamic Island single-line pill -->
            <StackPanel x:Name="SummaryPanel" Orientation="Horizontal" VerticalAlignment="Center">
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="0,0,8,0">
                    <Grid x:Name="DotSlot0" Width="13" Height="13" VerticalAlignment="Center">
                        <Ellipse x:Name="Halo0" Width="13" Height="13" Fill="#60A5FA" Opacity="0.25"/>
                        <Ellipse x:Name="Dot0" Width="7.5" Height="7.5" Fill="#60A5FA"/>
                    </Grid>
                    <Grid x:Name="DotSlot1" Width="13" Height="13" Margin="2,0,0,0" VerticalAlignment="Center" Visibility="Collapsed">
                        <Ellipse x:Name="Halo1" Width="13" Height="13" Fill="#34D399" Opacity="0.25"/>
                        <Ellipse x:Name="Dot1" Width="7.5" Height="7.5" Fill="#34D399"/>
                    </Grid>
                    <Grid x:Name="DotSlot2" Width="13" Height="13" Margin="2,0,0,0" VerticalAlignment="Center" Visibility="Collapsed">
                        <Ellipse x:Name="Halo2" Width="13" Height="13" Fill="#FBBF24" Opacity="0.25"/>
                        <Ellipse x:Name="Dot2" Width="7.5" Height="7.5" Fill="#FBBF24"/>
                    </Grid>
                    <Grid x:Name="DotSlot3" Width="13" Height="13" Margin="2,0,0,0" VerticalAlignment="Center" Visibility="Collapsed">
                        <Ellipse x:Name="Halo3" Width="13" Height="13" Fill="#9CA3AF" Opacity="0.25"/>
                        <Ellipse x:Name="Dot3" Width="7.5" Height="7.5" Fill="#9CA3AF"/>
                    </Grid>
                </StackPanel>
                <TextBlock x:Name="SummaryStatus"
                           Text="Antigravity 待命中"
                           Foreground="#F3F4F6"
                           FontFamily="Microsoft YaHei UI, Segoe UI"
                           FontSize="12.5"
                           FontWeight="SemiBold"
                           VerticalAlignment="Center"/>
                <TextBlock x:Name="SummaryTimer"
                           Text=""
                           Margin="8,0,0,0"
                           Foreground="#9CA3AF"
                           FontFamily="Consolas, Microsoft YaHei UI"
                           FontSize="12"
                           VerticalAlignment="Center"/>
                <Border x:Name="CountBadge"
                        Margin="8,0,0,0"
                        Padding="6,1,6,1"
                        CornerRadius="8"
                        Background="#28FFFFFF"
                        VerticalAlignment="Center"
                        Visibility="Collapsed">
                    <TextBlock x:Name="CountBadgeText"
                               Text="+1"
                               Foreground="#E5E7EB"
                               FontFamily="Consolas, Microsoft YaHei UI"
                               FontSize="11"
                               FontWeight="SemiBold"/>
                </Border>
            </StackPanel>

            <!-- Expanded Dynamic Island multi-session list -->
            <StackPanel x:Name="ExpandedPanel" Orientation="Vertical" MinWidth="270" Visibility="Collapsed">
                <Grid Margin="0,0,0,6">
                    <TextBlock x:Name="ExpandedHeader"
                               Text="并行会话"
                               Foreground="#9CA3AF"
                               FontFamily="Microsoft YaHei UI, Segoe UI"
                               FontSize="11"
                               FontWeight="SemiBold"/>
                </Grid>
                <Border Height="1" Background="#1FFFFFFF" Margin="0,0,0,6"/>

                <Grid x:Name="Row0" Margin="0,2,0,2" Visibility="Collapsed">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="16"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="20"/>
                    </Grid.ColumnDefinitions>
                    <Ellipse x:Name="RowDot0" Grid.Column="0" Width="7.5" Height="7.5" Fill="#60A5FA" VerticalAlignment="Center" HorizontalAlignment="Left"/>
                    <TextBlock x:Name="RowTitle0" Grid.Column="1" Margin="0,0,8,0" Foreground="#F9FAFB" FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="12" FontWeight="SemiBold" VerticalAlignment="Center"/>
                    <TextBlock x:Name="RowStatus0" Grid.Column="2" Margin="0,0,10,0" Foreground="#D1D5DB" FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="11.5" VerticalAlignment="Center"/>
                    <TextBlock x:Name="RowTimer0" Grid.Column="3" Foreground="#9CA3AF" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" VerticalAlignment="Center" HorizontalAlignment="Right"/>
                    <TextBlock x:Name="RowDismiss0" Grid.Column="4" Text="×" Margin="6,0,0,0" Foreground="#6B7280" FontSize="13" FontWeight="Bold" Cursor="Hand" VerticalAlignment="Center" HorizontalAlignment="Right" ToolTip="移除此条记录"/>
                </Grid>

                <Grid x:Name="Row1" Margin="0,2,0,2" Visibility="Collapsed">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="16"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="20"/>
                    </Grid.ColumnDefinitions>
                    <Ellipse x:Name="RowDot1" Grid.Column="0" Width="7.5" Height="7.5" Fill="#34D399" VerticalAlignment="Center" HorizontalAlignment="Left"/>
                    <TextBlock x:Name="RowTitle1" Grid.Column="1" Margin="0,0,8,0" Foreground="#F9FAFB" FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="12" FontWeight="SemiBold" VerticalAlignment="Center"/>
                    <TextBlock x:Name="RowStatus1" Grid.Column="2" Margin="0,0,10,0" Foreground="#D1D5DB" FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="11.5" VerticalAlignment="Center"/>
                    <TextBlock x:Name="RowTimer1" Grid.Column="3" Foreground="#9CA3AF" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" VerticalAlignment="Center" HorizontalAlignment="Right"/>
                    <TextBlock x:Name="RowDismiss1" Grid.Column="4" Text="×" Margin="6,0,0,0" Foreground="#6B7280" FontSize="13" FontWeight="Bold" Cursor="Hand" VerticalAlignment="Center" HorizontalAlignment="Right" ToolTip="移除此条记录"/>
                </Grid>

                <Grid x:Name="Row2" Margin="0,2,0,2" Visibility="Collapsed">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="16"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="20"/>
                    </Grid.ColumnDefinitions>
                    <Ellipse x:Name="RowDot2" Grid.Column="0" Width="7.5" Height="7.5" Fill="#FBBF24" VerticalAlignment="Center" HorizontalAlignment="Left"/>
                    <TextBlock x:Name="RowTitle2" Grid.Column="1" Margin="0,0,8,0" Foreground="#F9FAFB" FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="12" FontWeight="SemiBold" VerticalAlignment="Center"/>
                    <TextBlock x:Name="RowStatus2" Grid.Column="2" Margin="0,0,10,0" Foreground="#D1D5DB" FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="11.5" VerticalAlignment="Center"/>
                    <TextBlock x:Name="RowTimer2" Grid.Column="3" Foreground="#9CA3AF" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" VerticalAlignment="Center" HorizontalAlignment="Right"/>
                    <TextBlock x:Name="RowDismiss2" Grid.Column="4" Text="×" Margin="6,0,0,0" Foreground="#6B7280" FontSize="13" FontWeight="Bold" Cursor="Hand" VerticalAlignment="Center" HorizontalAlignment="Right" ToolTip="移除此条记录"/>
                </Grid>

                <Grid x:Name="Row3" Margin="0,2,0,2" Visibility="Collapsed">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="16"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="20"/>
                    </Grid.ColumnDefinitions>
                    <Ellipse x:Name="RowDot3" Grid.Column="0" Width="7.5" Height="7.5" Fill="#9CA3AF" VerticalAlignment="Center" HorizontalAlignment="Left"/>
                    <TextBlock x:Name="RowTitle3" Grid.Column="1" Margin="0,0,8,0" Foreground="#F9FAFB" FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="12" FontWeight="SemiBold" VerticalAlignment="Center"/>
                    <TextBlock x:Name="RowStatus3" Grid.Column="2" Margin="0,0,10,0" Foreground="#D1D5DB" FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="11.5" VerticalAlignment="Center"/>
                    <TextBlock x:Name="RowTimer3" Grid.Column="3" Foreground="#9CA3AF" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" VerticalAlignment="Center" HorizontalAlignment="Right"/>
                    <TextBlock x:Name="RowDismiss3" Grid.Column="4" Text="×" Margin="6,0,0,0" Foreground="#6B7280" FontSize="13" FontWeight="Bold" Cursor="Hand" VerticalAlignment="Center" HorizontalAlignment="Right" ToolTip="移除此条记录"/>
                </Grid>

                <Grid x:Name="Row4" Margin="0,2,0,2" Visibility="Collapsed">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="16"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="20"/>
                    </Grid.ColumnDefinitions>
                    <Ellipse x:Name="RowDot4" Grid.Column="0" Width="7.5" Height="7.5" Fill="#9CA3AF" VerticalAlignment="Center" HorizontalAlignment="Left"/>
                    <TextBlock x:Name="RowTitle4" Grid.Column="1" Margin="0,0,8,0" Foreground="#F9FAFB" FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="12" FontWeight="SemiBold" VerticalAlignment="Center"/>
                    <TextBlock x:Name="RowStatus4" Grid.Column="2" Margin="0,0,10,0" Foreground="#D1D5DB" FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="11.5" VerticalAlignment="Center"/>
                    <TextBlock x:Name="RowTimer4" Grid.Column="3" Foreground="#9CA3AF" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" VerticalAlignment="Center" HorizontalAlignment="Right"/>
                    <TextBlock x:Name="RowDismiss4" Grid.Column="4" Text="×" Margin="6,0,0,0" Foreground="#6B7280" FontSize="13" FontWeight="Bold" Cursor="Hand" VerticalAlignment="Center" HorizontalAlignment="Right" ToolTip="移除此条记录"/>
                </Grid>
            </StackPanel>
        </StackPanel>

        <Border.ContextMenu>
            <ContextMenu>
                <MenuItem x:Name="MenuClearState" Header="清空当前状态（重置为待命）"/>
                <Separator/>
                <MenuItem x:Name="MenuPinExpand" Header="多开时始终展开列表" IsCheckable="True" IsChecked="False"/>
                <MenuItem x:Name="MenuAutoHide" Header="仅在 Antigravity 运行时显示" IsCheckable="True" IsChecked="True"/>
                <MenuItem x:Name="MenuTopmost" Header="保持窗口置顶" IsCheckable="True" IsChecked="True"/>
                <MenuItem x:Name="MenuResetPos" Header="重置位置到右下角"/>
                <Separator/>
                <MenuItem x:Name="MenuClose" Header="关闭悬浮胶囊"/>
            </ContextMenu>
        </Border.ContextMenu>
    </Border>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$pillBorder     = $window.FindName("PillBorder")
$summaryPanel   = $window.FindName("SummaryPanel")
$summaryStatus  = $window.FindName("SummaryStatus")
$summaryTimer   = $window.FindName("SummaryTimer")
$countBadge     = $window.FindName("CountBadge")
$countBadgeText = $window.FindName("CountBadgeText")
$expandedPanel  = $window.FindName("ExpandedPanel")
$expandedHeader = $window.FindName("ExpandedHeader")

$menuClearState = $window.FindName("MenuClearState")
$menuPinExpand  = $window.FindName("MenuPinExpand")
$menuAutoHide   = $window.FindName("MenuAutoHide")
$menuTop        = $window.FindName("MenuTopmost")
$menuReset      = $window.FindName("MenuResetPos")
$menuClose      = $window.FindName("MenuClose")

$dotSlots = @()
for ($i = 0; $i -lt 4; $i++) {
    $dotSlots += [PSCustomObject]@{
        Slot = $window.FindName("DotSlot$i")
        Dot  = $window.FindName("Dot$i")
        Halo = $window.FindName("Halo$i")
    }
}

$script:displayedSessionIds = @("", "", "", "", "")

function Clear-AllSessions {
    try {
        $dir = Split-Path -Parent $stateFile
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        [System.IO.File]::WriteAllText($stateFile, '{"version":2,"updatedAtMs":0,"sessions":{}}', [System.Text.Encoding]::UTF8)
    } catch {}
}

function Remove-SingleSession([string]$convId) {
    if (-not $convId -or -not (Test-Path -LiteralPath $stateFile)) { return }
    try {
        $raw = [System.IO.File]::ReadAllText($stateFile, [System.Text.Encoding]::UTF8)
        if ($raw.Trim().Length -eq 0) { return }
        $doc = $raw | ConvertFrom-Json
        if ($doc.version -eq 2 -and $null -ne $doc.sessions) {
            $doc.sessions.PSObject.Properties.Remove($convId)
            $json = $doc | ConvertTo-Json -Depth 6
            [System.IO.File]::WriteAllText($stateFile, $json, [System.Text.Encoding]::UTF8)
        } else {
            Clear-AllSessions
        }
    } catch {}
}

$brushConverter = New-Object System.Windows.Media.BrushConverter
$brushBlue   = $brushConverter.ConvertFromString("#60A5FA")
$brushAmber  = $brushConverter.ConvertFromString("#FBBF24")
$brushPurple = $brushConverter.ConvertFromString("#A78BFA")
$brushGreen  = $brushConverter.ConvertFromString("#34D399")
$brushRed    = $brushConverter.ConvertFromString("#F87171")
$brushGray   = $brushConverter.ConvertFromString("#6B7280")
$brushLight  = $brushConverter.ConvertFromString("#E5E7EB")

$rows = @()
for ($i = 0; $i -lt 5; $i++) {
    $dismissEl = $window.FindName("RowDismiss$i")
    $dismissEl.Tag = $i
    $dismissEl.Add_MouseEnter({ param($s, $e); $s.Foreground = $brushLight })
    $dismissEl.Add_MouseLeave({ param($s, $e); $s.Foreground = $brushGray })
    $dismissEl.Add_MouseLeftButtonDown({
        param($s, $e)
        $e.Handled = $true
        $idx = [int]$s.Tag
        if ($idx -ge 0 -and $idx -lt $script:displayedSessionIds.Count) {
            $cid = $script:displayedSessionIds[$idx]
            if ($cid) { Remove-SingleSession $cid }
        }
    })
    $rows += [PSCustomObject]@{
        Grid    = $window.FindName("Row$i")
        Dot     = $window.FindName("RowDot$i")
        Title   = $window.FindName("RowTitle$i")
        Status  = $window.FindName("RowStatus$i")
        Timer   = $window.FindName("RowTimer$i")
        Dismiss = $dismissEl
    }
}

function Get-StatusBrush([string]$status) {
    switch ($status) {
        "thinking"   { return $brushBlue }
        "tool_done"  { return $brushAmber }
        "bg_running" { return $brushPurple }
        "done"       { return $brushGreen }
        "error"      { return $brushRed }
        "canceled"   { return $brushGray }
        "stale"      { return $brushGray }
        default      { return $brushGray }
    }
}

function Test-ActiveStatus([string]$status) {
    return ($status -eq "thinking" -or $status -eq "tool_done" -or $status -eq "bg_running")
}

$script:anchorRight  = 0.0
$script:anchorBottom = 0.0
$script:isDragging   = $false
$script:anchorReady  = $false

function Apply-AnchorPosition {
    if (-not $script:anchorReady -or $script:isDragging) { return }
    $workArea = [System.Windows.SystemParameters]::WorkArea
    $w = $window.ActualWidth
    $h = $window.ActualHeight
    if ($w -le 0 -or $h -le 0) { return }

    $newLeft = $script:anchorRight - $w
    $newTop  = $script:anchorBottom - $h
    if ($newLeft -lt $workArea.Left) { $newLeft = $workArea.Left }
    if ($newTop -lt $workArea.Top)   { $newTop  = $workArea.Top }
    $window.Left = $newLeft
    $window.Top  = $newTop
}

function Set-BottomRightPosition {
    $workArea = [System.Windows.SystemParameters]::WorkArea
    $window.UpdateLayout()
    $script:anchorRight  = $workArea.Right - 16
    $script:anchorBottom = $workArea.Bottom - 72
    $script:anchorReady  = $true
    Apply-AnchorPosition
}

function Show-PillWindow {
    if (-not $window.IsVisible) {
        $window.Show()
    }
    if (-not $script:anchorReady) {
        Set-BottomRightPosition
    } else {
        Apply-AnchorPosition
    }
    $hwnd = (New-Object System.Windows.Interop.WindowInteropHelper($window)).Handle
    if ($hwnd -ne [IntPtr]::Zero) {
        [AntigravityStatusPillWin32]::ShowWindow($hwnd, 4) | Out-Null
    }
}

function Test-AntigravityRunning {
    $procs = Get-Process -Name "Antigravity" -ErrorAction SilentlyContinue
    return ($null -ne $procs -and @($procs).Count -gt 0)
}

$script:isAgyRunning      = Test-AntigravityRunning
$script:tickCounter       = 0
$script:pulsePhase        = 0.0
$script:collapseCountdown = 0

$window.Add_Loaded({
    Set-BottomRightPosition
})

$window.Add_SizeChanged({
    Apply-AnchorPosition
})

$pillBorder.Add_MouseLeftButtonDown({
    if ($_.Handled) { return }
    if ($_.ButtonState -eq [System.Windows.Input.MouseButtonState]::Pressed) {
        $script:isDragging = $true
        try {
            $window.DragMove()
        } finally {
            $script:isDragging = $false
            if ($window.ActualWidth -gt 0 -and $window.ActualHeight -gt 0) {
                $script:anchorRight  = $window.Left + $window.ActualWidth
                $script:anchorBottom = $window.Top + $window.ActualHeight
                $script:anchorReady  = $true
            }
        }
    }
})

$window.Add_MouseEnter({
    $window.Opacity = 1.0
    $script:collapseCountdown = 0
})

$window.Add_MouseLeave({
    if (-not [bool]$menuPinExpand.IsChecked) {
        $script:collapseCountdown = 2
    }
})

$menuClearState.Add_Click({
    Clear-AllSessions
})

$menuAutoHide.Add_Click({
    if (-not [bool]$menuAutoHide.IsChecked) {
        Show-PillWindow
    }
})

$menuTop.Add_Click({
    $window.Topmost = [bool]$menuTop.IsChecked
})

$menuReset.Add_Click({
    Set-BottomRightPosition
})

$menuClose.Add_Click({
    $window.Close()
})

function Format-Elapsed([int]$sec) {
    if ($sec -lt 0) { $sec = 0 }
    if ($sec -lt 60) { return "${sec}s" }
    $m = [Math]::Floor($sec / 60)
    $s = $sec % 60
    return ("{0}m{1:00}s" -f $m, $s)
}

function Load-Sessions([int64]$nowMs) {
    $list = @()
    if (-not (Test-Path -LiteralPath $stateFile)) { return $list }
    try {
        $raw = [System.IO.File]::ReadAllText($stateFile, [System.Text.Encoding]::UTF8)
        if ($raw.Trim().Length -eq 0) { return $list }
        $doc = $raw | ConvertFrom-Json
    } catch {
        return $list
    }

    if ($null -eq $doc) { return $list }

    if ($doc.version -eq 2 -and $null -ne $doc.sessions) {
        foreach ($prop in $doc.sessions.PSObject.Properties) {
            $s = $prop.Value
            if ($null -eq $s) { continue }
            $ageSec = [int][Math]::Floor(($nowMs - [int64]$s.updatedAtMs) / 1000)
            $st = [string]$s.status
            if ($st -eq "bg_running" -and $ageSec -gt 900) { continue }
            if (($st -eq "thinking" -or $st -eq "tool_done") -and $ageSec -gt 180) { continue }
            $list += $s
        }
    } elseif ($doc.status) {
        $list += $doc
    }

    $sorted = $list | Sort-Object -Property @{
        Expression = { if (Test-ActiveStatus ([string]$_.status)) { 0 } else { 1 } }
    }, @{
        Expression = { -[int64]$_.updatedAtMs }
    }

    $active = @($sorted | Where-Object { Test-ActiveStatus ([string]$_.status) })
    $recentDone = @($sorted | Where-Object {
        (-not (Test-ActiveStatus ([string]$_.status))) -and ([int][Math]::Floor(($nowMs - [int64]$_.updatedAtMs) / 1000) -le 90)
    })

    if ($active.Count -gt 0) {
        $combined = @($active) + @($recentDone)
        return @($combined | Select-Object -First 5)
    }
    if ($recentDone.Count -gt 0) {
        return @($recentDone | Select-Object -First 3)
    }
    if (@($sorted).Count -gt 0) {
        return @($sorted | Select-Object -First 1)
    }
    return @()
}

function Resolve-DisplayTitles($sessions) {
    $wsCounts = @{}
    foreach ($s in $sessions) {
        $ws = [string]$s.workspaceName
        if ($ws) {
            if ($wsCounts.ContainsKey($ws)) { $wsCounts[$ws]++ } else { $wsCounts[$ws] = 1 }
        }
    }
    $titles = @()
    $idx = 1
    foreach ($s in $sessions) {
        $ws = [string]$s.workspaceName
        $hint = [string]$s.promptHint
        if ($ws -and $wsCounts[$ws] -gt 1 -and $hint) {
            $titles += $hint
        } elseif ($ws) {
            $titles += $ws
        } elseif ($hint) {
            $titles += $hint
        } else {
            $titles += "会话 $idx"
        }
        $idx++
    }
    return $titles
}

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(250)
$timer.Add_Tick({
    $script:tickCounter++
    if ($script:tickCounter -ge 6) {
        $script:tickCounter = 0
        $script:isAgyRunning = Test-AntigravityRunning
        if ([bool]$menuAutoHide.IsChecked) {
            if ($script:isAgyRunning) {
                if (-not $window.IsVisible) {
                    Show-PillWindow
                }
            } else {
                if ($window.IsVisible) {
                    $window.Hide()
                }
                return
            }
        }
    }

    if (-not $window.IsVisible) {
        return
    }

    $nowMs = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
    $sessions = @(Load-Sessions $nowMs)
    $count = $sessions.Count

    $script:pulsePhase += 0.45
    $wave = 0.16 + 0.36 * (0.5 + 0.5 * [Math]::Sin($script:pulsePhase))

    if ($count -eq 0) {
        $expandedPanel.Visibility = [System.Windows.Visibility]::Collapsed
        $summaryPanel.Visibility  = [System.Windows.Visibility]::Visible
        $pillBorder.CornerRadius  = New-Object System.Windows.CornerRadius(18)
        for ($i = 0; $i -lt 4; $i++) {
            $dotSlots[$i].Slot.Visibility = if ($i -eq 0) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
        }
        $dotSlots[0].Dot.Fill     = $brushGray
        $dotSlots[0].Halo.Fill    = $brushGray
        $dotSlots[0].Halo.Opacity = 0.12
        $summaryStatus.Text       = "Antigravity 待命中"
        $summaryTimer.Text        = ""
        $countBadge.Visibility    = [System.Windows.Visibility]::Collapsed
        if (-not $window.IsMouseOver) { $window.Opacity = 0.80 }
        return
    }

    $titles = Resolve-DisplayTitles $sessions
    $activeCount = @($sessions | Where-Object { Test-ActiveStatus ([string]$_.status) }).Count

    $wantExpanded = $false
    if ($count -gt 1) {
        if ([bool]$menuPinExpand.IsChecked -or $window.IsMouseOver) {
            $wantExpanded = $true
            $script:collapseCountdown = 0
        } elseif ($script:collapseCountdown -gt 0) {
            $script:collapseCountdown--
            $wantExpanded = $true
        }
    }

    if ($wantExpanded) {
        $summaryPanel.Visibility  = [System.Windows.Visibility]::Collapsed
        $expandedPanel.Visibility = [System.Windows.Visibility]::Visible
        $pillBorder.CornerRadius  = New-Object System.Windows.CornerRadius(14)
        $expandedHeader.Text      = if ($activeCount -gt 0) { "并行会话 · $activeCount 进行中 / 共 $count" } else { "近期会话 · 共 $count" }

        for ($i = 0; $i -lt 5; $i++) {
            if ($i -lt $count) {
                $s = $sessions[$i]
                $script:displayedSessionIds[$i] = [string]$s.conversationId
                $st = [string]$s.status
                $ageSec = [int][Math]::Floor(($nowMs - [int64]$s.updatedAtMs) / 1000)
                $isStale = (($st -eq "thinking" -or $st -eq "tool_done") -and $ageSec -ge 120)

                $rows[$i].Grid.Visibility = [System.Windows.Visibility]::Visible
                $rows[$i].Dot.Fill        = Get-StatusBrush $(if ($isStale) { "stale" } else { $st })
                $rows[$i].Title.Text      = $titles[$i]
                if ($isStale) {
                    $elapsed = [int][Math]::Floor(($nowMs - [int64]$s.turnStartMs) / 1000)
                    $rows[$i].Status.Text = "耗时较久 / 或已终止"
                    $rows[$i].Timer.Text  = Format-Elapsed $elapsed
                } elseif (Test-ActiveStatus $st) {
                    $elapsed = [int][Math]::Floor(($nowMs - [int64]$s.turnStartMs) / 1000)
                    $rows[$i].Status.Text = if ($s.label) { [string]$s.label } else { "处理中…" }
                    $rows[$i].Timer.Text  = Format-Elapsed $elapsed
                } else {
                    $dur = if ($s.lastDurationSec) { [int]$s.lastDurationSec } else { 0 }
                    $rows[$i].Status.Text = if ($s.label) { [string]$s.label } else { "已完成" }
                    $rows[$i].Timer.Text  = if ($dur -gt 0) { Format-Elapsed $dur } else { "" }
                }
            } else {
                $script:displayedSessionIds[$i] = ""
                $rows[$i].Grid.Visibility = [System.Windows.Visibility]::Collapsed
            }
        }
        $window.Opacity = 1.0
    } else {
        $expandedPanel.Visibility = [System.Windows.Visibility]::Collapsed
        $summaryPanel.Visibility  = [System.Windows.Visibility]::Visible
        $pillBorder.CornerRadius  = New-Object System.Windows.CornerRadius(18)

        $dotCount = [Math]::Min($count, 4)
        for ($i = 0; $i -lt 4; $i++) {
            if ($i -lt $dotCount) {
                $s = $sessions[$i]
                $st = [string]$s.status
                $ageSec = [int][Math]::Floor(($nowMs - [int64]$s.updatedAtMs) / 1000)
                $isStale = (($st -eq "thinking" -or $st -eq "tool_done") -and $ageSec -ge 120)
                $b = Get-StatusBrush $(if ($isStale) { "stale" } else { $st })
                $dotSlots[$i].Slot.Visibility = [System.Windows.Visibility]::Visible
                $dotSlots[$i].Dot.Fill        = $b
                $dotSlots[$i].Halo.Fill       = $b
                $dotSlots[$i].Halo.Opacity    = if ((-not $isStale) -and (Test-ActiveStatus $st)) { $wave } else { 0.14 }
            } else {
                $dotSlots[$i].Slot.Visibility = [System.Windows.Visibility]::Collapsed
            }
        }

        $primary = $sessions[0]
        $pStatus = [string]$primary.status
        $pTitle  = $titles[0]
        $pAgeSec = [int][Math]::Floor(($nowMs - [int64]$primary.updatedAtMs) / 1000)
        $pStale  = (($pStatus -eq "thinking" -or $pStatus -eq "tool_done") -and $pAgeSec -ge 120)

        if ($pStale) {
            $elapsed = [int][Math]::Floor(($nowMs - [int64]$primary.turnStartMs) / 1000)
            $summaryStatus.Text = if ($count -gt 1) { "$pTitle · 耗时较久 / 或已终止" } else { "耗时较久 / 或已终止" }
            $summaryTimer.Text  = Format-Elapsed $elapsed
            if (-not $window.IsMouseOver) { $window.Opacity = 0.82 }
        } elseif (Test-ActiveStatus $pStatus) {
            $elapsed = [int][Math]::Floor(($nowMs - [int64]$primary.turnStartMs) / 1000)
            $pLabel  = if ($primary.label) { [string]$primary.label } else { "正在思考中…" }
            $summaryStatus.Text = if ($count -gt 1) { "$pTitle · $pLabel" } else { $pLabel }
            $summaryTimer.Text  = Format-Elapsed $elapsed
            $window.Opacity     = 1.0
        } else {
            $dur = if ($primary.lastDurationSec) { [int]$primary.lastDurationSec } else { 0 }
            $endLabel = if ($pStatus -eq "canceled") { "已手动终止" } elseif ($pStatus -eq "error") { "执行异常" } else { "本轮已完成" }
            $summaryStatus.Text = if ($count -gt 1) { "$pTitle · $endLabel" } else { $endLabel }
            $summaryTimer.Text  = if ($dur -gt 0) { "耗时 $(Format-Elapsed $dur)" } else { "" }
            if (-not $window.IsMouseOver) {
                $window.Opacity = if ($pAgeSec -gt 15) { 0.78 } else { 0.96 }
            }
        }

        if ($count -gt 1) {
            $countBadge.Visibility = [System.Windows.Visibility]::Visible
            $countBadgeText.Text   = "+$($count - 1)"
        } else {
            $countBadge.Visibility = [System.Windows.Visibility]::Collapsed
        }
    }
})

$window.Add_Closed({
    $timer.Stop()
    try { $mutex.ReleaseMutex() } catch {}
    $mutex.Dispose()
    $app.Shutdown()
})

if ($script:isAgyRunning -or -not [bool]$menuAutoHide.IsChecked) {
    Show-PillWindow
}

$timer.Start()
[void]$app.Run()
