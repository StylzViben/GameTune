#requires -Version 5.1
<#
    GameTune - the window definition.

    Palette and metrics are taken from the Hermes 3.0 design system so
    this app sits beside the user's other tools rather than looking like
    a cousin of them. No event handlers live in the markup; 30-Ui.ps1
    wires everything by name after the tree is parsed.
#>

$script:GTXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="GameTune" Height="820" Width="1180" MinHeight="620" MinWidth="960"
        WindowStartupLocation="CenterScreen" WindowStyle="None"
        Background="#0A0A0A" ResizeMode="CanResize"
        TextOptions.TextFormattingMode="Display" UseLayoutRounding="True">

  <WindowChrome.WindowChrome>
    <WindowChrome CaptionHeight="0" ResizeBorderThickness="6" GlassFrameThickness="0" CornerRadius="0"/>
  </WindowChrome.WindowChrome>

  <Window.Resources>
    <!-- Hermes 3.0 palette -->
    <Color x:Key="cBg">#FF0A0A0A</Color>
    <SolidColorBrush x:Key="bBg"        Color="#FF0A0A0A"/>
    <SolidColorBrush x:Key="bNav"       Color="#FF101010"/>
    <SolidColorBrush x:Key="bCard"      Color="#FF161616"/>
    <SolidColorBrush x:Key="bCardHover" Color="#FF1D1D1D"/>
    <SolidColorBrush x:Key="bBorder"    Color="#FF2A2A2A"/>
    <SolidColorBrush x:Key="bAccent"    Color="#FFE81123"/>
    <SolidColorBrush x:Key="bAccentDk"  Color="#FFB00D1B"/>
    <SolidColorBrush x:Key="bAccentSoft" Color="#29E81123"/>
    <SolidColorBrush x:Key="bText"      Color="#FFF5F5F5"/>
    <SolidColorBrush x:Key="bSubtext"   Color="#FF9C9C9C"/>
    <SolidColorBrush x:Key="bGood"      Color="#FF3DDC84"/>
    <SolidColorBrush x:Key="bWarn"      Color="#FFFFB02E"/>
    <SolidColorBrush x:Key="bPopup"     Color="#FF1B1B1B"/>
    <SolidColorBrush x:Key="bTrack"     Color="#FF3A3A3A"/>
    <SolidColorBrush x:Key="bDisabled"  Color="#FF7A7A7A"/>
    <SolidColorBrush x:Key="bField"     Color="#FF0D0D0D"/>

    <!-- Text -->
    <Style x:Key="Ttl" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource bText}"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
    </Style>
    <Style x:Key="Desc" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource bSubtext}"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
      <Setter Property="Margin" Value="0,3,0,0"/>
    </Style>
    <Style x:Key="Hint" TargetType="TextBlock">
      <Setter Property="Foreground" Value="#FF6E6E6E"/>
      <Setter Property="FontFamily" Value="Consolas"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
      <Setter Property="Margin" Value="0,5,0,0"/>
    </Style>
    <Style x:Key="SecLabel" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource bAccent}"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Margin" Value="2,20,0,8"/>
    </Style>

    <!-- Card -->
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="{StaticResource bCard}"/>
      <Setter Property="BorderBrush" Value="{StaticResource bBorder}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="10"/>
      <Setter Property="Padding" Value="18"/>
      <Setter Property="Margin" Value="0,0,0,10"/>
    </Style>

    <!-- Scrollbar -->
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="10"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent">
              <Track x:Name="PART_Track" IsDirectionReversed="True">
                <Track.Thumb>
                  <Thumb>
                    <Thumb.Template>
                      <ControlTemplate TargetType="Thumb">
                        <Border Background="#FF333333" CornerRadius="5" Margin="3,0"/>
                      </ControlTemplate>
                    </Thumb.Template>
                  </Thumb>
                </Track.Thumb>
                <Track.IncreaseRepeatButton>
                  <RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False"/>
                </Track.IncreaseRepeatButton>
                <Track.DecreaseRepeatButton>
                  <RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False"/>
                </Track.DecreaseRepeatButton>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Buttons -->
    <Style x:Key="Accent" TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Padding" Value="16,8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{StaticResource bAccent}" CornerRadius="6" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#FFF01B2D"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource bAccentDk}"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="b" Property="Background" Value="#FF3A1015"/>
                <Setter Property="Foreground" Value="{StaticResource bDisabled}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Ghost" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource bText}"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Padding" Value="14,8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="#FF1A1A1A" BorderBrush="{StaticResource bBorder}"
                    BorderThickness="1" CornerRadius="6" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#FF242424"/>
                <Setter TargetName="b" Property="BorderBrush" Value="#FF3A3A3A"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Foreground" Value="{StaticResource bDisabled}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Window buttons -->
    <Style x:Key="WinBtn" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource bSubtext}"/>
      <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/>
      <Setter Property="FontSize" Value="10"/>
      <Setter Property="Width" Value="34"/>
      <Setter Property="Height" Value="28"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="Transparent" CornerRadius="5">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#FF222222"/>
                <Setter Property="Foreground" Value="{StaticResource bText}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="CloseBtn" TargetType="Button" BasedOn="{StaticResource WinBtn}">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="Transparent" CornerRadius="5">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource bAccent}"/>
                <Setter Property="Foreground" Value="White"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Left rail nav item -->
    <Style x:Key="NavBtn" TargetType="RadioButton">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Foreground" Value="{StaticResource bSubtext}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Grid Height="62" Background="Transparent">
              <Rectangle x:Name="ind" Width="3" HorizontalAlignment="Left" Fill="{StaticResource bAccent}"
                         Margin="0,12" RadiusX="2" RadiusY="2" Visibility="Collapsed"/>
              <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center">
                <TextBlock x:Name="g" Text="{TemplateBinding Tag}" FontFamily="Segoe MDL2 Assets"
                           FontSize="20" HorizontalAlignment="Center"
                           Foreground="{TemplateBinding Foreground}"/>
                <TextBlock x:Name="t" Text="{TemplateBinding Content}" FontFamily="Segoe UI" FontSize="10"
                           Margin="0,5,0,0" HorizontalAlignment="Center"
                           Foreground="{TemplateBinding Foreground}"/>
              </StackPanel>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter Property="Foreground" Value="{StaticResource bText}"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="ind" Property="Visibility" Value="Visible"/>
                <Setter Property="Foreground" Value="{StaticResource bText}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Tab -->
    <Style x:Key="Tab" TargetType="RadioButton">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Foreground" Value="{StaticResource bSubtext}"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="Transparent" Padding="14,9" Margin="0,0,4,0" CornerRadius="6">
              <TextBlock Text="{TemplateBinding Content}" Foreground="{TemplateBinding Foreground}"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter Property="Foreground" Value="{StaticResource bText}"/>
                <Setter TargetName="b" Property="Background" Value="#FF181818"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter Property="Foreground" Value="{StaticResource bText}"/>
                <Setter TargetName="b" Property="Background" Value="{StaticResource bAccentSoft}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Pill (segmented choice) -->
    <Style x:Key="Pill" TargetType="RadioButton">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Foreground" Value="{StaticResource bSubtext}"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="#FF141414" BorderBrush="{StaticResource bBorder}"
                    BorderThickness="1" CornerRadius="6" Padding="12,7" Margin="0,4,6,0">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource bCardHover}"/>
                <Setter Property="Foreground" Value="{StaticResource bText}"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource bAccentSoft}"/>
                <Setter TargetName="b" Property="BorderBrush" Value="{StaticResource bAccent}"/>
                <Setter Property="Foreground" Value="{StaticResource bText}"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Foreground" Value="{StaticResource bDisabled}"/>
                <Setter TargetName="b" Property="Opacity" Value="0.5"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Slider. The decrease button is styled as the filled part of the
         track, which is the simplest way to get a fill without binding
         widths by hand. -->
    <Style x:Key="RailFill" TargetType="RepeatButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RepeatButton">
            <Border Background="{StaticResource bAccent}" Height="4" CornerRadius="2"/>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="RailRest" TargetType="RepeatButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RepeatButton">
            <Border Background="{StaticResource bTrack}" Height="4" CornerRadius="2"/>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Slide" TargetType="Slider">
      <Setter Property="Height" Value="24"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="IsSnapToTickEnabled" Value="True"/>
      <Setter Property="TickFrequency" Value="1"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Slider">
            <Grid VerticalAlignment="Center" Background="Transparent">
              <Track x:Name="PART_Track">
                <Track.DecreaseRepeatButton>
                  <RepeatButton Style="{StaticResource RailFill}" Command="Slider.DecreaseLarge"/>
                </Track.DecreaseRepeatButton>
                <Track.IncreaseRepeatButton>
                  <RepeatButton Style="{StaticResource RailRest}" Command="Slider.IncreaseLarge"/>
                </Track.IncreaseRepeatButton>
                <Track.Thumb>
                  <Thumb Width="16" Height="16">
                    <Thumb.Template>
                      <ControlTemplate TargetType="Thumb">
                        <Grid>
                          <Ellipse x:Name="glow" Width="24" Height="24" Fill="{StaticResource bAccentSoft}" Opacity="0"/>
                          <Ellipse Width="16" Height="16" Fill="White"/>
                        </Grid>
                        <ControlTemplate.Triggers>
                          <Trigger Property="IsMouseOver" Value="True">
                            <Setter TargetName="glow" Property="Opacity" Value="1"/>
                          </Trigger>
                        </ControlTemplate.Triggers>
                      </ControlTemplate>
                    </Thumb.Template>
                  </Thumb>
                </Track.Thumb>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Value chip in the config library -->
    <Style x:Key="ChipOff" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource bSubtext}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="#FF141414" BorderBrush="{StaticResource bBorder}"
                    BorderThickness="1" CornerRadius="4" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#FF262626"/>
                <Setter Property="Foreground" Value="{StaticResource bText}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="ChipOn" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource bText}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{StaticResource bAccentSoft}" BorderBrush="{StaticResource bAccent}"
                    BorderThickness="1" CornerRadius="4" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#3FE81123"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Toggle switch, 48x24 -->
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Width="48" Height="24" Background="Transparent">
              <Border x:Name="tr" Background="{StaticResource bTrack}" CornerRadius="12"/>
              <Ellipse x:Name="th" Width="18" Height="18" Fill="#FFEDEDED"
                       HorizontalAlignment="Left" Margin="3,0,0,0"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="tr" Property="Background" Value="{StaticResource bAccent}"/>
                <Setter TargetName="th" Property="HorizontalAlignment" Value="Right"/>
                <Setter TargetName="th" Property="Margin" Value="0,0,3,0"/>
                <Setter TargetName="th" Property="Fill" Value="White"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="tr" Property="Opacity" Value="0.45"/>
                <Setter TargetName="th" Property="Fill" Value="{StaticResource bDisabled}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Text input -->
    <Style x:Key="Field" TargetType="TextBox">
      <Setter Property="Background" Value="{StaticResource bField}"/>
      <Setter Property="Foreground" Value="{StaticResource bText}"/>
      <Setter Property="CaretBrush" Value="{StaticResource bAccent}"/>
      <Setter Property="SelectionBrush" Value="{StaticResource bAccent}"/>
      <Setter Property="FontFamily" Value="Consolas"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="BorderBrush" Value="{StaticResource bBorder}"/>
      <Setter Property="Padding" Value="9,7"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <!-- No Margin binding here: TextBox already applies its own
                 Padding inside the content host, so binding it again
                 doubles the inset and text no longer starts where a
                 placeholder drawn over the box would sit. -->
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="6"
                    BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}">
              <ScrollViewer x:Name="PART_ContentHost"
                            VerticalScrollBarVisibility="{TemplateBinding VerticalScrollBarVisibility}"
                            HorizontalScrollBarVisibility="{TemplateBinding HorizontalScrollBarVisibility}"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsFocused" Value="True">
                <Setter TargetName="b" Property="BorderBrush" Value="{StaticResource bAccent}"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Foreground" Value="{StaticResource bDisabled}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Dropdown -->
    <Style x:Key="Drop" TargetType="ComboBox">
      <Setter Property="Foreground" Value="{StaticResource bText}"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="MinWidth" Value="150"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBox">
            <Grid>
              <!-- Foreground is set explicitly: the default ToggleButton
                   style would otherwise win over inheritance and render
                   the selected value in near-black on a dark card. -->
              <ToggleButton x:Name="PART_Tg" Focusable="False" ClickMode="Press"
                            Foreground="{StaticResource bText}"
                            IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border x:Name="bb" Background="#FF141414" BorderBrush="{StaticResource bBorder}"
                            BorderThickness="1" CornerRadius="6" Padding="10,7"
                            TextElement.Foreground="{StaticResource bText}">
                      <Grid>
                        <ContentPresenter HorizontalAlignment="Left" VerticalAlignment="Center"
                                          TextElement.Foreground="{StaticResource bText}"
                                          Content="{Binding SelectionBoxItem, RelativeSource={RelativeSource AncestorType=ComboBox}}"/>
                        <TextBlock Text="&#xE70D;" FontFamily="Segoe MDL2 Assets" FontSize="9"
                                   Foreground="{StaticResource bSubtext}"
                                   HorizontalAlignment="Right" VerticalAlignment="Center"/>
                      </Grid>
                    </Border>
                    <ControlTemplate.Triggers>
                      <Trigger Property="IsMouseOver" Value="True">
                        <Setter TargetName="bb" Property="Background" Value="{StaticResource bCardHover}"/>
                      </Trigger>
                    </ControlTemplate.Triggers>
                  </ControlTemplate>
                </ToggleButton.Template>
              </ToggleButton>
              <Popup IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom"
                     AllowsTransparency="True" PopupAnimation="Fade" Focusable="False">
                <Border Background="{StaticResource bPopup}" BorderBrush="{StaticResource bBorder}"
                        BorderThickness="1" CornerRadius="6" Margin="0,4,0,0"
                        MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}">
                  <ScrollViewer MaxHeight="260">
                    <ItemsPresenter/>
                  </ScrollViewer>
                </Border>
              </Popup>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="{StaticResource bText}"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Padding" Value="10,7"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBoxItem">
            <Border x:Name="b" Background="Transparent" Padding="{TemplateBinding Padding}" CornerRadius="4" Margin="3,2">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#FF2A2A2A"/>
              </Trigger>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource bAccentSoft}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.RowDefinitions>
      <RowDefinition Height="2"/>
      <RowDefinition Height="*"/>
    </Grid.RowDefinitions>

    <!-- red top edge -->
    <Rectangle Grid.Row="0" Fill="{StaticResource bAccent}"/>

    <Grid Grid.Row="1">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="72"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <!-- left rail -->
      <Border Grid.Column="0" Background="{StaticResource bNav}" BorderBrush="{StaticResource bBorder}"
              BorderThickness="0,0,1,0">
        <DockPanel>
          <Border DockPanel.Dock="Top" Height="56">
            <Image x:Name="BrandLogo" Width="26" Height="26" HorizontalAlignment="Center"
                   VerticalAlignment="Center" RenderOptions.BitmapScalingMode="HighQuality"/>
          </Border>
          <StackPanel DockPanel.Dock="Top">
            <RadioButton x:Name="NavGames" Style="{StaticResource NavBtn}" Content="Games"
                         Tag="&#xE8FC;" GroupName="nav" IsChecked="True"/>
            <RadioButton x:Name="NavApps" Style="{StaticResource NavBtn}" Content="Apps"
                         Tag="&#xECAA;" GroupName="nav"/>
          </StackPanel>
          <Grid/>
        </DockPanel>
      </Border>

      <!-- content -->
      <Grid Grid.Column="1">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="*"/>
        </Grid.RowDefinitions>

        <!-- header / drag strip -->
        <Grid x:Name="HeaderBar" Grid.Row="0" Background="{StaticResource bBg}">
          <Grid Margin="26,16,110,10">
            <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
              <Button x:Name="BackBtn" Style="{StaticResource WinBtn}" Content="&#xE72B;"
                      Visibility="Collapsed" Margin="0,0,10,0"/>
              <Image x:Name="HeadIcon" Width="34" Height="34" Margin="0,0,12,0"
                     RenderOptions.BitmapScalingMode="HighQuality" Visibility="Collapsed"/>
              <StackPanel VerticalAlignment="Center">
                <TextBlock x:Name="HeadTitle" Text="Games" Foreground="{StaticResource bText}"
                           FontFamily="Segoe UI" FontSize="19"/>
                <TextBlock x:Name="HeadSub" Text="" Foreground="{StaticResource bSubtext}"
                           FontFamily="Consolas" FontSize="11" Margin="0,2,0,0"
                           TextTrimming="CharacterEllipsis" MaxWidth="640" HorizontalAlignment="Left"/>
              </StackPanel>
            </StackPanel>
          </Grid>

          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top"
                      Margin="0,8,10,0" WindowChrome.IsHitTestVisibleInChrome="True">
            <Button x:Name="MinBtn" Style="{StaticResource WinBtn}" Content="&#xE921;"/>
            <Button x:Name="CloseBtn" Style="{StaticResource CloseBtn}" Content="&#xE8BB;"/>
          </StackPanel>
        </Grid>

        <!-- tabs + page -->
        <Grid Grid.Row="1">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <StackPanel x:Name="TabBar" Grid.Row="0" Orientation="Horizontal" Margin="24,0,24,10"
                      Visibility="Collapsed"/>

          <ScrollViewer x:Name="PageScroll" Grid.Row="1" VerticalScrollBarVisibility="Auto"
                        Padding="24,0,18,20" HorizontalScrollBarVisibility="Disabled">
            <StackPanel x:Name="PageHost"/>
          </ScrollViewer>

          <!-- status bar -->
          <Border x:Name="StatusBar" Grid.Row="2" Background="{StaticResource bNav}"
                  BorderBrush="{StaticResource bBorder}" BorderThickness="0,1,0,0" Padding="24,9">
            <Grid>
              <!--
                Collapsed on purpose. The controls stay in the tree so
                FindName and every Set-GTStatus call still resolve; a
                collapsed parent means neither child ever renders.
              -->
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Visibility="Collapsed">
                <TextBlock x:Name="StatusGlyph" Text="&#xE73E;" FontFamily="Segoe MDL2 Assets"
                           FontSize="12" Foreground="{StaticResource bGood}" VerticalAlignment="Center"/>
                <TextBlock x:Name="StatusText" Text="Ready" Foreground="{StaticResource bSubtext}"
                           FontFamily="Segoe UI" FontSize="12" Margin="8,0,0,0" VerticalAlignment="Center"/>
              </StackPanel>
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                <Button x:Name="RevertBtn" Style="{StaticResource Ghost}" Content="Revert changes"
                        IsEnabled="False" Padding="12,6"/>
              </StackPanel>
            </Grid>
          </Border>
        </Grid>
      </Grid>
    </Grid>
  </Grid>
</Window>
'@
