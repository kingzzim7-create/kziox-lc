# KZIOX LC: a game launcher in the style of the Epic and HoYoPlay launchers, for GTA VI on the
# VIctory-NVIDIA emulator. Keeps the game files in one place, merges updates into them, builds the
# emulator from source, and plays. Settings: KZIOX-Launcher.json next to this file.
# Start it with KZIOX-Launcher.cmd.
# -AutoBuild: build right after starting (the launcher passes it to itself after an update).
param([switch]$AutoBuild)
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
# Started without a console window: any error is shown in a box instead of being lost.
trap { [System.Windows.MessageBox]::Show("KZIOX LC could not start:`n`n$_", 'KZIOX LC', 'OK', 'Error') | Out-Null; exit 1 }

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$configFile = Join-Path $here 'KZIOX-Launcher.json'
$work = Join-Path $here 'kziox-work'
New-Item -ItemType Directory -Force $work | Out-Null

# ---------------- settings ----------------
$defaults = [ordered]@{
    GameDir    = Join-Path $HOME 'KZIOX LC\Game'
    BuildDir   = Join-Path $HOME 'KZIOX LC\Build'
    SavesDir   = Join-Path $HOME 'KZIOX LC\Saves'
    Background = ''
    FrameGen   = $true
    Dlss       = 'quality'
    SeriesS    = $true
    Tuned      = $true
    NanScrub   = $false
}
$cfg = [ordered]@{}
foreach ($k in $defaults.Keys) { $cfg[$k] = $defaults[$k] }
if (Test-Path $configFile) {
    try {
        $saved = Get-Content $configFile -Raw | ConvertFrom-Json
        foreach ($p in $saved.PSObject.Properties) { if ($cfg.Contains($p.Name)) { $cfg[$p.Name] = $p.Value } }
    } catch { }
}
function Save-Config { $cfg | ConvertTo-Json | Set-Content $configFile -Encoding UTF8 }

