# Profilo di riferimento del Victus 8C2D F.20

Il [modello OpenCore](config-victus-8c2d-F20.plist) corrisponde al profilo
a otto core che è arrivato alla scelta della lingua sul Victus. Richiede
OpenCore 1.0.8 DEBUG. Per usare questa EFI, inserisci nella copia
locale i valori SMBIOS, UUID e ROM riservati alla macchina. Conserva
questi valori fuori dal repository. Verifica la copia con `ocvalidate`
della stessa versione di OpenCore. [Documentazione OpenCore](https://github.com/acidanthera/OpenCorePkg/tree/1.0.8/Docs)

Il profilo abilita `AppleXcpmExtraMsrs` dopo un Machine Check osservato
sul Victus e lascia il menu in attesa con `Timeout=0`. Usa questa copia
prima di applicare le impostazioni per input e grafica. [Prova di trackpad e Intel Metal](../docs/input-grafica.md)

Il [manifest](manifest.json) registra i file e le versioni della EFI
provata, dell'immagine Recovery firmata da Apple e di questo modello.
Scarica OpenCore, le estensioni e la Recovery dalle rispettive fonti.
Usa la copia locale della SanDisk per recuperare gli SSDT e gli altri
file di supporto della EFI di riferimento. [OpenCore 1.0.8](https://github.com/acidanthera/OpenCorePkg/releases/tag/1.0.8) · [macrecovery](https://github.com/acidanthera/OpenCorePkg/tree/1.0.8/Utilities/macrecovery)

La [mappa delle porte](UTBMap-Info.plist) è il file `Contents/Info.plist`
di `UTBMap.kext` per le porte USB di questo Victus. I due sorgenti ASL
in [ACPI](ACPI) contengono il collegamento del power management agli otto
oggetti CPU e lo spegnimento della RTX tramite il metodo firmware
`\\_SB.PC00.PEG1.PEGP._OFF` al primo avvio di Darwin. Compila questi due
sorgenti con `iasl -tc` prima di usarli come AML.

La patch GPIO nel modello corrisponde una volta a `GPI0._STA`. Le tre
patch di `RP02.PXSX`, `RP06.PXSX` e `RP10.PXSX` si applicano alla DSDT
da 678970 byte. La simulazione con ACPICA 20160930 ha verificato il
caricamento delle 27 tabelle e degli otto oggetti CPU. Usa un nuovo
rilievo delle tabelle prima di portare le patch su un altro BIOS.
[Sorgente ACPICA 20160930](https://github.com/acpica/acpica/blob/R09_30_16/source/components/parser/psloop.c)

## Esito del 29 novembre 2026

| Ambiente | Esito |
| --- | --- |
| Tahoe 26.7.3 sul Victus | OpenCore ha rilevato 8 core e 8 thread e ha applicato `XcpmExtraMsrs`. Il sistema installato ha mostrato la scelta della lingua. Restano da confermare il desktop e gli avvii successivi. |
| Recovery Apple 26.6.2 (25G83) | Firma RSA Apple e 92 blocchi verificati. La Recovery ha raggiunto l'interfaccia grafica nella VM locale con 8 vCPU. |
| Copia APFS del Samsung, Tahoe 26.7.3 (25G342) | SHA-256 della partizione verificato. Nella VM con 8 vCPU, la fase di migrazione ha richiesto il riavvio automatico entro un minuto. Il secondo avvio ha raggiunto la schermata di scelta del Paese. Le scritture della VM erano su un'immagine separata. |
| Profilo di prova con input e grafica | OpenCore ha iniettato le estensioni VoodooI2C, WhateverXe e AMFIAnchor sulla copia in QEMU. La copia ha raggiunto la scelta del Paese. Trackpad e Metal richiedono la prova sul Victus. |

La prova virtuale ha usato un firmware, un controller grafico e una
topologia virtuali. Lo stato del pannello interno, della tastiera e
del controller NVMe del Victus si verifica con la prova fisica.
[Procedura di avvio](../docs/avvio.md) · [Issue di avvio sul Victus](https://github.com/rosche0/victus-tahoe/issues/1)
