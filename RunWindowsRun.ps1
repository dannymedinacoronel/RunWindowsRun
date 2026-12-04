<#
    RunWindowsRun - Optimizador y solucionador de problemas para Windows 10/11
    Sin tocar los efectos visuales. Todo reversible.

    Uso:  clic derecho en RunWindowsRun.bat -> Ejecutar como administrador
          (o)  powershell -ExecutionPolicy Bypass -File .\RunWindowsRun.ps1

    Licencia MIT
#>

#region ---------- Arranque: admin + ocultar consola ----------
$ErrorActionPreference = 'SilentlyContinue'
$WT_VERSION = '1.1.0'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    if ($PSCommandPath) {
        Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    } else {
        Write-Host 'RunWindowsRun necesita permisos de administrador. Ejecutalo con RunWindowsRun.bat' -ForegroundColor Yellow
        Read-Host 'Pulsa Enter para salir'
    }
    exit
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
Add-Type -Name Win -Namespace WT -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern System.IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int n);
[DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint b, System.IntPtr c, uint d);
'@
[WT.Win]::ShowWindow([WT.Win]::GetConsoleWindow(), 0) | Out-Null
#endregion

#region ---------- Catalogo de ajustes ----------
# Cada ajuste: Id, Cat, Name, Desc, Risk (Seguro | Moderado), Rec (recomendado), Apply, Undo
$Tweaks = @(
# ===== RENDIMIENTO =====
@{ Id='plan'; Cat='Rendimiento'; Rec=$true; Risk='Moderado'
   Name='Plan de energia Maximo rendimiento'
   Desc='El procesador no baja de frecuencia. Mas fluidez, algo mas de consumo en reposo.'
   Apply={ $o = powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61
           if ("$o" -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { powercfg -setactive $Matches[1]; Log 'Plan Maximo rendimiento activo' }
           else { powercfg -setactive SCHEME_MIN; Log 'Plan Alto rendimiento activo' } }
   Undo={ powercfg -setactive SCHEME_BALANCED } }
@{ Id='disk'; Cat='Rendimiento'; Rec=$true; Risk='Seguro'
   Name='Discos duros siempre despiertos'
   Desc='Evita esperas de 3-10 s cuando un HDD tiene que volver a girar (cuelgues del Explorador).'
   Apply={ powercfg /change disk-timeout-ac 0 }
   Undo={ powercfg /change disk-timeout-ac 20 } }
@{ Id='hiber'; Cat='Rendimiento'; Rec=$true; Risk='Seguro'
   Name='Desactivar hibernacion'
   Desc='Libera varios GB en C: (hiberfil.sys) y los arranques son siempre limpios.'
   Apply={ $a=(Get-PSDrive C).Free; powercfg -h off; Log ("Liberados {0} GB" -f [math]::Round(((Get-PSDrive C).Free-$a)/1GB,1)) }
   Undo={ powercfg -h on } }
@{ Id='memcomp'; Cat='Rendimiento'; Rec=$false; Risk='Moderado'
   Name='Desactivar compresion de memoria'
   Desc='Ahorra CPU. Solo recomendable con 16 GB de RAM o mas. Requiere reiniciar.'
   Apply={ Disable-MMAgent -MemoryCompression }
   Undo={ Enable-MMAgent -MemoryCompression } }
@{ Id='hags'; Cat='Rendimiento'; Rec=$true; Risk='Seguro'
   Name='Programacion de GPU por hardware + Modo juego'
   Desc='Menos latencia en juegos. Requiere reiniciar.'
   Apply={ Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' HwSchMode 2 -Type DWord
           if (-not (Test-Path 'HKCU:\Software\Microsoft\GameBar')) { New-Item 'HKCU:\Software\Microsoft\GameBar' -Force | Out-Null }
           Set-ItemProperty 'HKCU:\Software\Microsoft\GameBar' AutoGameModeEnabled 1 -Type DWord }
   Undo={ Remove-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' HwSchMode } }
@{ Id='startdelay'; Cat='Rendimiento'; Rec=$true; Risk='Seguro'
   Name='Programas de inicio sin retraso'
   Desc='Windows deja de esperar unos segundos antes de lanzar las apps de inicio.'
   Apply={ $k='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize'; if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }; Set-ItemProperty $k StartupDelayInMSec 0 -Type DWord }
   Undo={ Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' StartupDelayInMSec } }
@{ Id='wsearch'; Cat='Rendimiento'; Rec=$false; Risk='Moderado'
   Name='Desactivar el indexador de Windows Search'
   Desc='Menos uso de disco. Solo si usas Everything u otro buscador: la busqueda de archivos del Inicio sera mas lenta.'
   Apply={ Stop-Service WSearch -Force; Set-Service WSearch -StartupType Disabled }
   Undo={ Set-Service WSearch -StartupType Automatic; Start-Service WSearch } }

@{ Id='menus'; Cat='Rendimiento'; Rec=$true; Risk='Seguro'
   Name='Menus y apps colgadas mas rapidos'
   Desc='Los menus se abren en 100 ms en vez de 400 y Windows detecta una app colgada en 2 s. No toca animaciones.'
   Apply={ Set-ItemProperty 'HKCU:\Control Panel\Desktop' MenuShowDelay '100'; Set-ItemProperty 'HKCU:\Control Panel\Desktop' HungAppTimeout '2000'; Set-ItemProperty 'HKCU:\Control Panel\Desktop' WaitToKillAppTimeout '3000' }
   Undo={ Set-ItemProperty 'HKCU:\Control Panel\Desktop' MenuShowDelay '400'; Set-ItemProperty 'HKCU:\Control Panel\Desktop' HungAppTimeout '5000'; Set-ItemProperty 'HKCU:\Control Panel\Desktop' WaitToKillAppTimeout '20000' } }
@{ Id='mmcss'; Cat='Rendimiento'; Rec=$true; Risk='Seguro'
   Name='Prioridad para la app en primer plano y juegos'
   Desc='Ajusta el planificador multimedia (MMCSS) para que lo que usas tenga preferencia sobre lo de fondo.'
   Apply={ $m='HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; Set-ItemProperty $m SystemResponsiveness 10 -Type DWord
           $g="$m\Tasks\Games"; if (-not (Test-Path $g)) { New-Item $g -Force | Out-Null }
           Set-ItemProperty $g 'GPU Priority' 8 -Type DWord; Set-ItemProperty $g Priority 6 -Type DWord; Set-ItemProperty $g 'Scheduling Category' 'High'; Set-ItemProperty $g 'SFIO Priority' 'High'
           Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' Win32PrioritySeparation 38 -Type DWord }
   Undo={ Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' SystemResponsiveness 20 -Type DWord
          Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' Win32PrioritySeparation 2 -Type DWord } }

# ===== EXPLORADOR =====
@{ Id='folderdisc'; Cat='Explorador'; Rec=$true; Risk='Seguro'
   Name='No adivinar el tipo de carpeta'
   Desc='El Explorador deja de analizar cada carpeta (musica, fotos...) antes de mostrarla. Abre mucho mas rapido.'
   Apply={ $k='HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell'; if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }; Set-ItemProperty $k FolderType 'NotSpecified' }
   Undo={ Remove-ItemProperty 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell' FolderType } }
@{ Id='sepproc'; Cat='Explorador'; Rec=$true; Risk='Seguro'
   Name='Cada ventana en su propio proceso'
   Desc='Si una carpeta se cuelga, no se congela la barra de tareas ni el resto.'
   Apply={ Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' SeparateProcess 1 -Type DWord }
   Undo={ Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' SeparateProcess 0 -Type DWord } }
@{ Id='recent'; Cat='Explorador'; Rec=$true; Risk='Seguro'
   Name='Acceso rapido sin recientes ni frecuentes'
   Desc='Evita que el Explorador consulte rutas de red o discos lentos al abrirse. Abre en "Este equipo".'
   Apply={ $k='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'
           Set-ItemProperty $k ShowRecent 0 -Type DWord; Set-ItemProperty $k ShowFrequent 0 -Type DWord; Set-ItemProperty $k ShowCloudFilesInQuickAccess 0 -Type DWord
           Set-ItemProperty "$k\Advanced" LaunchTo 1 -Type DWord }
   Undo={ $k='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'
          Set-ItemProperty $k ShowRecent 1 -Type DWord; Set-ItemProperty $k ShowFrequent 1 -Type DWord; Set-ItemProperty $k ShowCloudFilesInQuickAccess 1 -Type DWord } }
@{ Id='linuxnav'; Cat='Explorador'; Rec=$true; Risk='Seguro'
   Name='Quitar "Linux" (WSL) del panel lateral'
   Desc='Evita que el Explorador despierte la maquina virtual de WSL. WSL sigue funcionando igual.'
   Apply={ $k='HKCU:\Software\Classes\CLSID\{B2B4A4D1-2754-4140-A2EB-9A76D9D7CDC6}'; if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }; Set-ItemProperty $k System.IsPinnedToNameSpaceTree 0 -Type DWord }
   Undo={ Remove-ItemProperty 'HKCU:\Software\Classes\CLSID\{B2B4A4D1-2754-4140-A2EB-9A76D9D7CDC6}' System.IsPinnedToNameSpaceTree } }
@{ Id='syncads'; Cat='Explorador'; Rec=$true; Risk='Seguro'
   Name='Sin anuncios de OneDrive en el Explorador'
   Desc='Quita las notificaciones de proveedores de sincronizacion.'
   Apply={ Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' ShowSyncProviderNotifications 0 -Type DWord }
   Undo={ Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' ShowSyncProviderNotifications 1 -Type DWord } }

# ===== PRIVACIDAD Y RUIDO =====
@{ Id='telemetry'; Cat='Privacidad'; Rec=$true; Risk='Seguro'
   Name='Telemetria de Windows desactivada'
   Desc='Detiene el servicio DiagTrack que envia datos de uso en segundo plano.'
   Apply={ Stop-Service DiagTrack -Force; Set-Service DiagTrack -StartupType Disabled }
   Undo={ Set-Service DiagTrack -StartupType Automatic; Start-Service DiagTrack } }
@{ Id='bing'; Cat='Privacidad'; Rec=$true; Risk='Seguro'
   Name='Menu Inicio sin busquedas en Bing'
   Desc='Las busquedas del Inicio son instantaneas y solo locales.'
   Apply={ $k='HKCU:\Software\Policies\Microsoft\Windows\Explorer'; if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }; Set-ItemProperty $k DisableSearchBoxSuggestions 1 -Type DWord
           Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' BingSearchEnabled 0 -Type DWord }
   Undo={ Remove-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' DisableSearchBoxSuggestions
          Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' BingSearchEnabled 1 -Type DWord } }
@{ Id='ads'; Cat='Privacidad'; Rec=$true; Risk='Seguro'
   Name='Sin sugerencias ni apps promocionadas'
   Desc='Windows deja de instalar apps de anuncio y de mostrar consejos.'
   Apply={ $k='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
           'SubscribedContent-338388Enabled','SubscribedContent-338389Enabled','SubscribedContent-353694Enabled','SubscribedContent-353696Enabled','SystemPaneSuggestionsEnabled','SilentInstalledAppsEnabled','SoftLandingEnabled' | ForEach-Object { Set-ItemProperty $k $_ 0 -Type DWord } }
   Undo={ $k='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
          'SystemPaneSuggestionsEnabled','SilentInstalledAppsEnabled','SoftLandingEnabled' | ForEach-Object { Set-ItemProperty $k $_ 1 -Type DWord } } }
@{ Id='deliveryopt'; Cat='Privacidad'; Rec=$true; Risk='Seguro'
   Name='Windows Update sin compartir con otros PCs'
   Desc='Tu conexion no se usa para enviar actualizaciones a desconocidos.'
   Apply={ $k='HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }; Set-ItemProperty $k DODownloadMode 0 -Type DWord }
   Undo={ Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' DODownloadMode } }
@{ Id='edgebg'; Cat='Privacidad'; Rec=$false; Risk='Seguro'
   Name='Edge sin quedarse en segundo plano'
   Desc='Recomendado si usas otro navegador (Chrome, Firefox...).'
   Apply={ $k='HKLM:\SOFTWARE\Policies\Microsoft\Edge'; if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }; Set-ItemProperty $k StartupBoostEnabled 0 -Type DWord; Set-ItemProperty $k BackgroundModeEnabled 0 -Type DWord }
   Undo={ Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' StartupBoostEnabled; Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' BackgroundModeEnabled } }
@{ Id='copilot'; Cat='Privacidad'; Rec=$true; Risk='Seguro'
   Name='Sin Copilot ni widgets'
   Desc='Quita Copilot y el panel de noticias/widgets.'
   Apply={ $k='HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot'; if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }; Set-ItemProperty $k TurnOffWindowsCopilot 1 -Type DWord
           $k='HKLM:\SOFTWARE\Policies\Microsoft\Dsh'; if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }; Set-ItemProperty $k AllowNewsAndInterests 0 -Type DWord }
   Undo={ Remove-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' TurnOffWindowsCopilot; Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' AllowNewsAndInterests } }

# ===== LIMPIEZA =====
@{ Id='temp'; Cat='Limpieza'; Rec=$true; Risk='Seguro'
   Name='Borrar archivos temporales'
   Desc='Temporales de usuario, de Windows y descargas viejas de Windows Update.'
   Apply={ $a=(Get-PSDrive C).Free
           Remove-Item "$env:TEMP\*" -Recurse -Force; Remove-Item 'C:\Windows\Temp\*' -Recurse -Force
           Stop-Service wuauserv -Force; Remove-Item 'C:\Windows\SoftwareDistribution\Download\*' -Recurse -Force; Start-Service wuauserv
           Log ("Liberados {0} GB" -f [math]::Round(((Get-PSDrive C).Free-$a)/1GB,2)) }
   Undo={ Log 'Los temporales borrados no se recuperan (no hace falta).' } }
@{ Id='trim'; Cat='Limpieza'; Rec=$true; Risk='Seguro'
   Name='Optimizar los SSD (TRIM)'
   Desc='Mantiene la velocidad de escritura de los SSD. No toca los discos duros.'
   Apply={ Get-PhysicalDisk | Where-Object MediaType -eq 'SSD' | ForEach-Object { Get-Partition -DiskNumber $_.DeviceId } | Where-Object DriveLetter | ForEach-Object { Optimize-Volume -DriveLetter $_.DriveLetter -ReTrim; Log "TRIM en $($_.DriveLetter):" } }
   Undo={ Log 'TRIM no necesita deshacerse.' } }
@{ Id='bloat'; Cat='Limpieza'; Rec=$true; Risk='Moderado'
   Name='Quitar apps basura de Windows'
   Desc='Game Bar, Xbox, Noticias, Tiempo, Solitario, Clipchamp, Cortana, Copilot, Teams personal, Dev Home... Se pueden reinstalar desde la Tienda.'
   Apply={ $l='Microsoft.XboxGamingOverlay','Microsoft.XboxGameOverlay','Microsoft.XboxSpeechToTextOverlay','Microsoft.GamingApp','Microsoft.XboxApp','Microsoft.BingNews','Microsoft.BingWeather','Microsoft.BingSearch','Microsoft.GetHelp','Microsoft.Getstarted','Microsoft.MicrosoftSolitaireCollection','Microsoft.People','Microsoft.WindowsFeedbackHub','Microsoft.WindowsMaps','Microsoft.ZuneVideo','Clipchamp.Clipchamp','Microsoft.Todos','Microsoft.PowerAutomateDesktop','Microsoft.549981C3F5F10','Microsoft.MicrosoftOfficeHub','MicrosoftTeams','MSTeams','Microsoft.Windows.DevHome','Microsoft.Copilot','Microsoft.Microsoft3DViewer','Microsoft.MSPaint','Microsoft.MixedReality.Portal','Microsoft.SkypeApp'
           foreach ($n in $l) { $p = Get-AppxPackage -AllUsers -Name $n; if ($p) { $p | Remove-AppxPackage -AllUsers; Log "Quitada: $n" }
                                Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq $n | Remove-AppxProvisionedPackage -Online | Out-Null } }
   Undo={ Log 'Reinstala las apps que quieras desde Microsoft Store.' } }
@{ Id='gamedvr'; Cat='Limpieza'; Rec=$true; Risk='Seguro'
   Name='Grabacion de partidas en segundo plano OFF'
   Desc='Game DVR graba continuamente mientras juegas. Desactivarlo da FPS y evita avisos de ms-gamingoverlay.'
   Apply={ if (-not (Test-Path 'HKCU:\System\GameConfigStore')) { New-Item 'HKCU:\System\GameConfigStore' -Force | Out-Null }; Set-ItemProperty 'HKCU:\System\GameConfigStore' GameDVR_Enabled 0 -Type DWord
           $k='HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }; Set-ItemProperty $k AppCaptureEnabled 0 -Type DWord
           $k='HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR'; if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }; Set-ItemProperty $k AllowGameDVR 0 -Type DWord }
   Undo={ Set-ItemProperty 'HKCU:\System\GameConfigStore' GameDVR_Enabled 1 -Type DWord; Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' AllowGameDVR } }

# ===== RATON =====
@{ Id='clicklock'; Cat='Raton'; Rec=$true; Risk='Seguro'
   Name='Desactivar Bloqueo de clic (ClickLock)'
   Desc='Si esta activo, los clics "se enganchan": hay que pulsar 2-3 veces y las ventanas se sueltan al arrastrar.'
   Apply={ [WT.Win]::SystemParametersInfo(0x101F, 0, [IntPtr]::Zero, 3) | Out-Null }
   Undo={ [WT.Win]::SystemParametersInfo(0x101F, 0, [IntPtr]1, 3) | Out-Null } }
@{ Id='usbsuspend'; Cat='Raton'; Rec=$true; Risk='Seguro'
   Name='USB sin suspension selectiva'
   Desc='Evita que el raton y el teclado "se duerman" y den saltos o tirones.'
   Apply={ powercfg /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0; powercfg /setactive SCHEME_CURRENT
           Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable | Where-Object { $_.InstanceName -match 'USB|HID' } | ForEach-Object { Set-CimInstance -InputObject $_ -Property @{Enable=$false} } }
   Undo={ powercfg /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 1; powercfg /setactive SCHEME_CURRENT } }
@{ Id='fancyzones'; Cat='Raton'; Rec=$false; Risk='Seguro'
   Name='PowerToys: desactivar FancyZones'
   Desc='Causa conocida de lag del cursor y de arrastres que se cortan. Solo si tienes PowerToys.'
   Apply={ $p = Join-Path $env:LOCALAPPDATA 'Microsoft\PowerToys\settings.json'
           if (Test-Path $p) { Get-Process 'PowerToys*' | Stop-Process -Force; Start-Sleep 2
             $j = Get-Content $p -Raw | ConvertFrom-Json; $j.enabled.FancyZones = $false; $j | ConvertTo-Json -Depth 20 | Set-Content $p -Encoding UTF8
             Log 'FancyZones off. Vuelve a abrir PowerToys desde el Inicio.' } else { Log 'PowerToys no instalado.' } }
   Undo={ $p = Join-Path $env:LOCALAPPDATA 'Microsoft\PowerToys\settings.json'
          if (Test-Path $p) { $j = Get-Content $p -Raw | ConvertFrom-Json; $j.enabled.FancyZones = $true; $j | ConvertTo-Json -Depth 20 | Set-Content $p -Encoding UTF8 } } }

# ===== SERVICIOS DE TERCEROS =====
@{ Id='svc3'; Cat='Servicios'; Rec=$false; Risk='Moderado'
   Name='Servicios de terceros a "manual"'
   Desc='Razer, VMware, OpenVPN, Paragon, Corsair, Logitech, Adobe... dejan de arrancar con Windows. Siguen funcionando al abrir su programa (VMware puede pedir arrancar sus servicios).'
   Apply={ $l='Razer Chroma SDK Diagnostic Service','Razer Chroma SDK Server','Razer Chroma SDK Service','RazerExperienceService','Razer Game Manager Service 3','RGS','Razer Update Service','WYVRN Service','VMAuthdService','VMnetDHCP','VMware NAT Service','VMUSBArbService','OpenVPNService','ParagonLinuxFSMounter','CorsairService','CorsairLLAService','LGHUBUpdaterService','AdobeARMservice','AdobeUpdateService','GoogleChromeElevationService','edgeupdate','edgeupdatem','MozillaMaintenance'
           foreach ($s in $l) { if (Get-Service -Name $s) { Set-Service -Name $s -StartupType Manual; Log "Manual: $s" } } }
   Undo={ $l='Razer Chroma SDK Server','Razer Chroma SDK Service','RazerExperienceService','Razer Game Manager Service 3','VMAuthdService','VMnetDHCP','VMware NAT Service','VMUSBArbService','OpenVPNService','ParagonLinuxFSMounter'
          foreach ($s in $l) { if (Get-Service -Name $s) { Set-Service -Name $s -StartupType Automatic } } } }
@{ Id='updtasks'; Cat='Servicios'; Rec=$true; Risk='Seguro'
   Name='Tareas de actualizadores en segundo plano OFF'
   Desc='AMD Link, Firefox Default Browser Agent, Google Platform Experience, SoftLanding...'
   Apply={ 'AMDLinkUpdate','ModifyLinkUpdate','RunPlatformExperienceHelperOnUnlock','RunPlatformExperienceHelper_Daily','SoftLandingCreativeManagementTask','StartDVR' | ForEach-Object { Get-ScheduledTask -TaskName $_ | Disable-ScheduledTask | Out-Null }
           Get-ScheduledTask -TaskName 'Firefox Default Browser Agent*' | Disable-ScheduledTask | Out-Null }
   Undo={ 'AMDLinkUpdate','ModifyLinkUpdate','StartDVR' | ForEach-Object { Get-ScheduledTask -TaskName $_ | Enable-ScheduledTask | Out-Null } } }
)
$Categories = @(
    @{ Key='Diagnostico'; Label='Diagnostico'; Icon=[char]0xE9D9; Sub='Estado de tu PC' }
    @{ Key='Rendimiento'; Label='Rendimiento'; Icon=[char]0xEC4A; Sub='Energia, CPU, GPU' }
    @{ Key='Explorador';  Label='Explorador';  Icon=[char]0xEC50; Sub='Que no se cuelgue' }
    @{ Key='Privacidad';  Label='Privacidad';  Icon=[char]0xE72E; Sub='Menos ruido de fondo' }
    @{ Key='Limpieza';    Label='Limpieza';    Icon=[char]0xE74D; Sub='Espacio y apps basura' }
    @{ Key='Raton';       Label='Raton';       Icon=[char]0xE962; Sub='Clics y tirones' }
    @{ Key='Servicios';   Label='Servicios';   Icon=[char]0xE713; Sub='Lo que arranca solo' }
    @{ Key='Registro';    Label='Registro';    Icon=[char]0xE9F9; Sub='Lo que ha pasado' }
)
#endregion

#region ---------- Interfaz (XAML) ----------
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="RunWindowsRun" Width="1120" Height="720" MinWidth="980" MinHeight="620"
        WindowStartupLocation="CenterScreen" WindowStyle="None" AllowsTransparency="True"
        Background="Transparent" ResizeMode="CanResizeWithGrip" FontFamily="Segoe UI Variable Display, Segoe UI">
  <Window.Resources>
    <SolidColorBrush x:Key="Bg" Color="#0E1016"/>
    <SolidColorBrush x:Key="Side" Color="#12151F"/>
    <SolidColorBrush x:Key="Card" Color="#181C29"/>
    <SolidColorBrush x:Key="CardHover" Color="#1E2333"/>
    <SolidColorBrush x:Key="Line" Color="#252A3B"/>
    <SolidColorBrush x:Key="Txt" Color="#E8EAF2"/>
    <SolidColorBrush x:Key="Muted" Color="#8C93AB"/>
    <LinearGradientBrush x:Key="Accent" StartPoint="0,0" EndPoint="1,1">
      <GradientStop Color="#7C5CFF" Offset="0"/>
      <GradientStop Color="#00C2FF" Offset="1"/>
    </LinearGradientBrush>

    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Width="46" Height="26">
              <Border x:Name="Track" CornerRadius="13" Background="#2A3046" BorderBrush="#3A4160" BorderThickness="1"/>
              <Ellipse x:Name="Knob" Width="18" Height="18" Fill="#9AA1B8" HorizontalAlignment="Left" Margin="4,0,0,0"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Track" Property="Background" Value="{StaticResource Accent}"/>
                <Setter TargetName="Track" Property="BorderThickness" Value="0"/>
                <Setter TargetName="Knob" Property="Fill" Value="White"/>
                <Setter TargetName="Knob" Property="HorizontalAlignment" Value="Right"/>
                <Setter TargetName="Knob" Property="Margin" Value="0,0,4,0"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="0,2"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="Bd" CornerRadius="10" Padding="14,10" Background="Transparent">
              <Grid>
                <Border x:Name="Bar" Width="3" CornerRadius="2" HorizontalAlignment="Left" Margin="-14,2,0,2" Background="{StaticResource Accent}" Visibility="Collapsed"/>
                <ContentPresenter/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#1A1E2C"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#1F2436"/>
                <Setter TargetName="Bar" Property="Visibility" Value="Visible"/>
                <Setter Property="Foreground" Value="{StaticResource Txt}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource Txt}"/>
      <Setter Property="Background" Value="#20263A"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Padding" Value="16,9"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" CornerRadius="10" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Bd" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="TitleBtn" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="Width" Value="46"/><Setter Property="Height" Value="36"/>
      <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/><Setter Property="FontSize" Value="10"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="Transparent" CornerRadius="8"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#262B3D"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="6"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Track x:Name="PART_Track" IsDirectionReversed="True">
              <Track.Thumb>
                <Thumb>
                  <Thumb.Template>
                    <ControlTemplate><Border CornerRadius="3" Background="#323850"/></ControlTemplate>
                  </Thumb.Template>
                </Thumb>
              </Track.Thumb>
            </Track>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Border CornerRadius="16" Background="{StaticResource Bg}" BorderBrush="#232838" BorderThickness="1">
    <Grid>
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="250"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <!-- Barra lateral -->
      <Border Grid.Column="0" Background="{StaticResource Side}" CornerRadius="16,0,0,16">
        <DockPanel Margin="18,20,18,18">
          <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="4,0,0,26">
            <Border Width="40" Height="40" CornerRadius="12" Background="{StaticResource Accent}">
              <TextBlock Text="&#xE945;" FontFamily="Segoe MDL2 Assets" FontSize="20" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <StackPanel Margin="12,0,0,0" VerticalAlignment="Center">
              <TextBlock Text="RunWindowsRun" FontSize="20" FontWeight="Bold" Foreground="{StaticResource Txt}"/>
              <TextBlock x:Name="VerTxt" Text="v1.0" FontSize="11" Foreground="{StaticResource Muted}"/>
            </StackPanel>
          </StackPanel>
          <Border DockPanel.Dock="Bottom" CornerRadius="12" Background="#171B28" Padding="14" Margin="0,12,0,0">
            <StackPanel>
              <CheckBox x:Name="RestoreChk" IsChecked="True" Style="{StaticResource Switch}" HorizontalAlignment="Left"/>
              <TextBlock Text="Punto de restauracion antes de aplicar" Foreground="{StaticResource Muted}" FontSize="11" TextWrapping="Wrap" Margin="0,8,0,0"/>
            </StackPanel>
          </Border>
          <StackPanel x:Name="Nav"/>
        </DockPanel>
      </Border>

      <!-- Contenido -->
      <Grid Grid.Column="1">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="*"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Barra de titulo -->
        <Grid x:Name="TitleBar" Grid.Row="0" Background="Transparent" Height="44">
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,6,8,0">
            <Button x:Name="MinBtn" Style="{StaticResource TitleBtn}" Content="&#xE921;"/>
            <Button x:Name="MaxBtn" Style="{StaticResource TitleBtn}" Content="&#xE922;"/>
            <Button x:Name="CloseBtn" Style="{StaticResource TitleBtn}" Content="&#xE8BB;"/>
          </StackPanel>
        </Grid>

        <!-- Cabecera de pagina -->
        <Grid Grid.Row="1" Margin="32,0,32,16">
          <StackPanel>
            <TextBlock x:Name="PageTitle" Text="Diagnostico" FontSize="28" FontWeight="SemiBold" Foreground="{StaticResource Txt}"/>
            <TextBlock x:Name="PageSub" Text="" FontSize="13" Foreground="{StaticResource Muted}" Margin="0,4,0,0"/>
          </StackPanel>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Bottom">
            <Button x:Name="SelRecBtn" Style="{StaticResource Btn}" Content="Marcar recomendados" Margin="0,0,8,0"/>
            <Button x:Name="SelNoneBtn" Style="{StaticResource Btn}" Content="Desmarcar todo"/>
          </StackPanel>
        </Grid>

        <!-- Paginas -->
        <Grid x:Name="Pages" Grid.Row="2" Margin="32,0,24,0"/>

        <!-- Barra inferior -->
        <Border Grid.Row="3" Margin="32,14,32,22" CornerRadius="14" Background="{StaticResource Card}" Padding="18,14">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel VerticalAlignment="Center">
              <TextBlock x:Name="StatusTxt" Text="Listo. Elige que quieres optimizar." Foreground="{StaticResource Txt}" FontSize="13"/>
              <ProgressBar x:Name="Prog" Height="5" Margin="0,8,24,0" Minimum="0" Maximum="100" Value="0" Background="#252A3B" BorderThickness="0" Foreground="{StaticResource Accent}"/>
            </StackPanel>
            <StackPanel Grid.Column="1" Orientation="Horizontal">
              <Button x:Name="ExportBtn" Style="{StaticResource Btn}" Content="Exportar informe" Margin="0,0,8,0"/>
              <Button x:Name="UndoBtn" Style="{StaticResource Btn}" Content="Deshacer marcados" Margin="0,0,8,0"/>
              <Button x:Name="ApplyBtn" Style="{StaticResource Btn}" Background="{StaticResource Accent}" FontWeight="SemiBold" Padding="22,9">
                <StackPanel Orientation="Horizontal">
                  <TextBlock Text="&#xE768;" FontFamily="Segoe MDL2 Assets" VerticalAlignment="Center" Margin="0,0,8,0"/>
                  <TextBlock x:Name="ApplyTxt" Text="Aplicar (0)"/>
                </StackPanel>
              </Button>
            </StackPanel>
          </Grid>
        </Border>
      </Grid>
    </Grid>
  </Border>
</Window>
'@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$Window = [Windows.Markup.XamlReader]::Load($reader)
$ui = @{}
$xaml.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object { $n = $_.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml'); $ui[$n] = $Window.FindName($n) }
$ui.VerTxt.Text = "v$WT_VERSION  -  sin tocar efectos visuales"
#endregion

#region ---------- Helpers de UI ----------
function New-Brush($hex) { [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }
function Esc($s) { [Security.SecurityElement]::Escape([string]$s) }
$NS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"'

function New-TweakCard($t) {
    $badgeColor = if ($t.Risk -eq 'Seguro') { '#1F3B2E' } else { '#3E3220' }
    $badgeText  = if ($t.Risk -eq 'Seguro') { '#5BE49B' } else { '#FFC266' }
    $rec = if ($t.Rec) { "<Border CornerRadius='6' Background='#272046' Padding='8,2' Margin='6,0,0,0'><TextBlock Text='Recomendado' FontSize='11' Foreground='#B9A7FF'/></Border>" } else { '' }
    $x = @"
<Border $NS xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" CornerRadius="14" Background="#181C29" BorderBrush="#222738" BorderThickness="1" Padding="20,16" Margin="0,0,8,10">
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <StackPanel Margin="0,0,20,0">
      <StackPanel Orientation="Horizontal">
        <TextBlock Text="$(Esc $t.Name)" FontSize="15" FontWeight="SemiBold" Foreground="#E8EAF2" VerticalAlignment="Center"/>
        <Border CornerRadius="6" Background="$badgeColor" Padding="8,2" Margin="10,0,0,0"><TextBlock Text="$(Esc $t.Risk)" FontSize="11" Foreground="$badgeText"/></Border>
        $rec
      </StackPanel>
      <TextBlock Text="$(Esc $t.Desc)" FontSize="12.5" Foreground="#8C93AB" TextWrapping="Wrap" Margin="0,6,0,0"/>
    </StackPanel>
    <CheckBox x:Name="Chk" Grid.Column="1" VerticalAlignment="Center" Style="{DynamicResource Switch}"/>
  </Grid>
</Border>
"@
    $el = [Windows.Markup.XamlReader]::Parse($x)
    $el.Add_MouseEnter({ $this.Background = New-Brush '#1E2333' })
    $el.Add_MouseLeave({ $this.Background = New-Brush '#181C29' })
    return $el
}

function New-InfoCard($title, $value, $state) {
    $col = switch ($state) { 'ok' { '#5BE49B' } 'warn' { '#FFC266' } 'bad' { '#FF6B81' } default { '#8C93AB' } }
    $ico = switch ($state) { 'ok' { '&#xE73E;' } 'warn' { '&#xE7BA;' } 'bad' { '&#xEA39;' } default { '&#xE946;' } }
    $x = @"
<Border $NS CornerRadius="14" Background="#181C29" BorderBrush="#222738" BorderThickness="1" Padding="18,14" Margin="0,0,10,10" Width="300">
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Border Width="36" Height="36" CornerRadius="10" Background="#20263A" VerticalAlignment="Top">
      <TextBlock Text="$ico" FontFamily="Segoe MDL2 Assets" FontSize="15" Foreground="$col" HorizontalAlignment="Center" VerticalAlignment="Center"/>
    </Border>
    <StackPanel Grid.Column="1" Margin="12,0,0,0">
      <TextBlock Text="$(Esc $title)" FontSize="12" Foreground="#8C93AB"/>
      <TextBlock Text="$(Esc $value)" FontSize="14" FontWeight="SemiBold" Foreground="#E8EAF2" TextWrapping="Wrap" Margin="0,3,0,0"/>
    </StackPanel>
  </Grid>
</Border>
"@
    [Windows.Markup.XamlReader]::Parse($x)
}
#endregion

#region ---------- Construir paginas y navegacion ----------
$Pages = @{}
$Checks = @{}
$LogBox = $null
$DiagPanel = $null

foreach ($c in $Categories) {
    # boton de navegacion
    $navX = @"
<RadioButton $NS GroupName="nav" Style="{DynamicResource Nav}">
  <StackPanel Orientation="Horizontal">
    <TextBlock Text="$($c.Icon)" FontFamily="Segoe MDL2 Assets" FontSize="16" VerticalAlignment="Center" Width="26"/>
    <StackPanel Margin="6,0,0,0">
      <TextBlock Text="$($c.Label)" FontSize="14"/>
      <TextBlock Text="$($c.Sub)" FontSize="11" Opacity="0.6"/>
    </StackPanel>
  </StackPanel>
</RadioButton>
"@
    $nav = [Windows.Markup.XamlReader]::Parse($navX)
    $nav.Tag = $c.Key
    $ui.Nav.Children.Add($nav) | Out-Null

    # pagina
    $sv = New-Object Windows.Controls.ScrollViewer
    $sv.VerticalScrollBarVisibility = 'Auto'
    $sv.Visibility = 'Collapsed'

    if ($c.Key -eq 'Diagnostico') {
        $outer = New-Object Windows.Controls.StackPanel
        $btnX = "<Button $NS Style='{DynamicResource Btn}' HorizontalAlignment='Left' Margin='0,0,0,16' Padding='18,10'><StackPanel Orientation='Horizontal'><TextBlock Text='&#xE72C;' FontFamily='Segoe MDL2 Assets' VerticalAlignment='Center' Margin='0,0,8,0'/><TextBlock Text='Analizar mi PC'/></StackPanel></Button>"
        $diagBtn = [Windows.Markup.XamlReader]::Parse($btnX)
        $outer.Children.Add($diagBtn) | Out-Null
        $DiagPanel = New-Object Windows.Controls.WrapPanel
        $outer.Children.Add($DiagPanel) | Out-Null
        $sv.Content = $outer
        $Script:DiagBtn = $diagBtn
    }
    elseif ($c.Key -eq 'Registro') {
        $LogBox = New-Object Windows.Controls.TextBox
        $LogBox.IsReadOnly = $true
        $LogBox.TextWrapping = 'Wrap'
        $LogBox.VerticalScrollBarVisibility = 'Auto'
        $LogBox.Background = New-Brush '#0B0D13'
        $LogBox.Foreground = New-Brush '#9FE6C0'
        $LogBox.BorderBrush = New-Brush '#222738'
        $LogBox.Padding = '14'
        $LogBox.FontFamily = 'Cascadia Mono, Consolas'
        $LogBox.FontSize = 12.5
        $LogBox.MinHeight = 380
        $LogBox.Text = "RunWindowsRun v$WT_VERSION listo.`r`n"
        $sv.Content = $LogBox
    }
    else {
        $sp = New-Object Windows.Controls.StackPanel
        foreach ($t in ($Tweaks | Where-Object { $_.Cat -eq $c.Key })) {
            $card = New-TweakCard $t
            $chk = $card.FindName('Chk')
            $chk.IsChecked = [bool]$t.Rec
            $chk.Add_Click({ Update-Count })
            $Checks[$t.Id] = $chk
            $sp.Children.Add($card) | Out-Null
        }
        $sv.Content = $sp
    }
    $ui.Pages.Children.Add($sv) | Out-Null
    $Pages[$c.Key] = $sv

    $nav.Add_Checked({
        $k = $this.Tag
        foreach ($p in $Pages.Keys) { $Pages[$p].Visibility = if ($p -eq $k) { 'Visible' } else { 'Collapsed' } }
        $cat = $Categories | Where-Object { $_.Key -eq $k }
        $ui.PageTitle.Text = $cat.Label
        $n = @($Tweaks | Where-Object { $_.Cat -eq $k }).Count
        $ui.PageSub.Text = if ($n) { "$($cat.Sub)  -  $n ajustes" } else { $cat.Sub }
        $vis = if ($n) { 'Visible' } else { 'Collapsed' }
        $ui.SelRecBtn.Visibility = $vis; $ui.SelNoneBtn.Visibility = $vis
    })
}

function Update-Count {
    $n = @($Checks.Values | Where-Object { $_.IsChecked }).Count
    $ui.ApplyTxt.Text = "Aplicar ($n)"
}
Update-Count
$ui.Nav.Children[0].IsChecked = $true
#endregion

#region ---------- Trabajo en segundo plano ----------
$sync = [hashtable]::Synchronized(@{ Queue = New-Object System.Collections.Concurrent.ConcurrentQueue[string]; Progress = 0; Busy = $false; Diag = $null })

function Add-Log($m) { $LogBox.AppendText("[$(Get-Date -f HH:mm:ss)] $m`r`n"); $LogBox.ScrollToEnd() }

$WorkerPreamble = @'
param($sync, $jobs, $mode, $restore)
$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Name Win -Namespace WT -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint b, System.IntPtr c, uint d);'
function Log($m) { $sync.Queue.Enqueue("   $m") }
'@

$WorkerBody = @'
$sync.Busy = $true
if ($restore -and $mode -eq 'apply') {
  $sync.Queue.Enqueue('Creando punto de restauracion...')
  Enable-ComputerRestore -Drive 'C:\'
  New-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' -Name SystemRestorePointCreationFrequency -Value 0 -PropertyType DWord -Force | Out-Null
  try { Checkpoint-Computer -Description 'RunWindowsRun' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop; $sync.Queue.Enqueue('   OK punto "RunWindowsRun" creado') }
  catch { $sync.Queue.Enqueue("   Aviso: $($_.Exception.Message)") }
}
$i = 0
foreach ($j in $jobs) {
  $i++
  $sync.Queue.Enqueue(("{0} {1}" -f $(if ($mode -eq 'apply') {'>>'} else {'<<'}), $j.Name))
  try { & ([scriptblock]::Create($j.Code)); $sync.Queue.Enqueue('   OK') }
  catch { $sync.Queue.Enqueue("   ERROR: $($_.Exception.Message)") }
  $sync.Progress = [int](100 * $i / $jobs.Count)
}
$sync.Queue.Enqueue('__DONE__')
$sync.Busy = $false
'@

$DiagBody = @'
param($sync)
$ErrorActionPreference = 'SilentlyContinue'
$r = New-Object System.Collections.ArrayList
function Add($t,$v,$s) { [void]$r.Add(@{T=$t;V=$v;S=$s}) }

$os = Get-CimInstance Win32_OperatingSystem
$ver = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
Add 'Sistema' ("{0} {1} (build {2}.{3})" -f $os.Caption.Replace('Microsoft ',''), $ver.DisplayVersion, $ver.CurrentBuild, $ver.UBR) 'info'

$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
Add 'Procesador' ("{0} - {1} nucleos / {2} hilos" -f $cpu.Name.Trim(), $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors) 'info'

$sync.Queue.Enqueue('Midiendo el Turbo del procesador (12 s de carga)...')
$jobs = 1..$cpu.NumberOfLogicalProcessors | ForEach-Object { Start-Job { $e=(Get-Date).AddSeconds(12); while((Get-Date) -lt $e){ [math]::Sqrt(9) | Out-Null } } }
Start-Sleep 6
$v = 1..4 | ForEach-Object { (Get-CimInstance Win32_PerfFormattedData_Counters_ProcessorInformation -Filter "Name='_Total'").PercentProcessorPerformance; Start-Sleep 1 }
$jobs | Stop-Job; $jobs | Remove-Job -Force
$p = [math]::Round(($v | Measure-Object -Average).Average)
$ghz = [math]::Round($cpu.MaxClockSpeed / 1000 * $p / 100, 2)
if ($p -gt 103) { Add 'Turbo del procesador' "Funciona: ~$ghz GHz en carga" 'ok' }
elseif ($p -gt 0) { Add 'Turbo del procesador' "No sube ($ghz GHz). Revisa la BIOS y el plan de energia" 'warn' }
else { Add 'Turbo del procesador' 'No se pudo medir' 'info' }

$tot = [math]::Round($os.TotalVisibleMemorySize/1MB,1)
$used = [math]::Round(($os.TotalVisibleMemorySize-$os.FreePhysicalMemory)/1MB,1)
$mods = @(Get-CimInstance Win32_PhysicalMemory)
$spd = ($mods | Measure-Object ConfiguredClockSpeed -Minimum).Minimum
Add 'Memoria RAM' ("$used de $tot GB en uso - {0} modulos a $spd MHz" -f $mods.Count) $(if ($used/$tot -gt 0.85) {'warn'} else {'ok'})

Get-CimInstance Win32_VideoController | ForEach-Object {
  $age = ((Get-Date) - $_.DriverDate).Days
  Add 'Grafica' ("{0} - driver de {1:dd/MM/yyyy}" -f $_.Name, $_.DriverDate) $(if ($age -gt 365) {'warn'} else {'ok'})
}

Get-PhysicalDisk | ForEach-Object {
  $c = $_ | Get-StorageReliabilityCounter
  $letters = (Get-Partition -DiskNumber $_.DeviceId | Where-Object DriveLetter | ForEach-Object { "$($_.DriveLetter):" }) -join ' '
  $state = switch ($_.HealthStatus) { 'Healthy' {'ok'} 'Warning' {'warn'} default {'bad'} }
  $extra = ''
  if ($c.PowerOnHours) { $extra += " - $($c.PowerOnHours) h" }
  if ($c.ReadErrorsUncorrected -gt 0) { $extra += " - $($c.ReadErrorsUncorrected) errores lectura"; $state = 'bad' }
  if ($c.Temperature) { $extra += " - $($c.Temperature) C" }
  Add ("Disco {0} {1}" -f $_.MediaType, $letters) ("{0} - {1}{2}" -f $_.FriendlyName, $_.HealthStatus, $extra) $state
}
Get-CimInstance -Namespace root\wmi MSStorageDriver_FailurePredictStatus | Where-Object PredictFailure | ForEach-Object { Add 'SMART' "Un disco predice FALLO: haz copia de seguridad YA" 'bad' }

$c = (Get-PSDrive C)
$free = [math]::Round($c.Free/1GB); $pct = [math]::Round(100*$c.Free/($c.Free+$c.Used))
Add 'Espacio libre en C:' "$free GB ($pct %)" $(if ($pct -lt 10) {'bad'} elseif ($pct -lt 20) {'warn'} else {'ok'})

$net = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=4')
if ($net.Count) { Add 'Unidades de red' ("{0} conectadas ({1}). Si el servidor tarda, el Explorador se congela" -f $net.Count, (($net | ForEach-Object DeviceID) -join ' ')) $(if ($net.Count -gt 2) {'warn'} else {'info'}) }

$mask = (Get-ItemProperty 'HKCU:\Control Panel\Desktop').UserPreferencesMask
if ($mask -and ($mask[0] -band 0x80)) { Add 'Bloqueo de clic (ClickLock)' 'ACTIVADO: causa clics raros. Desactivalo en Raton' 'bad' } else { Add 'Bloqueo de clic (ClickLock)' 'Desactivado' 'ok' }

$run = 0
foreach ($k in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run') {
  $ap = if ($k -like 'HKCU*') { 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' } elseif ($k -like '*WOW6432*') { 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32' } else { 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' }
  $a = Get-ItemProperty $ap
  (Get-ItemProperty $k).PSObject.Properties | Where-Object { $_.Name -notlike 'PS*' } | ForEach-Object { $s = $a.($_.Name); if (-not $s -or $s[0] -eq 2 -or $s[0] -eq 6) { $run++ } }
}
Add 'Programas al iniciar' "$run activos en el registro" $(if ($run -gt 8) {'warn'} else {'ok'})

$procs = (Get-Process).Count
Add 'Procesos abiertos' "$procs" $(if ($procs -gt 250) {'warn'} else {'ok'})

$hooks = Get-Process | Where-Object { $_.Name -match '^(PowerToys\.FancyZones|TranslucentTB|spacedesk|Windhawk|ExplorerPatcher|StartAllBack|DisplayFusion)' } | Select-Object -ExpandProperty Name -Unique
if ($hooks) { Add 'Programas que modifican el escritorio' (($hooks -join ', ') + '. Si hay tirones del raton, prueba a cerrarlos') 'warn' }

$sync.Diag = $r
$sync.Queue.Enqueue('__DIAGDONE__')
'@

function Start-Worker($mode) {
    if ($sync.Busy) { return }
    $sel = @($Tweaks | Where-Object { $Checks[$_.Id].IsChecked })
    if (-not $sel.Count) { $ui.StatusTxt.Text = 'No hay nada marcado.'; return }
    $verb = if ($mode -eq 'apply') { 'aplicar' } else { 'deshacer' }
    $r = [Windows.MessageBox]::Show("Vas a $verb $($sel.Count) ajustes. Continuar?", 'RunWindowsRun', 'YesNo', 'Question')
    if ($r -ne 'Yes') { return }
    $jobs = @($sel | ForEach-Object { @{ Name = $_.Name; Code = $(if ($mode -eq 'apply') { $_.Apply.ToString() } else { $_.Undo.ToString() }) } })
    $sync.Progress = 0
    $ui.Prog.Value = 0
    $ui.ApplyBtn.IsEnabled = $false; $ui.UndoBtn.IsEnabled = $false
    $ui.StatusTxt.Text = "Trabajando... ($($sel.Count) ajustes)"
    Add-Log "===== $($verb.ToUpper()) $($sel.Count) AJUSTES ====="
    $ps = [powershell]::Create()
    $ps.AddScript($WorkerPreamble + "`r`n" + $WorkerBody).AddArgument($sync).AddArgument($jobs).AddArgument($mode).AddArgument([bool]$ui.RestoreChk.IsChecked) | Out-Null
    $Script:Handle = $ps.BeginInvoke()
    $Script:PS = $ps
}

function Start-Diag {
    if ($sync.Busy) { return }
    $sync.Busy = $true
    $DiagPanel.Children.Clear()
    $ui.StatusTxt.Text = 'Analizando tu PC...'
    $ui.Prog.IsIndeterminate = $true
    $Script:DiagBtn.IsEnabled = $false
    $ps = [powershell]::Create()
    $ps.AddScript($DiagBody).AddArgument($sync) | Out-Null
    $Script:DHandle = $ps.BeginInvoke()
    $Script:DPS = $ps
}

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(150)
$timer.Add_Tick({
    $m = $null
    while ($sync.Queue.TryDequeue([ref]$m)) {
        if ($m -eq '__DONE__') {
            $ui.Prog.Value = 100
            $ui.ApplyBtn.IsEnabled = $true; $ui.UndoBtn.IsEnabled = $true
            $ui.StatusTxt.Text = 'Hecho. Reinicia el PC para que todo quede aplicado.'
            Add-Log '===== FIN. Reinicia el PC. ====='
            [Windows.MessageBox]::Show("Listo.`n`nReinicia el PC para que todos los cambios se apliquen.`nEl detalle esta en la seccion Registro.", 'RunWindowsRun', 'OK', 'Information') | Out-Null
            continue
        }
        if ($m -eq '__DIAGDONE__') {
            $sync.Busy = $false
            $ui.Prog.IsIndeterminate = $false; $ui.Prog.Value = 100
            $Script:DiagBtn.IsEnabled = $true
            foreach ($d in $sync.Diag) { $DiagPanel.Children.Add((New-InfoCard $d.T $d.V $d.S)) | Out-Null; Add-Log ("[{0}] {1}: {2}" -f $d.S.ToUpper(), $d.T, $d.V) }
            $bad = @($sync.Diag | Where-Object { $_.S -in 'bad','warn' }).Count
            $ui.StatusTxt.Text = if ($bad) { "Analisis completo: $bad cosas a revisar (en amarillo/rojo)." } else { 'Analisis completo: todo en orden.' }
            continue
        }
        Add-Log $m
        $ui.StatusTxt.Text = $m.Trim()
    }
    if ($sync.Busy -and -not $ui.Prog.IsIndeterminate) { $ui.Prog.Value = $sync.Progress }
})
$timer.Start()
#endregion

#region ---------- Eventos ----------
$ui.TitleBar.Add_MouseLeftButtonDown({ if ($_.ClickCount -eq 2) { $Window.WindowState = if ($Window.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' } } else { $Window.DragMove() } })
$ui.MinBtn.Add_Click({ $Window.WindowState = 'Minimized' })
$ui.MaxBtn.Add_Click({ $Window.WindowState = if ($Window.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' } })
$ui.CloseBtn.Add_Click({ $Window.Close() })
$ui.ApplyBtn.Add_Click({ Start-Worker 'apply' })
$ui.UndoBtn.Add_Click({ Start-Worker 'undo' })
$Script:DiagBtn.Add_Click({ Start-Diag })

$ui.SelRecBtn.Add_Click({
    $k = ($ui.Nav.Children | Where-Object { $_.IsChecked }).Tag
    $Tweaks | Where-Object { $_.Cat -eq $k } | ForEach-Object { $Checks[$_.Id].IsChecked = [bool]$_.Rec }
    Update-Count
})
$ui.SelNoneBtn.Add_Click({
    $k = ($ui.Nav.Children | Where-Object { $_.IsChecked }).Tag
    $Tweaks | Where-Object { $_.Cat -eq $k } | ForEach-Object { $Checks[$_.Id].IsChecked = $false }
    Update-Count
})
$ui.ExportBtn.Add_Click({
    $f = Join-Path ([Environment]::GetFolderPath('Desktop')) ("RunWindowsRun informe {0:yyyy-MM-dd HHmm}.txt" -f (Get-Date))
    $LogBox.Text | Out-File $f -Encoding UTF8
    $ui.StatusTxt.Text = "Informe guardado en el Escritorio: $(Split-Path $f -Leaf)"
})
$Window.Add_Closed({ $timer.Stop() })
#endregion

$Window.ShowDialog() | Out-Null