# ---------------- window ----------------
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="KZIOX LC" Width="1200" Height="690" WindowStartupLocation="CenterScreen"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ResizeMode="CanMinimize"
        FontFamily="Segoe UI" Foreground="#EEF2FA">
  <Window.Resources>
    <Style x:Key="Flat" TargetType="Button">
      <Setter Property="Foreground" Value="#EEF2FA"/>
      <Setter Property="Background" Value="#22FFFFFF"/>
      <Setter Property="BorderBrush" Value="#33FFFFFF"/>
      <Setter Property="Padding" Value="16,9"/>
      <Setter Property="Margin" Value="0,0,10,0"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="BorderBrush" Value="#00D6FF"/>
                <Setter TargetName="b" Property="Background" Value="#3300D6FF"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="b" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Nav" TargetType="Button">
      <Setter Property="Foreground" Value="#8C97B5"/>
      <Setter Property="Width" Value="52"/>
      <Setter Property="Height" Value="52"/>
      <Setter Property="Margin" Value="0,6"/>
      <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/>
      <Setter Property="FontSize" Value="20"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="Transparent" CornerRadius="12">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#1AFFFFFF"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Chrome" TargetType="Button" BasedOn="{StaticResource Nav}">
      <Setter Property="Width" Value="40"/>
      <Setter Property="Height" Value="32"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Margin" Value="0"/>
    </Style>
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="#B3101422"/>
      <Setter Property="BorderBrush" Value="#26FFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="12"/>
      <Setter Property="Padding" Value="18,14"/>
      <Setter Property="Margin" Value="0,0,0,12"/>
    </Style>
    <Style x:Key="Caption" TargetType="TextBlock">
      <Setter Property="Foreground" Value="#8C97B5"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Margin" Value="0,0,0,6"/>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="#DCE3F2"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Margin" Value="0,4,24,4"/>
    </Style>
  </Window.Resources>

  <Border CornerRadius="14" Background="#0A0D16" BorderBrush="#2A3350" BorderThickness="1">
    <Grid>
      <!-- hero background: the gradient, a picture of your choice over it, and a shade for the text -->
      <!-- an original sunset over the sea, palms on the right -->
      <Border CornerRadius="14" ClipToBounds="True">
        <Border.Background>
          <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
            <GradientStop Color="#1A0830" Offset="0"/>
            <GradientStop Color="#4A1259" Offset="0.30"/>
            <GradientStop Color="#C2185B" Offset="0.52"/>
            <GradientStop Color="#FF7A45" Offset="0.64"/>
            <GradientStop Color="#2A0E33" Offset="0.66"/>
            <GradientStop Color="#120A1E" Offset="1"/>
          </LinearGradientBrush>
        </Border.Background>
      </Border>
      <Canvas ClipToBounds="True">
        <!-- the sun on the horizon, with bands -->
        <Ellipse Canvas.Left="640" Canvas.Top="215" Width="300" Height="300" Opacity="0.95">
          <Ellipse.Fill>
            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
              <GradientStop Color="#FFE27A" Offset="0"/>
              <GradientStop Color="#FF8A3D" Offset="0.55"/>
              <GradientStop Color="#FF3D7F" Offset="1"/>
            </LinearGradientBrush>
          </Ellipse.Fill>
          <Ellipse.OpacityMask>
            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
              <GradientStop Color="#FF000000" Offset="0"/>
              <GradientStop Color="#FF000000" Offset="0.55"/>
              <GradientStop Color="#00000000" Offset="0.56"/>
              <GradientStop Color="#FF000000" Offset="0.60"/>
              <GradientStop Color="#FF000000" Offset="0.66"/>
              <GradientStop Color="#00000000" Offset="0.67"/>
              <GradientStop Color="#FF000000" Offset="0.72"/>
              <GradientStop Color="#FF000000" Offset="0.76"/>
              <GradientStop Color="#00000000" Offset="0.77"/>
              <GradientStop Color="#00000000" Offset="1"/>
            </LinearGradientBrush>
          </Ellipse.OpacityMask>
          <Ellipse.Effect><DropShadowEffect Color="#FF6A3D" BlurRadius="60" ShadowDepth="0" Opacity="0.8"/></Ellipse.Effect>
        </Ellipse>
        <!-- the sea's shine under the sun -->
        <Rectangle Canvas.Left="650" Canvas.Top="447" Width="280" Height="3" Fill="#FFB36B" Opacity="0.7"/>
        <Rectangle Canvas.Left="690" Canvas.Top="462" Width="200" Height="3" Fill="#FF8A5C" Opacity="0.5"/>
        <Rectangle Canvas.Left="730" Canvas.Top="478" Width="120" Height="3" Fill="#FF6A6A" Opacity="0.35"/>
        <!-- palms -->
        <Viewbox Canvas.Left="900" Canvas.Top="70" Width="330" Height="560">
          <Canvas Width="300" Height="520">
            <Path Stroke="#0B0612" StrokeThickness="11" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                  Data="M 150,520 C 158,400 168,260 190,120"/>
            <Path Stroke="#0B0612" StrokeThickness="9" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                  Data="M 190,120 C 140,95 95,100 55,140 M 190,120 C 235,85 275,90 300,130 M 190,120 C 170,70 140,45 95,40 M 190,120 C 205,70 240,50 285,55 M 190,120 C 150,125 120,150 105,195 M 190,120 C 230,130 255,160 262,205"/>
            <Path Stroke="#0B0612" StrokeThickness="8" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                  Data="M 60,520 C 64,440 70,360 82,280 M 82,280 C 45,265 18,275 0,300 M 82,280 C 115,255 145,260 165,285 M 82,280 C 70,245 50,228 20,225 M 82,280 C 95,245 120,232 150,236"/>
          </Canvas>
        </Viewbox>
      </Canvas>
      <Border x:Name="Hero" CornerRadius="14" Opacity="0.85"/>
      <Border CornerRadius="14">
        <Border.Background>
          <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
            <GradientStop Color="#33000000" Offset="0"/>
            <GradientStop Color="#00000000" Offset="0.4"/>
            <GradientStop Color="#E6060912" Offset="1"/>
          </LinearGradientBrush>
        </Border.Background>
      </Border>

      <Grid>
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="76"/>
          <ColumnDefinition Width="*"/>
        </Grid.ColumnDefinitions>
        <Grid.RowDefinitions>
          <RowDefinition Height="40"/>
          <RowDefinition Height="*"/>
        </Grid.RowDefinitions>

        <!-- title bar -->
        <Border x:Name="TitleBar" Grid.ColumnSpan="2" Background="Transparent">
          <Grid>
            <StackPanel Orientation="Horizontal" Margin="20,0,0,0" VerticalAlignment="Center">
              <TextBlock Text="KZIOX LC" FontWeight="Bold" FontSize="13" Foreground="#00D6FF"/>
              <TextBlock x:Name="VersionText" FontSize="11" Foreground="#6C7795" Margin="10,1,0,0"/>
            </StackPanel>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,0,8,0">
              <Button x:Name="MinBtn" Style="{StaticResource Chrome}" Content="&#xE921;"/>
              <Button x:Name="CloseBtn" Style="{StaticResource Chrome}" Content="&#xE8BB;"/>
            </StackPanel>
          </Grid>
        </Border>

        <!-- sidebar -->
        <Border Grid.Row="1" Background="#80070A12" CornerRadius="0,0,0,14">
          <StackPanel VerticalAlignment="Top" Margin="0,14,0,0">
            <Button x:Name="NavHome" Style="{StaticResource Nav}" Content="&#xE80F;" ToolTip="Home"/>
            <Button x:Name="NavFiles" Style="{StaticResource Nav}" Content="&#xE8B7;" ToolTip="Game files and build"/>
            <Button x:Name="NavSettings" Style="{StaticResource Nav}" Content="&#xE713;" ToolTip="Settings"/>
            <Button x:Name="NavLogs" Style="{StaticResource Nav}" Content="&#xE9F9;" ToolTip="Open logs"/>
          </StackPanel>
        </Border>

        <!-- pages -->
        <Grid Grid.Row="1" Grid.Column="1" Margin="40,10,40,32">

          <!-- HOME -->
          <Grid x:Name="PageHome">
            <StackPanel x:Name="TitleBlock" VerticalAlignment="Top" Margin="0,30,0,0">
              <TextBlock Text="GTA VI" FontSize="84" FontWeight="Black" FontStyle="Italic" FontFamily="Segoe UI Black">
                <TextBlock.Foreground>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                    <GradientStop Color="#FFE9A8" Offset="0"/>
                    <GradientStop Color="#FF8A5C" Offset="0.5"/>
                    <GradientStop Color="#FF3D9A" Offset="1"/>
                  </LinearGradientBrush>
                </TextBlock.Foreground>
                <TextBlock.Effect><DropShadowEffect Color="#2A0030" BlurRadius="18" ShadowDepth="4" Opacity="0.9"/></TextBlock.Effect>
              </TextBlock>
              <TextBlock Text="on PC  &#183;  VIctory-NVIDIA  &#183;  tuned for RTX 4060 Ti" FontSize="16" Foreground="#FFD9E8" Margin="6,-6,0,0"/>
            </StackPanel>

            <!-- update banner (shown when the repository has a newer version) -->
            <Border x:Name="UpdateBanner" Visibility="Collapsed" VerticalAlignment="Top" HorizontalAlignment="Right"
                    Margin="0,30,0,0" Width="360" Background="#E6101C30" BorderBrush="#00D6FF" BorderThickness="1"
                    CornerRadius="12" Padding="18,14">
              <StackPanel>
                <TextBlock x:Name="UpdateTitle" FontSize="16" FontWeight="Bold" Foreground="#00D6FF"/>
                <TextBlock x:Name="UpdateNotes" FontSize="12" Foreground="#DCE3F2" TextWrapping="Wrap" Margin="0,6,0,12"/>
                <StackPanel Orientation="Horizontal">
                  <Button x:Name="UpdateBtn" Style="{StaticResource Flat}" Content="Update now"/>
                  <Button x:Name="UpdateLater" Style="{StaticResource Flat}" Content="Later"/>
                </StackPanel>
              </StackPanel>
            </Border>

            <Grid VerticalAlignment="Bottom">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <!-- info chips -->
              <WrapPanel VerticalAlignment="Bottom">
                <Border Style="{StaticResource Card}" Margin="0,0,12,0" Width="220">
                  <StackPanel>
                    <TextBlock Text="GAME FILES" Style="{StaticResource Caption}"/>
                    <TextBlock x:Name="ChipGame" FontSize="15" FontWeight="SemiBold"/>
                  </StackPanel>
                </Border>
                <Border Style="{StaticResource Card}" Margin="0,0,12,0" Width="220">
                  <StackPanel>
                    <TextBlock Text="BUILD" Style="{StaticResource Caption}"/>
                    <TextBlock x:Name="ChipBuild" FontSize="15" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
                    <TextBlock Text="Built for RTX 4060 Ti 8 GB" FontSize="11" FontWeight="SemiBold" Foreground="#76B900" Margin="0,3,0,0"/>
                  </StackPanel>
                </Border>
                <Border Style="{StaticResource Card}" Margin="0,0,12,0" Width="180">
                  <StackPanel>
                    <TextBlock Text="LAST SESSION" Style="{StaticResource Caption}"/>
                    <TextBlock x:Name="ChipFps" FontSize="15" FontWeight="SemiBold"/>
                  </StackPanel>
                </Border>
              </WrapPanel>

              <!-- play block -->
              <StackPanel Grid.Column="1" VerticalAlignment="Bottom" Width="330">
                <TextBlock x:Name="Status" FontSize="12" Foreground="#B9C4DE" TextWrapping="Wrap" Margin="2,0,0,8"/>
                <ProgressBar x:Name="Progress" Height="5" Margin="0,0,0,12" Visibility="Collapsed" IsIndeterminate="True"
                             Foreground="#00D6FF" Background="#22FFFFFF" BorderThickness="0"/>
                <Grid>
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                  </Grid.ColumnDefinitions>
                  <Button x:Name="Play" Height="64" FontSize="24" FontWeight="Bold" Cursor="Hand" Foreground="#061018">
                    <Button.Template>
                      <ControlTemplate TargetType="Button">
                        <Border x:Name="b" CornerRadius="12">
                          <Border.Background>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                              <GradientStop Color="#FFB347" Offset="0"/>
                              <GradientStop Color="#FF3D7F" Offset="1"/>
                            </LinearGradientBrush>
                          </Border.Background>
                          <Border.Effect><DropShadowEffect Color="#FF5A7A" BlurRadius="28" ShadowDepth="0" Opacity="0.6"/></Border.Effect>
                          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.88"/></Trigger>
                          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.35"/></Trigger>
                        </ControlTemplate.Triggers>
                      </ControlTemplate>
                    </Button.Template>
                    PLAY
                  </Button>
                  <Button x:Name="QuickSettings" Grid.Column="1" Style="{StaticResource Flat}" Margin="10,0,0,0" Width="64" Height="64"
                          FontFamily="Segoe MDL2 Assets" FontSize="20" Content="&#xE713;" ToolTip="Launch options"/>
                </Grid>
              </StackPanel>
            </Grid>
          </Grid>

          <!-- FILES -->
          <ScrollViewer x:Name="PageFiles" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
            <StackPanel Margin="0,20,0,0" MaxWidth="820" HorizontalAlignment="Left">
              <TextBlock Text="Game files and build" FontSize="28" FontWeight="Bold" Margin="0,0,0,18"/>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="GAME FILES" Style="{StaticResource Caption}"/>
                  <TextBlock x:Name="GamePath" FontSize="14"/>
                  <TextBlock x:Name="GameStatus" FontSize="12" Margin="0,4,0,12"/>
                  <WrapPanel>
                    <Button x:Name="AddGame" Style="{StaticResource Flat}" Content="Add / update game files..."/>
                    <Button x:Name="MoveGame" Style="{StaticResource Flat}" Content="Change folder..."/>
                    <Button x:Name="OpenGame" Style="{StaticResource Flat}" Content="Open folder"/>
                  </WrapPanel>
                  <TextBlock Text="Updates are merged in: new and newer files are copied, nothing is deleted." FontSize="11" Foreground="#8C97B5" Margin="0,10,0,0"/>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="EMULATOR BUILD" Style="{StaticResource Caption}"/>
                  <TextBlock x:Name="BuildName" Text="KZIOX LC Build" FontSize="16" FontWeight="SemiBold"/>
                  <TextBlock Text="Built for RTX 4060 Ti 8 GB  &#183;  DLSS + frame generation" FontSize="12" Foreground="#76B900" Margin="0,2,0,0"/>
                  <TextBlock x:Name="BuildPath" FontSize="11" Opacity="0.55" Margin="0,2,0,0"/>
                  <TextBlock x:Name="BuildStatus" FontSize="12" Margin="0,4,0,12"/>
                  <WrapPanel>
                    <Button x:Name="Build" Style="{StaticResource Flat}" Content="Build"/>
                    <Button x:Name="PickBuild" Style="{StaticResource Flat}" Content="Change folder..."/>
                  </WrapPanel>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="SAVES" Style="{StaticResource Caption}"/>
                  <TextBlock x:Name="SavesPath" FontSize="14" Margin="0,0,0,12"/>
                  <WrapPanel>
                    <Button x:Name="BackupSaves" Style="{StaticResource Flat}" Content="Back up saves"/>
                    <Button x:Name="OpenSaves" Style="{StaticResource Flat}" Content="Open folder"/>
                    <Button x:Name="PickSaves" Style="{StaticResource Flat}" Content="Change folder..."/>
                  </WrapPanel>
                </StackPanel>
              </Border>
            </StackPanel>
          </ScrollViewer>

          <!-- SETTINGS -->
          <ScrollViewer x:Name="PageSettings" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
            <StackPanel Margin="0,20,0,0" MaxWidth="820" HorizontalAlignment="Left">
              <TextBlock Text="Settings" FontSize="28" FontWeight="Bold" Margin="0,0,0,18"/>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="LAUNCH OPTIONS" Style="{StaticResource Caption}"/>
                  <WrapPanel Margin="0,4,0,10">
                    <CheckBox x:Name="OptFG" Content="Frame generation"/>
                    <CheckBox x:Name="OptS" Content="Series S profile (faster)"/>
                    <CheckBox x:Name="OptTuned" Content="KZ speed tuning"/>
                    <CheckBox x:Name="OptNan" Content="NaN scrub"/>
                  </WrapPanel>
                  <StackPanel Orientation="Horizontal">
                    <TextBlock Text="DLSS mode" VerticalAlignment="Center" Foreground="#DCE3F2" Margin="0,0,12,0"/>
                    <ComboBox x:Name="OptDlss" Width="160">
                      <ComboBoxItem Content="quality"/>
                      <ComboBoxItem Content="balanced"/>
                      <ComboBoxItem Content="performance"/>
                      <ComboBoxItem Content="dlaa"/>
                      <ComboBoxItem Content="off"/>
                    </ComboBox>
                  </StackPanel>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="LOOK" Style="{StaticResource Caption}"/>
                  <TextBlock Text="A background picture of your own for the home screen (JPG or PNG)." FontSize="13" Foreground="#DCE3F2" Margin="0,0,0,10"/>
                  <WrapPanel>
                    <Button x:Name="PickBg" Style="{StaticResource Flat}" Content="Choose picture..."/>
                    <Button x:Name="ClearBg" Style="{StaticResource Flat}" Content="Use the default"/>
                  </WrapPanel>
                </StackPanel>
              </Border>
            </StackPanel>
          </ScrollViewer>
        </Grid>
      </Grid>
    </Grid>
  </Border>
