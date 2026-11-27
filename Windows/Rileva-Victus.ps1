[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$CartellaRisultati,

    [string]$FFmpeg
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$profile = Get-Content -LiteralPath (Join-Path $project 'profilo.json') -Raw | ConvertFrom-Json
$destination = [System.IO.Path]::GetFullPath($CartellaRisultati)
New-Item -ItemType Directory -Path $destination -Force | Out-Null

function Find-PciDevice {
    param($Devices, $Target)

    $id = "PCI\VEN_$($Target.vendor)&DEV_$($Target.device)&"
    $matching = @($Devices | Where-Object { $_.PNPDeviceID -like "$id*" })
    if ($matching.Count -ne 1) {
        throw "Atteso un dispositivo PCI $($Target.vendor):$($Target.device), trovati $($matching.Count)."
    }
    if ($Target.subsystemVendor) {
        $subsystem = "SUBSYS_$($Target.subsystemDevice)$($Target.subsystemVendor)&"
        if ($matching[0].PNPDeviceID -notlike "*$subsystem*") {
            throw "La GPU $($Target.nome) ha un sottosistema PCI diverso da quello previsto."
        }
    }
    return $matching[0]
}

$product = Get-CimInstance Win32_ComputerSystem
if ($product.SystemSKUNumber -ne $profile.sku) {
    throw "Questo profilo è per lo SKU $($profile.sku). SKU osservato: $($product.SystemSKUNumber)."
}
$cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
if ($cpu -notlike '*i5-12450H*') {
    throw "CPU inattesa per questo profilo: $cpu"
}
$displays = @(Get-CimInstance Win32_VideoController)
$nvidiaController = Find-PciDevice $displays $profile.gpuNvidia
$intelController = Find-PciDevice $displays $profile.gpuIntel
$network = @(Get-CimInstance Win32_NetworkAdapter -Filter 'PhysicalAdapter=True')
$wifi = Find-PciDevice $network $profile.wifi
$ethernet = Find-PciDevice $network $profile.ethernet
$radioId = "USB\VID_$($profile.bluetooth.vendor)&PID_$($profile.bluetooth.device)"
$bluetooth = @(Get-PnpDevice -Class Bluetooth -PresentOnly | Where-Object {
    $_.InstanceId -like "$radioId&*" -or $_.InstanceId -like "$radioId\*"
})
if ($bluetooth.Count -ne 1) {
    throw "Atteso un controller Bluetooth $radioId, trovati $($bluetooth.Count)."
}

$panels = @(Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorConnectionParams | Where-Object {
    $_.Active -and $_.InstanceName -like "DISPLAY\$($profile.pannello.modello)\*"
})
if ($panels.Count -ne 1) {
    throw "Il pannello $($profile.pannello.modello) deve essere attivo per determinarne il collegamento."
}
$panelInstance = $panels[0].InstanceName -replace '_\d+$', ''
$panelParent = (Get-PnpDeviceProperty -InstanceId $panelInstance -KeyName DEVPKEY_Device_Parent).Data
$panelControllers = @($displays | Where-Object PNPDeviceID -eq $panelParent)
if ($panelControllers.Count -ne 1) {
    throw 'Il controller del pannello non compare fra le GPU fisiche rilevate.'
}

$smiCommand = (Get-Command nvidia-smi -CommandType Application).Source
$smiData = & $smiCommand -q -x
if ($LASTEXITCODE -ne 0) {
    throw "nvidia-smi è terminato con codice $LASTEXITCODE."
}
[xml]$smiXml = $smiData -join [Environment]::NewLine
$smiId = "$($profile.gpuNvidia.device)$($profile.gpuNvidia.vendor)"
$smiSubsystem = "$($profile.gpuNvidia.subsystemDevice)$($profile.gpuNvidia.subsystemVendor)"
$smiGpus = @($smiXml.nvidia_smi_log.gpu)
$nvidiaInfo = @($smiGpus | Where-Object {
    ($_.pci.pci_device_id -replace '^0x', '') -eq $smiId -and
    ($_.pci.pci_sub_system_id -replace '^0x', '') -eq $smiSubsystem
})
if ($nvidiaInfo.Count -ne 1) {
    throw "nvidia-smi non ha identificato in modo univoco la RTX $smiId."
}
$gpu = $nvidiaInfo[0]
$report = [ordered]@{
    raccoltoUtc = (Get-Date).ToUniversalTime().ToString('o')
    sistema = (Get-CimInstance Win32_OperatingSystem).Caption
    modello = $product.Model
    sku = $product.SystemSKUNumber
    cpu = $cpu
    rtx = [ordered]@{
        nome = $gpu.product_name
        id = $nvidiaController.PNPDeviceID.Split('\')[1]
        architettura = $gpu.product_architecture
        driver = $smiXml.nvidia_smi_log.driver_version
        busPci = $gpu.pci.pci_bus_id
        vram = $gpu.fb_memory_usage.total
        bar1 = $gpu.bar1_memory_usage.total
        displayAttivo = $gpu.display_active
    }
    intel = [ordered]@{
        nome = $intelController.Name
        id = $intelController.PNPDeviceID.Split('\')[1]
        driver = $intelController.DriverVersion
    }
    pannello = [ordered]@{
        modello = $profile.pannello.modello
        controller = $panelControllers[0].Name
        idController = $panelParent.Split('\')[1]
    }
    wifi = [ordered]@{
        nome = $wifi.Name
        id = $wifi.PNPDeviceID.Split('\')[1]
        connesso = $wifi.NetConnectionStatus -eq 2
    }
    bluetooth = [ordered]@{
        nome = $bluetooth[0].FriendlyName
        id = $bluetooth[0].InstanceId.Split('\')[1]
        statoDispositivo = $bluetooth[0].Status
    }
    ethernet = [ordered]@{
        nome = $ethernet.Name
        id = $ethernet.PNPDeviceID.Split('\')[1]
        connesso = $ethernet.NetConnectionStatus -eq 2
    }
    video = @()
}

if ($FFmpeg) {
    $ffmpegPath = (Resolve-Path -LiteralPath $FFmpeg).Path
    if ($smiGpus.Count -ne 1) {
        throw 'La prova video seleziona la GPU NVIDIA 0 e richiede una sola NVIDIA rilevata.'
    }
    $clips = Join-Path $destination 'clip'
    New-Item -ItemType Directory -Path $clips -Force | Out-Null
    $codecTags = [ordered]@{ h264 = 'avc1'; hevc = 'hvc1'; av1 = 'av01' }
    foreach ($codec in $codecTags.Keys) {
        $file = Join-Path $clips "$codec.mp4"
        $encoder = $codec + '_nvenc'
        $decoder = $codec + '_cuvid'
        & $ffmpegPath -loglevel error -nostdin -y -f lavfi -i 'testsrc2=size=320x180:rate=30' -frames:v 12 -an -pix_fmt yuv420p -bf 0 -c:v $encoder -gpu 0 -tag:v $codecTags[$codec] $file
        $encodeExit = $LASTEXITCODE
        $decodeExit = $null
        $frames = 0
        if ($encodeExit -eq 0) {
            $progress = & $ffmpegPath -loglevel error -nostdin -progress pipe:1 -hwaccel cuda -hwaccel_device 0 -hwaccel_output_format cuda -c:v $decoder -i $file -vf 'hwdownload,format=nv12' -an -f null -
            $decodeExit = $LASTEXITCODE
            $lastFrame = $progress | Where-Object { $_ -match '^frame=\d+$' } | Select-Object -Last 1
            if ($lastFrame) {
                $frames = [int]($lastFrame -replace '^frame=', '')
            }
        }
        $report.video += [ordered]@{
            codec = $codec
            nvenc = $encodeExit -eq 0
            nvdec = ($decodeExit -eq 0 -and $frames -eq 12)
            fotogrammiDecodificati = $frames
            encodeExit = $encodeExit
            decodeExit = $decodeExit
        }
    }
}

$reportPath = Join-Path $destination 'risultati-windows.json'
$report | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $reportPath -Encoding UTF8
Write-Output $reportPath
if ($FFmpeg -and @($report.video | Where-Object { -not $_.nvenc -or -not $_.nvdec }).Count) {
    throw 'Una o più prove NVENC/NVDEC hanno fallito. Vedi risultati-windows.json.'
}
