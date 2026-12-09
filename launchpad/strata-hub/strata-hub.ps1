# Strata 启动台 V0.2.2 - WPF 统一启动器 (无外部依赖)
# V0.2.2: 最小化唤回修复(互斥救援改 EnumWindows 按标题匹配+恢复重合成保险+最小化tooltip救援提示)
# V0.2.1: 停止按键重设计(玻璃拟态同卡片族+矢量停止块+悬停暖红+无模型时半透明affordance)
# V0.2: 胶囊改全局周期刷新(修复模型加载慢于20s时Waiting永不更新) + 右下角"停止模型"按键(只停模型不关台)
# V0.1: 播完背景=真·最后一帧(去除120ms回跳的停顿感) + 任务栏图标=扇影少女(Window.Icon手动ICO解包)
# V0.1: 窗口放大至 832x512(用户指定: Running 标签挡背景角色眼睛; 卡片区保持原位不动)
# 开屏播放启动视频(全幅无边框) -> 末段卡片同步滑入 -> 播完冻结末帧作背景
# 点击卡片隐藏窗口拉起启动器, 启动台保留; X 按钮: 有模型在跑先确认(连模型一起关); - 最小化
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

# ---------- V0.1: 独立任务栏身份 (AppUserModelID) ----------
# powershell.exe 宿主默认把窗口归入 PowerShell 任务栏组, 组按钮图标=进程注册图标(PowerShell 徽标),
# 单设 Window.Icon 不生效; 显式设 AUMID 让启动台拥有独立任务栏按钮, 按钮图标回落到窗口图标(扇影少女)。
try {
    Add-Type -Namespace Win32 -Name HubAumid -MemberDefinition @'
[DllImport("shell32.dll", CharSet = CharSet.Unicode)]
public static extern int SetCurrentProcessExplicitAppUserModelID(string appID);
'@
    [Win32.HubAumid]::SetCurrentProcessExplicitAppUserModelID('Strata.Hub') | Out-Null
} catch {}

# ---------- 单实例保护: 重复双击只聚焦已有窗口 ----------
try {
    # V0.2.2: 唤回旧窗口改用 EnumWindows 按标题匹配 —— 实测本机 FindWindow 对中文标题
    # 返回 0 而 EnumWindows 能看到同一窗口(环境级怪癖), 单实例互斥的"再双击快捷方式唤回"
    # 救援路径因此曾经空转; EnumWindows 路径实机验证可靠。
    Add-Type -Namespace Win32 -Name HubSingleton -MemberDefinition @'
public delegate bool EnumWindowsProc(System.IntPtr h, System.IntPtr l);
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(System.IntPtr h, System.Text.StringBuilder sb, int n);
[DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, System.IntPtr l);
[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int cmd);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr h);
'@
    $script:hubMutex = New-Object System.Threading.Mutex($false, 'StrataHubSingleton')
    if (-not $script:hubMutex.WaitOne(0)) {
        $script:rescueHwnd = [IntPtr]::Zero
        $script:rescueTitle = 'Strata 启动台'
        $cb = [Win32.HubSingleton+EnumWindowsProc]{
            param($h, $l)
            try {
                $sb = New-Object System.Text.StringBuilder 256
                [Win32.HubSingleton]::GetWindowTextW($h, $sb, 256) | Out-Null
                if ($sb.ToString() -eq $script:rescueTitle) { $script:rescueHwnd = $h; return $false }
            } catch {}
            return $true
        }
        [Win32.HubSingleton]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
        $hwnd = $script:rescueHwnd
        if ($hwnd -ne [IntPtr]::Zero) {
            [Win32.HubSingleton]::ShowWindow($hwnd, 9) | Out-Null    # SW_RESTORE
            [Win32.HubSingleton]::SetForegroundWindow($hwnd) | Out-Null
        }
        exit 0
    }
} catch {}