</Window>
'@
$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$icon = Join-Path $here 'kziox.ico'
# Read into memory so the file is not held open (updates replace it).
if (Test-Path $icon) {
    $ms = New-Object System.IO.MemoryStream (, [System.IO.File]::ReadAllBytes($icon))
    $window.Icon = [System.Windows.Media.Imaging.BitmapFrame]::Create($ms, 'None', 'OnLoad')
}
$ui = @{}
$xaml.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object {
    $n = $_.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($n) { $ui[$n] = $window.FindName($n) }
}

# ---------------- helpers ----------------
function Set-Status([string]$text) { $ui.Status.Text = $text }
function Game-Exe { Join-Path $cfg.GameDir 'game_scarlett_master.exe' }
function Build-Exe { Join-Path $cfg.BuildDir 'target\release\victory.exe' }

function Pick-Folder([string]$title, [string]$start) {
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = $title
    $d.ShowNewFolderButton = $true
    if ($start -and (Test-Path $start)) { $d.SelectedPath = $start }
    if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { return $d.SelectedPath }
    return $null
}

function Show-Page([string]$name) {
    foreach ($p in 'PageHome', 'PageFiles', 'PageSettings') {
        $ui[$p].Visibility = if ($p -eq $name) { 'Visible' } else { 'Collapsed' }
    }
    foreach ($n in @(@('NavHome','PageHome'), @('NavFiles','PageFiles'), @('NavSettings','PageSettings'))) {
        $ui[$n[0]].Foreground = if ($n[1] -eq $name) { '#00D6FF' } else { '#8C97B5' }
    }
}

