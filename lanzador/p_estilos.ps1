# ------------------------------------------------------------------------------------------------ estilos comunes
$estilos = @'
<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
                    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
  <LinearGradientBrush x:Key="Acento" StartPoint="0,0" EndPoint="1,1">
    <GradientStop Color="#8B5CF6" Offset="0"/>
    <GradientStop Color="#22D3EE" Offset="1"/>
  </LinearGradientBrush>
  <SolidColorBrush x:Key="Texto" Color="#F1F2F6"/>
  <SolidColorBrush x:Key="Gris" Color="#9A9DAD"/>
  <SolidColorBrush x:Key="FondoTarjeta" Color="#1C1E28"/>
  <SolidColorBrush x:Key="Borde" Color="#2C2F3D"/>

  <Style x:Key="Tarjeta" TargetType="RadioButton">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" CornerRadius="14" Background="{StaticResource FondoTarjeta}" BorderBrush="{StaticResource Borde}"
                  BorderThickness="1.5" Padding="14,12" Margin="5">
            <ContentPresenter/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Background" Value="#232636"/>
            </Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="b" Property="BorderBrush" Value="{StaticResource Acento}"/>
              <Setter TargetName="b" Property="Background" Value="#252645"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Interruptor" TargetType="CheckBox">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Margin" Value="0,5"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Grid Background="Transparent">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <ContentPresenter VerticalAlignment="Center" Margin="0,0,12,0"/>
            <Border x:Name="pista" Grid.Column="1" Width="42" Height="24" CornerRadius="12" Background="#343747">
              <Ellipse x:Name="bola" Width="18" Height="18" Margin="3,0" Fill="#C9CBD6" HorizontalAlignment="Left"/>
            </Border>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="pista" Property="Background" Value="{StaticResource Acento}"/>
              <Setter TargetName="bola" Property="HorizontalAlignment" Value="Right"/>
              <Setter TargetName="bola" Property="Fill" Value="White"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Principal" TargetType="Button">
    <Setter Property="Foreground" Value="White"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="18"/>
    <Setter Property="FontWeight" Value="SemiBold"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="16" Background="{StaticResource Acento}" Height="58">
            <Border.Effect>
              <DropShadowEffect Color="#7C5CFF" BlurRadius="22" ShadowDepth="0" Opacity="0.55"/>
            </Border.Effect>
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Opacity" Value="0.92"/>
            </Trigger>
            <Trigger Property="IsPressed" Value="True">
              <Setter TargetName="b" Property="Opacity" Value="0.8"/>
            </Trigger>
            <Trigger Property="IsEnabled" Value="False">
              <Setter TargetName="b" Property="Background" Value="#2B2E3C"/>
              <Setter TargetName="b" Property="Effect" Value="{x:Null}"/>
              <Setter Property="Foreground" Value="#9A9DAD"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Secundario" TargetType="Button">
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="12"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="12" Background="{StaticResource FondoTarjeta}" BorderBrush="{StaticResource Borde}"
                  BorderThickness="1" Padding="10,9" Margin="4">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Background" Value="#262938"/>
              <Setter TargetName="b" Property="BorderBrush" Value="#454A60"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Icono" TargetType="Button">
    <Setter Property="Foreground" Value="{StaticResource Gris}"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontFamily" Value="Segoe Fluent Icons, Segoe MDL2 Assets"/>
    <Setter Property="FontSize" Value="11"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" CornerRadius="8" Background="Transparent" Width="34" Height="30">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Background" Value="#2A2D3B"/>
              <Setter Property="Foreground" Value="White"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Paso" TargetType="Button" BasedOn="{StaticResource Icono}">
    <Setter Property="FontSize" Value="12"/>
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
  </Style>

  <Style x:Key="Lista" TargetType="ListBox">
    <Setter Property="Background" Value="{StaticResource FondoTarjeta}"/>
    <Setter Property="Foreground" Value="{StaticResource Texto}"/>
    <Setter Property="BorderBrush" Value="{StaticResource Borde}"/>
    <Setter Property="BorderThickness" Value="1"/>
    <Setter Property="Padding" Value="4"/>
  </Style>
  <Style x:Key="Chip" TargetType="RadioButton">
    <Setter Property="Foreground" Value="#C9CBD6"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="12"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" CornerRadius="9" Background="#22242F" BorderBrush="#2E3140" BorderThickness="1" Padding="11,5" Margin="3">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Background" Value="#2A2D3D"/>
            </Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="b" Property="Background" Value="{StaticResource Acento}"/>
              <Setter TargetName="b" Property="BorderBrush" Value="Transparent"/>
              <Setter Property="Foreground" Value="White"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Nav" TargetType="RadioButton">
    <Setter Property="Foreground" Value="#9A9DAD"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="FontSize" Value="13"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Grid Margin="0,2">
            <Border x:Name="b" CornerRadius="12" Background="Transparent" Padding="12,10">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
            <Border x:Name="marca" Width="4" CornerRadius="2" Margin="0,10" HorizontalAlignment="Left" Background="{StaticResource Acento}" Opacity="0"/>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True">
              <Setter TargetName="b" Property="Background" Value="#1D1F2A"/>
              <Setter Property="Foreground" Value="#E4E6EE"/>
            </Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="b" Property="Background" Value="#22243A"/>
              <Setter TargetName="marca" Property="Opacity" Value="1"/>
              <Setter Property="Foreground" Value="White"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style TargetType="ScrollBar">
    <Setter Property="Width" Value="8"/>
    <Setter Property="MinWidth" Value="8"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="ScrollBar">
          <Track x:Name="PART_Track" IsDirectionReversed="True">
            <Track.Thumb>
              <Thumb>
                <Thumb.Template>
                  <ControlTemplate TargetType="Thumb">
                    <Border CornerRadius="4" Background="#3A3D4E" Margin="1,0"/>
                  </ControlTemplate>
                </Thumb.Template>
              </Thumb>
            </Track.Thumb>
          </Track>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
</ResourceDictionary>
'@

# Ventana con el marco comun (esquinas redondas, sombra, barra propia). $cuerpo es el XAML de dentro.