# 窗口 832x512 (V0.1 用户指定放大; 宽高比 1.625 与视频 exact 匹配, 零黑边)
[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        Width="832" Height="512" WindowStartupLocation="CenterScreen"
        Title="Strata 启动台" Focusable="True">
  <Border x:Name="rootBorder" CornerRadius="18" Background="#FF141420" BorderThickness="0">
    <Grid>
      <MediaElement x:Name="vid" Stretch="Uniform" LoadedBehavior="Manual" UnloadedBehavior="Stop">
        <MediaElement.OpacityMask>
          <DrawingBrush Stretch="Fill">
            <DrawingBrush.Drawing>
              <GeometryDrawing Brush="White"
                Geometry="M 18,0 L 814,0 Q 832,0 832,18 L 832,494 Q 832,512 814,512 L 18,512 Q 0,512 0,494 L 0,18 Q 0,0 18,0 Z"/>
            </DrawingBrush.Drawing>
          </DrawingBrush>
        </MediaElement.OpacityMask>
      </MediaElement>
      <Grid Margin="22,16,22,14">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="*"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <TextBlock x:Name="titleLabel" Grid.Row="0" Text="Strata 启动台"
                   Foreground="#FFE8E8F0" FontSize="24" FontWeight="Bold" Margin="2,0,0,2">
          <TextBlock.Effect><DropShadowEffect BlurRadius="8" ShadowDepth="0" Color="Black" Opacity="0.7"/></TextBlock.Effect>
        </TextBlock>
        <TextBlock x:Name="hintLabel" Grid.Row="1" Text="选择一个模型启动器 · Esc 取消"
                   Foreground="#FFB8B8CC" FontSize="13" Margin="2,0,0,10">
          <TextBlock.Effect><DropShadowEffect BlurRadius="6" ShadowDepth="0" Color="Black" Opacity="0.7"/></TextBlock.Effect>
        </TextBlock>
        <StackPanel Grid.Row="0" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top">
          <Button x:Name="minBtn" Width="36" Height="36" Content="—" FontSize="16" Foreground="#FFB8B8CC"
                  Background="Transparent" BorderThickness="0" Cursor="Hand" ToolTip="最小化 (任务栏点不醒时, 双击桌面快捷方式可唤回)" Margin="0,0,8,0">
            <Button.Template>
              <ControlTemplate TargetType="Button">
                <Border x:Name="cb" CornerRadius="8" Background="{TemplateBinding Background}">
                  <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                </Border>
                <ControlTemplate.Triggers>
                  <Trigger Property="IsMouseOver" Value="True">
                    <Setter TargetName="cb" Property="Background" Value="#FF3A3A4E"/>
                    <Setter Property="Foreground" Value="#FFF0F0F8"/>
                  </Trigger>
                </ControlTemplate.Triggers>
              </ControlTemplate>
            </Button.Template>
          </Button>
          <Button x:Name="closeBtn" Width="36" Height="36" Content="✕" FontSize="16" Foreground="#FFB8B8CC"
                  Background="Transparent" BorderThickness="0" Cursor="Hand" ToolTip="关闭">
            <Button.Template>
              <ControlTemplate TargetType="Button">
                <Border x:Name="cb" CornerRadius="8" Background="{TemplateBinding Background}">
                  <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                </Border>
                <ControlTemplate.Triggers>
                  <Trigger Property="IsMouseOver" Value="True">
                    <Setter TargetName="cb" Property="Background" Value="#FF4A2A30"/>
                    <Setter Property="Foreground" Value="#FFF0F0F8"/>
                  </Trigger>
                </ControlTemplate.Triggers>
              </ControlTemplate>
            </Button.Template>
          </Button>
        </StackPanel>
        <Grid x:Name="cardsHost" Grid.Row="2" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <Border x:Name="card0" Grid.Row="0" CornerRadius="12" Background="#7F101018"
                  BorderBrush="#26FFFFFF" BorderThickness="1" Padding="12,8" Margin="0,0,0,8">
            <Border.Effect><DropShadowEffect BlurRadius="12" ShadowDepth="0" Color="Black" Opacity="0.55"/></Border.Effect>
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>

              <StackPanel Grid.Column="1" VerticalAlignment="Center">
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="Qwen4 · Q4_K_XL · Strata" Foreground="#FFF0F0F8" FontSize="17" FontWeight="SemiBold"/>
                  <Border x:Name="pill0" CornerRadius="10" Background="#FF36D198" Padding="8,2" Margin="10,0,0,0" VerticalAlignment="Center" Visibility="Collapsed">
                    <TextBlock x:Name="pillText0" Text="Running" Foreground="#FF101422" FontSize="10" FontWeight="Bold"/>
                  </Border>
                </StackPanel>
                <TextBlock x:Name="sub0" Foreground="#FFC8C8DC" FontSize="13" Margin="0,3,0,0"/>
              </StackPanel>
              <TextBlock Grid.Column="2" Text="›" Foreground="#FFE0E0F0" FontSize="30" VerticalAlignment="Center" Margin="8,0,6,0"/>
            </Grid>
          </Border>
          <Border x:Name="card1" Grid.Row="1" CornerRadius="12" Background="#7F101018"
                  BorderBrush="#26FFFFFF" BorderThickness="1" Padding="12,8" Margin="0,0,0,8">
            <Border.Effect><DropShadowEffect BlurRadius="12" ShadowDepth="0" Color="Black" Opacity="0.55"/></Border.Effect>
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>

              <StackPanel Grid.Column="1" VerticalAlignment="Center">
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="Qwen4 · Q4_K_XL · Strata (GPU1)" Foreground="#FFF0F0F8" FontSize="17" FontWeight="SemiBold"/>
                  <Border x:Name="pill1" CornerRadius="10" Background="#FF36D198" Padding="8,2" Margin="10,0,0,0" VerticalAlignment="Center" Visibility="Collapsed">
                    <TextBlock x:Name="pillText1" Text="Running" Foreground="#FF101422" FontSize="10" FontWeight="Bold"/>
                  </Border>
                </StackPanel>
                <TextBlock x:Name="sub1" Foreground="#FFC8C8DC" FontSize="13" Margin="0,3,0,0"/>
              </StackPanel>
              <TextBlock Grid.Column="2" Text="›" Foreground="#FFE0E0F0" FontSize="30" VerticalAlignment="Center" Margin="8,0,6,0"/>
            </Grid>
          </Border>
          <Border x:Name="card2" Grid.Row="2" CornerRadius="12" Background="#7F101018"
                  BorderBrush="#26FFFFFF" BorderThickness="1" Padding="12,8" Margin="0,0,0,8">
            <Border.Effect><DropShadowEffect BlurRadius="12" ShadowDepth="0" Color="Black" Opacity="0.55"/></Border.Effect>
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>

              <StackPanel Grid.Column="1" VerticalAlignment="Center">
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="Qwen3.8 · Q4_K_XL · Strata" Foreground="#FFF0F0F8" FontSize="17" FontWeight="SemiBold"/>
                  <Border x:Name="pill2" CornerRadius="10" Background="#FF36D198" Padding="8,2" Margin="10,0,0,0" VerticalAlignment="Center" Visibility="Collapsed">
                    <TextBlock x:Name="pillText2" Text="Running" Foreground="#FF101422" FontSize="10" FontWeight="Bold"/>
                  </Border>
                </StackPanel>
                <TextBlock x:Name="sub2" Foreground="#FFC8C8DC" FontSize="13" Margin="0,3,0,0"/>
              </StackPanel>
              <TextBlock Grid.Column="2" Text="›" Foreground="#FFE0E0F0" FontSize="30" VerticalAlignment="Center" Margin="8,0,6,0"/>
            </Grid>
          </Border>
          <Border x:Name="card3" Grid.Row="3" CornerRadius="12" Background="#7F101018"
                  BorderBrush="#26FFFFFF" BorderThickness="1" Padding="12,8" Margin="0,0,0,8">
            <Border.Effect><DropShadowEffect BlurRadius="12" ShadowDepth="0" Color="Black" Opacity="0.55"/></Border.Effect>
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>

              <StackPanel Grid.Column="1" VerticalAlignment="Center">
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="Qwen3.8 · Q4_K_XL · Strata x1.5" Foreground="#FFF0F0F8" FontSize="17" FontWeight="SemiBold"/>
                  <Border x:Name="pill3" CornerRadius="10" Background="#FF36D198" Padding="8,2" Margin="10,0,0,0" VerticalAlignment="Center" Visibility="Collapsed">
                    <TextBlock x:Name="pillText3" Text="Running" Foreground="#FF101422" FontSize="10" FontWeight="Bold"/>
                  </Border>
                </StackPanel>
                <TextBlock x:Name="sub3" Foreground="#FFC8C8DC" FontSize="13" Margin="0,3,0,0"/>
              </StackPanel>
              <TextBlock Grid.Column="2" Text="›" Foreground="#FFE0E0F0" FontSize="30" VerticalAlignment="Center" Margin="8,0,6,0"/>
            </Grid>
          </Border>
        </Grid>
        <Border x:Name="stopBtn" Grid.Row="3" CornerRadius="10" Background="#7F101018" BorderBrush="#26FFFFFF" BorderThickness="1"
                Padding="10,5" Margin="0,8,0,0" HorizontalAlignment="Right" Cursor="Hand"
                ToolTip="只停止当前运行的模型服务, 启动台保留">
          <Border.Effect><DropShadowEffect BlurRadius="12" ShadowDepth="0" Color="Black" Opacity="0.55"/></Border.Effect>
          <StackPanel Orientation="Horizontal">
            <Border x:Name="stopGlyph" Width="9" Height="9" CornerRadius="2" Background="#FFE07070" VerticalAlignment="Center"/>
            <TextBlock Text=" 停止模型" Foreground="#FFE8E8F0" FontSize="12" VerticalAlignment="Center" Margin="7,0,0,0"/>
          </StackPanel>
        </Border>
      </Grid>
    </Grid>
  </Border>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

# ---------- 任务栏/窗口图标 (V0.1) ----------
# 桌面快捷方式 .lnk 的图标只管资源管理器; 运行中窗口的任务栏按钮取 Window.Icon,
# 未设置时回落到宿主 powershell.exe 的默认图标(用户看到的就是 PowerShell 徽标)。
# PS5.1 雷区: IconBitmapDecoder 必炸(无 BitmapCacheMode 枚举) → 手动解析 ICO 目录取 PNG payload。
$script:icoStreams = @()
function Load-IcoSource([string]$path) {
    $bytes = [System.IO.File]::ReadAllBytes($path)
    $count = [BitConverter]::ToUInt16($bytes, 4)   # V0.1 fix: count 在 offset 4; offset 2 是 type 字段(读出=1 会只取 16x16 首帧)
    $bestW = 0; $bestSize = 0; $bestOff = 0
    for ($i = 0; $i -lt $count; $i++) {
        $e = 6 + $i * 16
        $w = $bytes[$e]; if ($w -eq 0) { $w = 256 }
        $size = [BitConverter]::ToUInt32($bytes, $e + 8)
        $off = [BitConverter]::ToUInt32($bytes, $e + 12)
        if (($w * $w) -gt ($bestW * $bestW)) { $bestW = $w; $bestSize = $size; $bestOff = $off }
    }
    if ($bestSize -le 0) { return $null }
    $payload = New-Object 'byte[]' $bestSize
    [Array]::Copy($bytes, $bestOff, $payload, 0, $bestSize)
    $ms = New-Object System.IO.MemoryStream(,$payload)
    $img = New-Object System.Windows.Media.Imaging.BitmapImage
    $img.BeginInit(); $img.StreamSource = $ms; $img.EndInit(); $img.Freeze()
    $script:icoStreams += $ms
    return $img
}
try {
    $icoPath = Join-Path $env:USERPROFILE 'Strata\icons\desktop\strata-hub.ico'
    if (Test-Path -LiteralPath $icoPath) {
        $hubIcon = Load-IcoSource $icoPath
        if ($hubIcon) { $window.Icon = $hubIcon }
    }
} catch {}

# ---------- 数据 ----------
$lnks = @(
    (Join-Path $env:USERPROFILE 'Desktop\Qwen4 · Q4_K_XL · Strata.lnk'),
    (Join-Path $env:USERPROFILE 'Desktop\Qwen4 · Q4_K_XL · Strata (GPU1).lnk'),
    (Join-Path $env:USERPROFILE 'Desktop\Qwen3.8 · Q4_K_XL · Strata.lnk'),
    (Join-Path $env:USERPROFILE 'Desktop\Qwen3.8 · Q4_K_XL · Strata x1.5.lnk')
)
$subs = @(
    '双卡 · 端口 8100 · 上下文 1M (启动可选 8K~1M)',
    '仅 GPU1 · 端口 8100 · 上下文 1M (启动可选 8K~1M)',
    '双卡 · 端口 8000 · 上下文 256K',
    '双卡 · 端口 8000 · 上下文 256K'
)
$videoPath = Join-Path $env:USERPROFILE 'Strata\splash\splash_wide.mp4'



# ---------- 模型运行检测 / 停止 (TcpClient 毫秒级, 告别 CIM 卡顿) ----------
function Test-Port([int]$port) {
    try {
        $c = New-Object System.Net.Sockets.TcpClient
        $done = $c.BeginConnect('127.0.0.1', $port, $null, $null).AsyncWaitHandle.WaitOne(300)
        $alive = $done -and $c.Connected
        $c.Close()
        return $alive
    } catch { return $false }
}
function Test-ModelRunning {
    # 端口在听 OR 服务进程存在 (服务器启动头几秒还没绑端口, 进程检测兜底)
    if ((Test-Port 8000) -or (Test-Port 8100)) { return $true }
    try {
        if (Get-Process strata, strata-vision -ErrorAction Stop) { return $true }
        $py = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction Stop |
            Where-Object { $_.CommandLine -match 'server\.py' })
        if ($py.Count -gt 0) { return $true }
    } catch {}
    return $false
}
function Get-RunningCards {
    $set = @{}
    $sp = @()
    try {
        $sp = @(Get-CimInstance Win32_Process -Filter "Name='strata.exe' OR Name='python.exe'" -ErrorAction Stop |
            Where-Object { $_.CommandLine -match 'server\.py' })
    } catch {}
    if (Test-Port 8100) {
        if ($sp | Where-Object { $_.CommandLine -match 'gpu1' }) { $set[1] = $true } else { $set[0] = $true }
    }
    if (Test-Port 8000) {
        if ($sp | Where-Object { $_.CommandLine -match 'x1[._]5' }) { $set[3] = $true } else { $set[2] = $true }
    }
    return $set
}
function Update-RunningBadges {
    try {
        $set = Get-RunningCards
        $bc = [System.Windows.Media.BrushConverter]::new()
        for ($i = 0; $i -lt 4; $i++) {
            $pill = $window.FindName("pill$i")
            $txt = $window.FindName("pillText$i")
            if (-not $pill -or -not $txt) { continue }
            if ($set.ContainsKey($i)) {
                $script:waitingCards.Remove($i)
                $pill.Background = $bc.ConvertFromString('#FF36D198')
                $txt.Text = 'Running'
                $pill.Visibility = [System.Windows.Visibility]::Visible
            } elseif ($script:waitingCards.ContainsKey($i)) {
                $pill.Background = $bc.ConvertFromString('#FFD9A520')
                $txt.Text = 'Waiting'
                $pill.Visibility = [System.Windows.Visibility]::Visible
            } else {
                $pill.Visibility = [System.Windows.Visibility]::Collapsed
            }
        }
        # V0.2.1: affordance —— 无模型在跑时停止按键半透明, 有跑则全亮
        $stop = $window.FindName('stopBtn')
        if ($stop) { $stop.Opacity = 0.45; if ($set.Count -gt 0) { $stop.Opacity = 1.0 } }
    } catch {}
}
function Stop-Models {
    Get-Process strata, strata-vision -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    try {
        Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction Stop |
            Where-Object { $_.CommandLine -match 'server\.py' } |
            ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    } catch {}
}