function Set-Background {
    # Your own picture if you chose one, else the launcher's own (kziox-bg.jpg: the neon VI).
    $picture = if ($cfg.Background -and (Test-Path $cfg.Background)) { $cfg.Background } else { Join-Path $here 'kziox-bg.jpg' }
    if (Test-Path $picture) {
        try {
            $img = New-Object System.Windows.Media.Imaging.BitmapImage
            $img.BeginInit(); $img.UriSource = [Uri]$picture; $img.CacheOption = 'OnLoad'; $img.EndInit()
            $brush = New-Object System.Windows.Media.ImageBrush $img
            $brush.Stretch = 'UniformToFill'
            $ui.Hero.Background = $brush
            $ui.Hero.Opacity = 1
            # A picture of your own carries its own title: the built-in one steps aside.
            $ui.TitleBlock.Visibility = 'Collapsed'
            return
        } catch { }
    }
    $ui.Hero.Background = $null
    $ui.TitleBlock.Visibility = 'Visible'
}

function Refresh-Status {
    # game files
    $ui.GamePath.Text = $cfg.GameDir
    if (Test-Path (Game-Exe)) {
        $ui.ChipGame.Text = 'Ready'; $ui.ChipGame.Foreground = '#46E182'
        $ui.GameStatus.Text = 'Ready: game_scarlett_master.exe is here'; $ui.GameStatus.Foreground = '#46E182'
    } else {
        $ui.ChipGame.Text = 'Not added'; $ui.ChipGame.Foreground = '#FFBE3C'
        $ui.GameStatus.Text = 'No game here yet: "Add / update game files..." and pick your dump''s folder'; $ui.GameStatus.Foreground = '#FFBE3C'
    }
    # build
    $ui.BuildPath.Text = $cfg.BuildDir
    $base = ''; try { $base = (Get-Content (Join-Path $here 'kziox-base.txt') -TotalCount 1).Trim() } catch { }
    $ui.BuildName.Text = if ($base) { "KZIOX LC Build  ($base)" } else { 'KZIOX LC Build' }
    if (Test-Path (Build-Exe)) {
        $when = (Get-Item (Build-Exe)).LastWriteTime
        $commit = ''
        try { $commit = (git -C $cfg.BuildDir log -1 --format='%h' 2>$null) } catch { }
        $ui.ChipBuild.Text = ('{0:dd MMM HH:mm}  {1}' -f $when, $commit); $ui.ChipBuild.Foreground = '#46E182'
        $ui.BuildStatus.Text = "Built $($when.ToString('dd MMM yyyy HH:mm'))"; $ui.BuildStatus.Foreground = '#46E182'
    } elseif (Test-Path (Join-Path $cfg.BuildDir 'Cargo.toml')) {
        $ui.ChipBuild.Text = 'Not built'; $ui.ChipBuild.Foreground = '#FFBE3C'
        $ui.BuildStatus.Text = 'Source found, not built yet: press Build'; $ui.BuildStatus.Foreground = '#FFBE3C'
    } else {
        $ui.ChipBuild.Text = 'Missing'; $ui.ChipBuild.Foreground = '#FF5260'
        $ui.BuildStatus.Text = 'No emulator here yet: press Build to download and build it'; $ui.BuildStatus.Foreground = '#FF5260'
    }
    # last session (from kz.ps1's history, if there is one)
    $hist = Join-Path $cfg.BuildDir 'kz-history.csv'
    $ui.ChipFps.Text = '-'
    if (Test-Path $hist) {
        try { $last = Import-Csv $hist | Select-Object -Last 1; if ($last.Fps) { $ui.ChipFps.Text = "$($last.Fps) fps" } } catch { }
    }
    $ui.SavesPath.Text = $cfg.SavesDir
    $ready = (Test-Path (Game-Exe)) -and (Test-Path (Build-Exe))
    if (-not $script:busy) { $ui.Play.IsEnabled = $ready }
    if (-not $ready -and -not $script:busy) { Set-Status 'Add your game files and build once (the folder button on the left), then PLAY.' }
    elseif (-not $script:busy -and -not $ui.Status.Text) { Set-Status 'Ready to play.' }
}

