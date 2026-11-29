# Victus Tahoe

[Versione italiana](docs/italiano.md)

Hardware validation and driver bring-up for an Intel HP Victus 15 running macOS Tahoe. The installed Tahoe 26.7.3 system has reached language selection on the laptop with all eight cores enabled. The project records Windows reference behavior, provides a model-specific OpenCore profile, and probes the same components from macOS. [Boot procedure in Italian](docs/avvio.md) · [Trackpad and Intel graphics trial](docs/input-grafica.md)

## Reference machine

| Component | Identifier | Windows reference |
| --- | --- | --- |
| HP Victus 15-fa1xxx | A18TTEA#ABZ, Core i5-12450H | Hardware profile collected on the target machine |
| GeForce RTX 4050 Laptop | PCI `10DE:28A1`, HP `103C:8C2D` | H.264, HEVC and AV1 encode and decode through NVENC and NVDEC |
| Intel UHD Graphics | PCI `8086:46A3` | Drives the internal BOE094D panel |
| MediaTek MT7921 Wi-Fi | PCI `14C3:7961` | Connected |
| MediaTek MT7921 Bluetooth | USB `13D3:3567` | Controller detected |
| Realtek Gigabit Ethernet | PCI `10EC:8168` | Adapter detected |

The target release is **Tahoe 26.7.3** on x86-64. Tahoe is the last major macOS release for Intel. [Apple security releases](https://support.apple.com/en-us/100100) · [Apple’s Intel support timeline](https://developer.apple.com/videos/play/wwdc2026/102/)

The ELAN0788 trackpad and Intel UHD 46A3 graphics have a trial profile for Tahoe. Metal, VideoToolbox, Wi-Fi, Bluetooth, and suspend/resume on this laptop are pending physical validation. RTX acceleration and the path from the RTX renderer to the Intel panel are development milestones.

## Run the checks

On Windows with PowerShell 7, run the source checks on any machine or the survey on the reference Victus:

```powershell
pwsh -File Windows/Verifica-Sorgenti.ps1
pwsh -File Windows/Rileva-Victus.ps1 -CartellaRisultati risultati
```

Pass `-FFmpeg` with a path to FFmpeg supporting NVENC and CUVID to repeat the three codec tests. Their input is a synthetic 320 × 180 pattern at 30 fps, with 12 frames for each codec. The tracked sample clips are checked against SHA-256 sums.

On a Tahoe x86-64 installation with an Apple toolchain, run:

```bash
bash macOS/Esegui.sh
```

The probe matches PCI and USB devices through IOKit. It verifies a compute result on a matching Metal device, requests hardware VideoToolbox sessions on the RTX, and looks for a Wi-Fi interface linked to the MediaTek PCI device. It reports the Bluetooth controller; pairing and reconnect need a physical test. [Metal device API](https://developer.apple.com/documentation/metal/mtlcopyalldevices%28%29/) · [VideoToolbox decoder selection](https://developer.apple.com/documentation/videotoolbox/decompression-properties)

GitHub Actions runs the source checks on Windows, then builds and starts the argument-handling path of the Intel probe on a Tahoe runner. Record results from the Victus itself in a hardware test issue. [Contributing](CONTRIBUTING.md)

## Development

The project tracks physical boot, bare PCI bring-up, graphics and video integration, and separate Wi-Fi and Bluetooth validation in GitHub Issues. The driver work is independent of NullMoth and uses Apple platform APIs and NVIDIA hardware documentation. [NVIDIA hardware interface documentation](https://github.com/NVIDIA/open-gpu-doc)