# ---------- 卡片交互 ----------
$cards = @()
for ($i = 0; $i -lt 4; $i++) {
    $card = $window.FindName("card$i")
    $cards += $card
    $card.Tag = $i
    $window.FindName("sub$i").Text = $subs[$i]
    $card.Add_MouseEnter({
        $s = $args[0]
        $s.Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#99404060')
    })
    $card.Add_MouseLeave({
        $s = $args[0]
        $s.Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#7F101018')
    })
    $card.Add_MouseLeftButtonDown({
        $s = $args[0]
        $idx = [int]$s.Tag
        $sub = $window.FindName("sub$idx")
        $sub.Text = '启动中…'
        $sub.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#FFFFB266')
        # 立刻亮黄 Waiting 胶囊
        $script:waitingCards[$idx] = $true
        Update-RunningBadges
        try {
            $ws = New-Object -ComObject WScript.Shell
            $sc = $ws.CreateShortcut($lnks[$idx])
            if ($sc.TargetPath -match '\.(bat|cmd)$') {
                Start-Process -FilePath 'cmd.exe' -WindowStyle Hidden -ErrorAction Stop `
                    -ArgumentList '/c', ('"' + $sc.TargetPath + '" ' + $sc.Arguments) `
                    -WorkingDirectory $sc.WorkingDirectory
            } else {
                Start-Process -FilePath $sc.TargetPath -WindowStyle Hidden -ErrorAction Stop `
                    -ArgumentList $sc.Arguments -WorkingDirectory $sc.WorkingDirectory
            }
            $sub.Text = '已启动 ✓ 启动台保留'
            $sub.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#FF7EE2A8')
            # V0.2: 延迟刷新一次性定时器(1.5/4/9/20s)移除 —— 模型加载慢于20s时胶囊会永久停在Waiting;
            # 改由全局周期定时器(见文件尾 badgeTimer)每4s刷新, 点击处仅立即刷一次
            Update-RunningBadges
        } catch { $sub.Text = '启动失败: ' + $_.Exception.Message }
        # 不再关闭窗口: 启动台保留
    })
}

# ---------- 卡片入场(与视频结束同步) ----------
$script:cardsShown = $false
$script:waitingCards = @{}
function Show-Cards {
    if ($script:cardsShown) { return }
    $script:cardsShown = $true
    $window.FindName('cardsHost').Visibility = [System.Windows.Visibility]::Visible
    for ($i = 0; $i -lt 4; $i++) {
        $card = $cards[$i]
        $card.Opacity = 0
        $delay = 90 * $i
        $fade = New-Object System.Windows.Media.Animation.DoubleAnimation
        $fade.From = 0.0; $fade.To = 1.0
        $fade.Duration = New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(320))
        $fade.BeginTime = [TimeSpan]::FromMilliseconds($delay)   # BeginTime 是 TimeSpan 类型
        $card.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fade)
        $slide = New-Object System.Windows.Media.Animation.ThicknessAnimation
        $slide.From = New-Object System.Windows.Thickness(0, 46, 0, 10)
        $slide.To = New-Object System.Windows.Thickness(0, 0, 0, 10)
        $slide.Duration = New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(360))
        $slide.BeginTime = [TimeSpan]::FromMilliseconds($delay)
        $card.BeginAnimation([System.Windows.FrameworkElement]::MarginProperty, $slide)
    }
}

# ---------- 视频: 末段提前0.8s出卡片, 播完冻结末帧 ----------
$vid = $window.FindName('vid')
if (Test-Path -LiteralPath $videoPath) {
    $vid.Source = [Uri]$videoPath
    $vid.Visibility = [System.Windows.Visibility]::Visible
    $vid.Add_MediaOpened({
        try {
            $dur = $vid.NaturalDuration.TimeSpan
            if ($dur.TotalMilliseconds -gt 1000) {
                $lead = [Math]::Max(0, $dur.TotalMilliseconds - 2800)   # 卡片提前2.8s滑入(比上版再早2s)
                $t = New-Object System.Windows.Threading.DispatcherTimer
                $t.Interval = New-Object System.TimeSpan(0,0,0,0,([int]$lead))
                # 同上: Tick 用 sender 自停, 不碰局部变量
                $t.Add_Tick({ try { $args[0].Stop(); Show-Cards } catch {} })
                $t.Start()
            } else { Show-Cards }
        } catch { Show-Cards }
    })
    $vid.Add_MediaEnded({
        # V0.1: 不再回跳 120ms —— 回跳会把定格画面拽回"末帧之前", 与播放终点不是同一帧,
        # 产生明显的停顿感。MediaEnded 后 MediaElement 天然保留真·最后一帧作背景, Pause 仅保险停钟。
        try { $args[0].Pause() } catch {}
        Show-Cards
    })
    $vid.Play()
} else {
    Write-Warning "启动视频不存在: $videoPath"
    Show-Cards
}

# ---------- 窗口控制 ----------
$window.Opacity = 0
$wf = New-Object System.Windows.Media.Animation.DoubleAnimation
$wf.From = 0.0; $wf.To = 1.0
$wf.Duration = New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(250))
$window.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $wf)

$window.FindName('titleLabel').Add_MouseLeftButtonDown({ $window.DragMove() })
# 视频空白区域整块可拖拽移动窗口 (卡片/按钮自有点击, 不会触发)
$window.FindName('vid').Add_MouseLeftButtonDown({ $window.DragMove() })
$window.FindName('minBtn').Add_Click({ $window.WindowState = [System.Windows.WindowState]::Minimized })
# ---------- V0.2.2: 恢复时强制重合成+前置 (层叠窗口最小化恢复可能丢表面/失焦) ----------
$script:wasMinimized = $false
$window.Add_StateChanged({
    try {
        $w = $args[0]
        if ($w.WindowState -eq [System.Windows.WindowState]::Minimized) {
            $script:wasMinimized = $true
        } elseif ($script:wasMinimized) {
            $script:wasMinimized = $false
            $w.Topmost = $true; $w.Topmost = $false
            $w.Activate()
        }
    } catch {}
})
# ---------- 自定义暗色确认弹窗 (与启动台同色调, 无角色无图标) ----------
$script:dlgResult = 'No'
function Show-CloseConfirm {
    [xml]$dxaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        Width="400" Height="212" WindowStartupLocation="CenterOwner"
        ShowInTaskbar="False" Title="Strata 启动台" Focusable="True">
  <Border CornerRadius="14" Background="#FF141420" BorderBrush="#FF2A2A3E" BorderThickness="1">
    <Grid x:Name="dlgGrid" Margin="22,18,22,16">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>
      <TextBlock Grid.Row="0" Text="检测到有模型正在运行" Foreground="#FFE8E8F0" FontSize="17" FontWeight="SemiBold"/>
      <TextBlock Grid.Row="1" Text="是否连同模型一起关闭？" Foreground="#FFB8B8CC" FontSize="12" Margin="0,6,0,0"/>
      <TextBlock Grid.Row="2" Text="是 = 停止模型并关闭启动台&#10;否 = 模型继续运行，仅关闭启动台"
                 Foreground="#FF8888A0" FontSize="11" Margin="0,8,0,0"/>
      <StackPanel Grid.Row="3" Orientation="Horizontal" HorizontalAlignment="Right">
        <Border x:Name="noBtn" CornerRadius="10" Background="#FF2A2A3E" Padding="14,7" Margin="0,0,10,0" Cursor="Hand">
          <TextBlock Text="否，仅关闭启动台" Foreground="#FFE8E8F0" FontSize="12"/>
        </Border>
        <Border x:Name="yesBtn" CornerRadius="10" Background="#FF4A2A30" Padding="14,7" Cursor="Hand">
          <TextBlock Text="是，一起关闭" Foreground="#FFF0F0F8" FontSize="12"/>
        </Border>
      </StackPanel>
    </Grid>
  </Border>
</Window>
"@
    $script:dlgResult = 'No'
    HubLog 'dialog: xaml parsed, loading...'
    $dr = New-Object System.Xml.XmlNodeReader $dxaml
    $dlg = [Windows.Markup.XamlReader]::Load($dr)
    HubLog 'dialog: loaded, setting owner'
    $dlg.Owner = $window
    HubLog 'dialog: owner set, showing'
    # null-safe 绑定: 任何一个 FindName 失手都不再炸进程
    $yb = $dlg.FindName('yesBtn'); $nb = $dlg.FindName('noBtn'); $dg = $dlg.FindName('dlgGrid')
    HubLog "dialog: findname yes=$([bool]$yb) no=$([bool]$nb) grid=$([bool]$dg)"
    # 零闭包事件绑定 + 每处理器独立 try/catch (单个失手不再炸 ShowDialog)
    if ($yb) {
        $yb.Add_MouseEnter({ try { $args[0].Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#FF6A3A40') } catch {} })
        $yb.Add_MouseLeave({ try { $args[0].Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#FF4A2A30') } catch {} })
        $yb.Add_MouseLeftButtonDown({ try { $script:dlgResult = 'Yes'; [System.Windows.Window]::GetWindow($args[0]).Close() } catch {} })
    }
    if ($nb) {
        $nb.Add_MouseEnter({ try { $args[0].Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#FF3A3A4E') } catch {} })
        $nb.Add_MouseLeave({ try { $args[0].Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#FF2A2A3E') } catch {} })
        $nb.Add_MouseLeftButtonDown({ try { $script:dlgResult = 'No'; [System.Windows.Window]::GetWindow($args[0]).Close() } catch {} })
    }
    if ($dg) {
        $dg.Add_MouseLeftButtonDown({
            try {
                $orig = $args[1].OriginalSource
                $inBtn = $false
                while ($null -ne $orig) {
                    if ($orig -is [System.Windows.FrameworkElement] -and ($orig.Name -eq 'noBtn' -or $orig.Name -eq 'yesBtn')) { $inBtn = $true; break }
                    $orig = [System.Windows.LogicalTreeHelper]::GetParent($orig)
                }
                if (-not $inBtn) { [System.Windows.Window]::GetWindow($args[0]).DragMove() }
            } catch {}
        })
    }
    $dlg.Add_KeyDown({ try { if ($args[1].Key -eq [System.Windows.Input.Key]::Escape) { $script:dlgResult = 'No'; [System.Windows.Window]::GetWindow($args[0]).Close() } } catch {} })
    $dlg.ShowDialog() | Out-Null
    HubLog "dialog: closed, result=$($script:dlgResult)"
    return $script:dlgResult
}
function HubLog([string]$msg) {
    try { Add-Content -Path (Join-Path $env:USERPROFILE 'Strata\splash\hub_debug.log') -Value ("{0} {1}" -f (Get-Date -Format 'HH:mm:ss.fff'), $msg) -Encoding utf8 } catch {}
}
HubLog ("hub V0.2.2 started, running-at-start=" + (Test-ModelRunning))

# ---------- V0.2: 胶囊全局周期刷新 (修复: 模型加载慢于20s时 Waiting 胶囊永不更新) ----------
$script:hintOrig = $window.FindName('hintLabel').Text
$script:badgeTimer = New-Object System.Windows.Threading.DispatcherTimer
$script:badgeTimer.Interval = New-Object System.TimeSpan(0,0,0,0,4)
# Tick 零闭包: 只调全局函数
$script:badgeTimer.Add_Tick({ try { Update-RunningBadges } catch {} })
$script:badgeTimer.Start()

# ---------- V0.2: 右下角"停止模型"按键 (只停模型服务, 启动台保留) ----------
function Show-HintTemp([string]$msg) {
    $hint = $window.FindName('hintLabel')
    $hint.Text = $msg
    $script:hintLabelRef = $hint
    $bt = New-Object System.Windows.Threading.DispatcherTimer
    $bt.Interval = New-Object System.TimeSpan(0,0,0,0,2500)
    # Tick 零闭包: sender 自停 + 还原提示文案
    $bt.Add_Tick({ try { $args[0].Stop(); $script:hintLabelRef.Text = $script:hintOrig } catch {} })
    $bt.Start()
}
# V0.2.1: 悬停泛暖红(破坏性操作暗示); 常态玻璃底与卡片同族
$window.FindName('stopBtn').Add_MouseEnter({ try { $args[0].Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#994A2A30') } catch {} })
$window.FindName('stopBtn').Add_MouseLeave({ try { $args[0].Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#7F101018') } catch {} })
$window.FindName('stopBtn').Add_MouseLeftButtonDown({
    try {
        $run = Get-RunningCards
        if ($run.Count -eq 0) {
            Show-HintTemp '没有模型在运行'
        } else {
            Stop-Models
            Show-HintTemp '已停止模型服务, 启动台保留'
            Update-RunningBadges
        }
    } catch {}
})

$window.FindName('closeBtn').Add_Click({
    HubLog 'X clicked'
    $running = $false
    try { $running = Test-ModelRunning } catch { HubLog "X: Test-ModelRunning EX: $($_.Exception.Message)" }
    HubLog "X: running=$running"
    if ($running) {
        $r = $null
        try { $r = Show-CloseConfirm } catch { HubLog ("X: Show-CloseConfirm FULL EX: " + $_.Exception.ToString()); $r = 'Err' }
        if ($r -eq 'Yes') { Stop-Models }
        if ($r -eq 'Err') {
            try {
                $fb = [System.Windows.MessageBox]::Show('确认弹窗启动失败。是否停止模型并关闭启动台？', 'Strata 启动台',
                    [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Question)
                if ($fb -eq [System.Windows.MessageBoxResult]::Yes) { Stop-Models }
            } catch {}
        }
        $window.Close()
    } else {
        $window.Close()
    }
})
# 窗口出现时刷新一次 Running 胶囊
Update-RunningBadges
$window.Add_KeyDown({
    if ($_.Key -eq [System.Windows.Input.Key]::Escape) { $window.Close() }
})

$window.ShowDialog() | Out-Null