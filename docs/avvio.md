# Avvio di Tahoe sul Victus

## Avviare la copia già presente sul Samsung

Il volume `MACOS-TAHOE` contiene Tahoe 26.7.3 (25G342). Il 29 novembre il profilo a otto core ha raggiunto la scelta della lingua sul Victus. Il profilo include `AppleXcpmExtraMsrs` e attende una scelta esplicita nel menu OpenCore. Il desktop e i successivi avvii restano da verificare. [Profilo e risultati](../boot/README.md)

Il portatile di prova è configurato con **USB Flash Drive/USB Hard Disk** davanti a **OS Boot Manager** nel BIOS. OpenCore è al primo posto nell'ordine firmware e il menu OpenCore ha **MACOS-TAHOE** come scelta predefinita. [Ordine di avvio HP](https://support.hp.com/it-it/document/ish_3936052-3910512-16)

1. Riavvia con la SanDisk inserita. Nel menu OpenCore seleziona **MACOS-TAHOE** e premi **Invio**. Lascia collegata la chiavetta durante i riavvii di macOS. Se il portatile torna a Windows, usa **Esc → F9 → UEFI SanDisk** per rientrare nel menu. [Menu di avvio HP](https://support.hp.com/in-en/document/ish_6930187-6931079-16)
2. Se le scritte si fermano, attendi 10 minuti. Se compare un messaggio `panic(`, fotografa le prime righe del messaggio. Se lo schermo resta fisso, fotografa le ultime righe visibili e annota l'ora per ritrovare il log del tentativo sulla chiavetta.
3. Completa la scelta della lingua e del Paese. Al desktop verifica la versione e i core con `sw_vers` e `sysctl hw.physicalcpu hw.logicalcpu hw.activecpu`. Se usi il profilo di prova per il trackpad e Metal, segui la procedura per installare e controllare il pacchetto grafico. [Prova di trackpad e Intel Metal](input-grafica.md)

## Installazione pulita sulla partizione dedicata

La SanDisk `TAHOEUSB` usa OpenCore 1.0.8 e la Recovery Apple 26.6.2 (25G83). La firma Apple e i 92 blocchi della Recovery sono stati verificati dopo un nuovo download. La versione obiettivo a installazione avvenuta è Tahoe 26.7.3.

1. Collega il cavo Ethernet e lascia inserita la SanDisk. Al riavvio premi **Esc**, poi **F9**, e scegli la voce **UEFI** della SanDisk. In OpenCore seleziona **TAHOEUSB** per la Recovery esterna. [Menu di avvio HP](https://support.hp.com/in-en/document/ish_6930187-6931079-16)
2. Dopo aver salvato i dati di macOS, apri **Utility Disco → Vista → Mostra tutti i dispositivi**. Espandi il Samsung NVMe e seleziona il gruppo **MACOS-TAHOE** nel contenitore APFS dedicato da circa 73 GB. Inizializza quel gruppo in **APFS** con lo stesso nome. Se la finestra indica il disco Samsung intero o un volume Windows, torna indietro. [Utility Disco Apple](https://support.apple.com/guide/mac-help/use-macos-recovery-on-an-intel-based-mac-mchl338cf9a8/mac)
3. Chiudi Utility Disco, scegli **Reinstalla macOS Tahoe** e seleziona **MACOS-TAHOE** come destinazione. Recovery scarica i file da Apple usando una connessione con DHCP. [Installazione da macOS Recovery](https://support.apple.com/en-us/102655)
4. Ai riavvii richiama OpenCore da **F9** con la chiavetta inserita. Seleziona l'entry **macOS Installer** sul Samsung durante l'installazione. Quando l'installazione è terminata, avvia **MACOS-TAHOE** e annota il risultato di `sw_vers`.