# ---------------- background jobs: a hidden process, a progress bar, its last line ----------------
$script:busy = $false
$script:job = $null
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(700)
$timer.Add_Tick({
    $j = $script:job
    if (-not $j) { $timer.Stop(); return }
    # The newest useful line of its output, shown under PLAY.
    if (Test-Path $j.Log) {
        $line = Get-Content $j.Log -Tail 6 -ErrorAction SilentlyContinue | Where-Object { $_.Trim() } | Select-Object -Last 1
        if ($j.What -eq 'copy') {
            $n = (Select-String -Path $j.Log -Pattern '^\s+(New File|Newer)' -ErrorAction SilentlyContinue | Measure-Object).Count
            Set-Status "Merging game files... $n file(s) copied"
        } elseif ($line) {
            Set-Status ($line.Trim() -replace '\s+', ' ').Substring(0, [Math]::Min(90, ($line.Trim() -replace '\s+', ' ').Length))
        }
    }
    if ($j.Process.HasExited) {
        $timer.Stop()
        $code = $j.Process.ExitCode
        $script:job = $null
        $script:busy = $false
        $ui.Progress.Visibility = 'Collapsed'
        foreach ($b in 'AddGame', 'Build', 'Play') { $ui[$b].IsEnabled = $true }
        Refresh-Status
        if ($j.What -eq 'copy') {
            if ($code -lt 8) { Set-Status 'Game files are up to date.' } else { Set-Status "Copy had errors (code $code). Log: $($j.Log)" }
        } else {
            if ($code -eq 0) { Set-Status 'Build finished.' } else { Set-Status "Build failed. Log: $($j.Log)" }
        }
    }
})
function Start-Work([string]$what, [string]$file, [string[]]$arguments, [string]$dir) {
    $log = Join-Path $work "$what.log"
    $err = Join-Path $work "$what.err.log"
    Remove-Item $log, $err -ErrorAction SilentlyContinue
    $p = Start-Process -FilePath $file -ArgumentList $arguments -WorkingDirectory $dir -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput $log -RedirectStandardError $err
    # Taking the handle now keeps ExitCode readable after the process ends (else it reads as empty).
    $null = $p.Handle
    # cargo writes its progress to the error stream
    $script:job = @{ Process = $p; What = $what; Log = $(if ($what -eq 'build') { $err } else { $log }) }
    $script:busy = $true
    foreach ($b in 'AddGame', 'Build', 'Play') { $ui[$b].IsEnabled = $false }
    $ui.Progress.Visibility = 'Visible'
    Show-Page 'PageHome'
    $timer.Start()
}

