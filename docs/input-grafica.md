# Prova di trackpad e Intel Metal

Il profilo è destinato all'HP Victus 15-fa1xxx con scheda 8C2D, BIOS F.20, i5-12450H e Tahoe 26.7.3 (25G342). La GPU Intel UHD `8086:46A3` pilota il pannello eDP BOE094D a 1920 × 1080. Il profilo di riferimento ha raggiunto la scelta della lingua con otto core. La variante con le estensioni ha raggiunto la scelta del Paese in QEMU. Il trackpad, l'accelerazione Intel, la fluidità e la luminosità vanno verificati sul pannello fisico. [Profilo OpenCore](../boot/README.md)

## Trackpad ELAN0788

Il touchpad appare sulla DSDT come `\_SB.PC00.I2C0.TPD0`, con compatibilità `PNP0C50`. Il suo controller PCI è `8086:51E8`. Dalla copia locale del profilo di riferimento, abilita nell'ordine le voci di `Kernel > Add` già presenti per VoodooI2C 2.9.1.

1. `VoodooI2C.kext/Contents/PlugIns/VoodooGPIO.kext`
2. `VoodooI2C.kext/Contents/PlugIns/VoodooInput.kext`
3. `VoodooI2C.kext/Contents/PlugIns/VoodooI2CServices.kext`
4. `VoodooI2C.kext`
5. `VoodooI2CHID.kext`

In `DeviceProperties > Add > PciRoot(0x0)/Pci(0x15,0x0)` aggiungi `force-polling` di tipo Data con valore esadecimale `01000000`. L'opzione si applica al controller I²C del trackpad. Verifica la copia con `ocvalidate` 1.0.8 e conservala per poter provare l'input separatamente. [Installazione VoodooI2C](https://github.com/VoodooI2C/VoodooI2C/blob/master/Documentation/Installation.md)

## Intel Metal

Lavora su una copia del profilo con trackpad. Salva la EFI che è arrivata alla scelta della lingua su un altro supporto. Scarica le versioni usate nella prova e confronta gli SHA-256 con la tabella.

| Risorsa | SHA-256 |
| --- | --- |
| [WhateverXe 0.8.6 Release](https://github.com/b00t0x/WhateverXe/releases/tag/0.8.6) | `81a1adff562bd7928cbfa6501a3ca625285474421b36ef2051fee56c63a80457` |
| [AMFIAnchor 0.1.2 Release](https://github.com/b00t0x/AMFIAnchor/releases/tag/0.1.2) | `7c4f416bf97e599cf9fe85347ad55a3c454e0eb9944a439a1b04ad16e8beb8bd` |
| [WhateverXe-Graphics-0.4.5.pkg](https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.5) | `f6ec2bdcc4d826d9b5be4858da5f4c1b79cc5872ee93ab0ba9abfc3609e9aa37` |

1. Copia `AMFIAnchor.kext`, `AMFIAnchorInjector.kext` dal tag `0.1.2` e `WhateverXe.kext` in `EFI/OC/Kexts`. Aggiungi le tre voci a `Kernel > Add` in quest'ordine, dopo Lilu 1.7.2, con `Arch=x86_64`, `MinKernel=25.0.0` e `MaxKernel=25.99.99`. Le tre voci usano `PlistPath=Contents/Info.plist`. Gli eseguibili sono `Contents/MacOS/AMFIAnchor` e `Contents/MacOS/WhateverXe`. L'injector ha il solo plist. [Istruzioni WhateverXe](https://github.com/b00t0x/WhateverXe/tree/0.8.6) · [Injector al tag 0.1.2](https://github.com/b00t0x/AMFIAnchor/tree/0.1.2/Injectors)
2. In `NVRAM > Add > 7C436110-AB2A-4BBB-A880-FE41995C9F82` aggiungi `-allow3d -disablegfxfirmware` a `boot-args` e imposta `csr-active-config` come Data `03080000`. Mantieni `boot-args` e `csr-active-config` tra le chiavi `NVRAM > Delete` dello stesso GUID per sostituire i valori al boot. Questo profilo usa SIP `0x803` e AMFI con la CA dei driver. L'installer inserisce i driver in `/Library` e ricrea AuxKC. [Requisiti e firma del pacchetto](https://github.com/b00t0x/WhateverXe-Graphics/blob/v0.4.5/README.md)
3. Imposta `UEFI > Output > Resolution` su `1280x720` con `ForceResolution=false` per chiedere temporaneamente una modalità più leggera durante la prima configurazione. Salva come `config-prima-configurazione.plist`. Salva anche una copia `config-metal.plist` con `Resolution=Max`. Verifica entrambe con `ocvalidate` 1.0.8. Sul Victus la RTX rimane disabilitata tramite la tabella ACPI del profilo di riferimento.
4. Crea `GRAFICA-VICTUS` nella radice della USB e copia i due plist, il pacchetto verificato e [Prova-Metal.command](../macOS/Prova-Metal.command). Da quella cartella genera `SHA256SUMS` con il comando qui sotto. Copia `config-prima-configurazione.plist` in `EFI/OC/config.plist` sulla USB di prova. Avvia `MACOS-TAHOE` e completa la configurazione fino al desktop.

   ```bash
   shasum -a 256 config-prima-configurazione.plist config-metal.plist \
     WhateverXe-Graphics-0.4.5.pkg Prova-Metal.command > SHA256SUMS
   ```

5. Dal Terminale di Tahoe esegui il comando qui sotto. Lo script verifica modello, build, checksum e il caricamento del certificato, poi installa il pacchetto e imposta la variante `Max`. Dopo il riavvio ripeti il comando per leggere la GPU, il supporto Metal, i core visibili e i dispositivi I²C. Prova movimento, clic e scorrimento del trackpad. [Installazione del pacchetto sulla versione avviata](https://github.com/b00t0x/WhateverXe-Graphics/blob/v0.4.5/README.md#install)

   ```bash
   /bin/bash /Volumes/TAHOEUSB/GRAFICA-VICTUS/Prova-Metal.command
   ```

Se il profilo di prova si blocca all'avvio, usa la copia di `EFI/OC/config.plist` del profilo precedente. Se il pacchetto è già stato installato, segui la procedura di rimozione del fornitore sul sistema avviato. Registra versione, esito del pannello e dei gesti e il risultato della [sonda Metal](../macOS/Esegui.sh) prima di dichiarare il supporto hardware. [Rimozione di WhateverXe Graphics](https://github.com/b00t0x/WhateverXe-Graphics/blob/v0.4.5/README.md#uninstall)