# ---------------- window chrome and navigation ----------------
$ui.TitleBar.Add_MouseLeftButtonDown({ $window.DragMove() })
$ui.MinBtn.Add_Click({ $window.WindowState = 'Minimized' })
$ui.CloseBtn.Add_Click({ $window.Close() })
$ui.NavHome.Add_Click({ Show-Page 'PageHome' })
$ui.NavFiles.Add_Click({ Show-Page 'PageFiles' })
$ui.NavSettings.Add_Click({ Show-Page 'PageSettings' })
$ui.QuickSettings.Add_Click({ Show-Page 'PageSettings' })
$ui.NavLogs.Add_Click({
    $logs = Join-Path $env:LOCALAPPDATA 'victory\logs'
    if (Test-Path $logs) { Start-Process explorer $logs }
})

# ---------------- files ----------------
$ui.AddGame.Add_Click({
    $src = Pick-Folder 'Pick the folder with your game files (the one with game_scarlett_master.exe, or an update of it)' $cfg.GameDir
    if (-not $src) { return }
    if ($src.TrimEnd('\') -ieq $cfg.GameDir.TrimEnd('\')) { Set-Status 'That is already the game folder.'; return }
    if (-not (Test-Path (Join-Path $src 'game_scarlett_master.exe')) -and -not (Test-Path (Game-Exe))) {
        $r = [System.Windows.MessageBox]::Show('There is no game_scarlett_master.exe in that folder. Copy it anyway?', 'KZIOX LC', 'YesNo', 'Warning')
        if ($r -ne 'Yes') { return }
    }
    New-Item -ItemType Directory -Force $cfg.GameDir | Out-Null
    # New and newer files only; nothing deleted. /NJH: no header; each copied file is a line.
    Start-Work 'copy' 'robocopy.exe' @("`"$src`"", "`"$($cfg.GameDir)`"", '/E', '/XO', '/R:1', '/W:1', '/MT:8', '/NDL', '/NP', '/NJH') $here
    Set-Status 'Merging game files...'
})
$ui.MoveGame.Add_Click({
    $d = Pick-Folder 'Where should the game files be kept?' $cfg.GameDir
    if ($d) { $cfg.GameDir = $d; Save-Config; Refresh-Status }
})
$ui.OpenGame.Add_Click({ if (Test-Path $cfg.GameDir) { Start-Process explorer $cfg.GameDir } })

function Start-Build {
    # Clones the source if needed, applies the KZIOX changes, gets the DLSS files, builds.
    $ps = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    Start-Work 'build' $ps @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$(Join-Path $here 'kziox-build.ps1')`"", '-BuildDir', "`"$($cfg.BuildDir)`"") $here
    Set-Status 'Building the KZIOX build...'
}
$ui.Build.Add_Click({ Start-Build })
$ui.PickBuild.Add_Click({
    $d = Pick-Folder 'Pick the emulator folder (VIctory-latest)' $cfg.BuildDir
    if ($d) { $cfg.BuildDir = $d; Save-Config; Refresh-Status }
})

$ui.BackupSaves.Add_Click({
    if (-not (Test-Path $cfg.SavesDir)) { Set-Status 'No saves folder found.'; return }
    $dest = Join-Path (Split-Path $cfg.SavesDir -Parent) ('saves-backup-{0:yyyyMMdd-HHmm}.zip' -f (Get-Date))
    try { Compress-Archive -Path (Join-Path $cfg.SavesDir '*') -DestinationPath $dest -Force; Set-Status "Saves backed up: $dest" }
    catch { Set-Status "Backup failed: $($_.Exception.Message)" }
})
$ui.OpenSaves.Add_Click({ if (Test-Path $cfg.SavesDir) { Start-Process explorer $cfg.SavesDir } })
$ui.PickSaves.Add_Click({
    $d = Pick-Folder 'Pick your saves folder' $cfg.SavesDir
    if ($d) { $cfg.SavesDir = $d; Save-Config; Refresh-Status }
})

# ---------------- settings ----------------
foreach ($pair in @(@('OptFG', 'FrameGen'), @('OptS', 'SeriesS'), @('OptTuned', 'Tuned'), @('OptNan', 'NanScrub'))) {
    $box = $ui[$pair[0]]
    $box.IsChecked = [bool]$cfg[$pair[1]]
    $box.Tag = $pair[1]
    $box.Add_Click({ param($s) $cfg[$s.Tag] = [bool]$s.IsChecked; Save-Config })
}
foreach ($item in $ui.OptDlss.Items) { if ($item.Content -eq $cfg.Dlss) { $ui.OptDlss.SelectedItem = $item } }
$ui.OptDlss.Add_SelectionChanged({ $cfg.Dlss = $ui.OptDlss.SelectedItem.Content; Save-Config })
$ui.PickBg.Add_Click({
    $d = New-Object System.Windows.Forms.OpenFileDialog
    $d.Filter = 'Pictures|*.jpg;*.jpeg;*.png'
    if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $cfg.Background = $d.FileName; Save-Config; Set-Background }
})
$ui.ClearBg.Add_Click({ $cfg.Background = ''; Save-Config; Set-Background })

# ---------------- play ----------------
$ui.Play.Add_Click({
    $more = @()
    if ($cfg.Tuned) { $more += "VICTORY_VRAM_HOMES='2'", "VICTORY_QUICK_FIND_BIG='1'", "VICTORY_GUARD_REST='10000'" }
    if ($cfg.NanScrub) { $more += "VICTORY_NAN_SCRUB='1'" }
    $flags = @()
    if ($cfg.SeriesS) { $flags += '-SeriesS' }
    if ($cfg.FrameGen) { $flags += '-FrameGen' }
    $kz = Join-Path $cfg.BuildDir 'kz.ps1'
    if (Test-Path $kz) {
        # The KZIOX way: kz.ps1 builds what changed, plays with the tuned switches, prints the report
        # and adds the run to kz-history.csv (which LAST SESSION shows).
        $extra = @()
        if (-not $cfg.FrameGen) { $extra += '-NoFG' }
        if ($cfg.NanScrub) { $extra += "-More @{VICTORY_NAN_SCRUB='1'}" }
        $run = @"
`$host.UI.RawUI.WindowTitle = 'KZIOX LC - game console'
& '$kz' -Game '$(Game-Exe)' -Saves '$($cfg.SavesDir)' -Note launcher $($extra -join ' ') *> '$(Join-Path $work 'last-session.log')'
"@
    } else {
    $run = @"
`$host.UI.RawUI.WindowTitle = 'KZIOX LC - game console (closes with the game)'
`$env:VICTORY_DATA_DIR = '$($cfg.SavesDir)'
Set-Location '$($cfg.BuildDir)'
& '$($cfg.BuildDir)\scripts\play-foxhound.ps1' -Exe '$(Game-Exe)' -Dlss $($cfg.Dlss) $($flags -join ' ') -More @{$($more -join '; ')}
"@
    }
    $runFile = Join-Path $work 'run.ps1'
    Set-Content $runFile $run -Encoding UTF8
    # No console window: only the game shows. The session report goes to kziox-work\last-session.log.
    Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$runFile`"" -WindowStyle Hidden
    Set-Status 'Starting the game...  In game: F1 settings, F3 stats.'
    $window.WindowState = 'Minimized'
})

# ---------------- updates: from github.com/kingzzim7-create/kziox-lc ----------------
$updateRepo = 'kingzzim7-create/kziox-lc'
$versionFile = Join-Path $here 'version.txt'
$localVersion = if (Test-Path $versionFile) { (Get-Content $versionFile -Raw).Trim() } else { '0.0.0' }
$ui.VersionText.Text = "v$localVersion"
$script:remote = $null
function Check-Update {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $base = "https://raw.githubusercontent.com/$updateRepo/main"
        $v = (Invoke-WebRequest "$base/launcher/version.txt" -UseBasicParsing -TimeoutSec 6).Content.Trim()
        if ([version]$v -gt [version]$localVersion) {
            $notes = ''
            try { $notes = (Invoke-WebRequest "$base/launcher/whats-new.txt" -UseBasicParsing -TimeoutSec 6).Content.Trim() } catch { }
            $script:remote = $v
            $ui.UpdateTitle.Text = "Update available: v$v"
            $ui.UpdateNotes.Text = if ($notes) { $notes } else { 'New launcher files and patches.' }
            $ui.UpdateBanner.Visibility = 'Visible'
        }
    } catch { }   # offline or no repository yet: nothing to show
}
$ui.UpdateLater.Add_Click({ $ui.UpdateBanner.Visibility = 'Collapsed' })
$ui.UpdateBtn.Add_Click({
    $ui.UpdateBtn.IsEnabled = $false
    Set-Status 'Downloading the update...'
    $ui.Progress.Visibility = 'Visible'
    $window.Dispatcher.Invoke([action]{}, 'Render')
    try {
        $zip = Join-Path $work 'update.zip'
        $out = Join-Path $work 'update'
        Remove-Item $zip -ErrorAction SilentlyContinue
        Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue
        Invoke-WebRequest "https://github.com/$updateRepo/archive/refs/heads/main.zip" -OutFile $zip -UseBasicParsing -TimeoutSec 120
        Expand-Archive $zip $out -Force
        $top = Get-ChildItem $out -Directory | Select-Object -First 1
        # The launcher's own files (your settings in KZIOX-Launcher.json stay as they are).
        foreach ($f in Get-ChildItem (Join-Path $top.FullName 'launcher') -File) {
            $dest = Join-Path $here $f.Name
            # Unchanged files are left alone (a picture or icon in use cannot be replaced anyway).
            if ((Test-Path $dest) -and (Get-FileHash $dest).Hash -eq (Get-FileHash $f.FullName).Hash) { continue }
            try { Copy-Item $f.FullName $dest -Force -ErrorAction Stop; Unblock-File $dest }
            catch { if ($f.Extension -in '.ps1', '.patch', '.txt') { throw } }
        }
        # The patches and kz.ps1 go to the emulator folder, where kz.ps1 and Build find them.
        $patches = Join-Path $top.FullName 'patches'
        if ((Test-Path $patches) -and (Test-Path $cfg.BuildDir)) {
            New-Item -ItemType Directory -Force (Join-Path $cfg.BuildDir 'patches') | Out-Null
            Copy-Item (Join-Path $patches '*.patch') (Join-Path $cfg.BuildDir 'patches') -Force
        }
        $kz = Join-Path $top.FullName 'kz.ps1'
        if ((Test-Path $kz) -and (Test-Path $cfg.BuildDir)) { Copy-Item $kz $cfg.BuildDir -Force; Unblock-File (Join-Path $cfg.BuildDir 'kz.ps1') }
        # Start the new launcher and close this one.
        $ps = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
        Start-Process $ps -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$(Join-Path $here 'KZIOX-Launcher.ps1')`"", '-AutoBuild'
        $window.Close()
    } catch {
        $ui.Progress.Visibility = 'Collapsed'
        $ui.UpdateBtn.IsEnabled = $true
        Set-Status "Update failed: $($_.Exception.Message)"
    }
})

Set-Background
Show-Page 'PageHome'
Refresh-Status
$window.Add_ContentRendered({
    if ($AutoBuild) { Start-Build; Set-Status 'Updated. Installing the new build...' }
    elseif (-not (Test-Path (Build-Exe))) {
        # First start: no emulator yet, so make the KZIOX build straight away.
        Start-Build; Set-Status 'First start: downloading and building the KZIOX build (10-30 min)...'
    }
    else { Check-Update }
})
$window.Add_Activated({ if (-not $script:busy) { Refresh-Status } })
[void]$window.ShowDialog()
