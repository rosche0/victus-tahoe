# Avvio di Tahoe sul Victus

## Avviare la copia già presente sul Samsung

Il volume `MACOS-TAHOE` contiene Tahoe 26.7.3 (25G342). La SanDisk `TAHOEUSB` usa il profilo Victus a otto core con le correzioni ACPI di GPIO e dei tre scope PXSX. Il 29 novembre una copia del volume, avviata in VM, ha completato la migrazione e raggiunto la scelta del Paese dopo un riavvio automatico. Il prossimo avvio sul Victus deve confermare l'arrivo alla configurazione iniziale sul pannello interno. [Profilo e risultati](../boot/README.md)

1. Lascia inserita la SanDisk. Accendi il Victus, premi **Esc**, poi **F9**, e seleziona la voce **UEFI** della SanDisk. Nel menu OpenCore scegli **MACOS-TAHOE**. [Menu di avvio HP](https://support.hp.com/in-en/document/ish_6930187-6931079-16)
2. Se le scritte si fermano, attendi 10 minuti. Se compare un messaggio `panic(`, fotografa le prime righe del messaggio. Se lo schermo resta fisso, fotografa le ultime righe visibili e annota l'ora per ritrovare il log del tentativo sulla chiavetta.
3. Al desktop, apri `PASSAGGIO-VICTUS-CHATGPT.txt` sul volume `TAHOEUSB`. Registra la versione e i core riconosciuti con `sw_vers` e `sysctl hw.physicalcpu hw.logicalcpu hw.activecpu`.

## Installazione pulita sulla partizione dedicata

La SanDisk `TAHOEUSB` usa OpenCore 1.0.8 e la Recovery Apple 26.6.2 (25G83). La firma Apple e i 92 blocchi della Recovery sono stati verificati dopo un nuovo download. La versione obiettivo a installazione avvenuta è Tahoe 26.7.3.

1. Collega il cavo Ethernet e lascia inserita la SanDisk. Al riavvio premi **Esc**, poi **F9**, e scegli la voce **UEFI** della SanDisk. In OpenCore seleziona **TAHOEUSB** per la Recovery esterna. [Menu di avvio HP](https://support.hp.com/in-en/document/ish_6930187-6931079-16)
2. Dopo aver salvato i dati di macOS, apri **Utility Disco → Vista → Mostra tutti i dispositivi**. Espandi il Samsung NVMe e seleziona il gruppo **MACOS-TAHOE** nel contenitore APFS dedicato da circa 73 GB. Inizializza quel gruppo in **APFS** con lo stesso nome. Se la finestra indica il disco Samsung intero o un volume Windows, torna indietro. [Utility Disco Apple](https://support.apple.com/guide/mac-help/use-macos-recovery-on-an-intel-based-mac-mchl338cf9a8/mac)
3. Chiudi Utility Disco, scegli **Reinstalla macOS Tahoe** e seleziona **MACOS-TAHOE** come destinazione. Recovery scarica i file da Apple usando una connessione con DHCP. [Installazione da macOS Recovery](https://support.apple.com/en-us/102655)
4. Ai riavvii richiama OpenCore da **F9** con la chiavetta inserita. Seleziona l'entry **macOS Installer** sul Samsung durante l'installazione. Quando l'installazione è terminata, avvia **MACOS-TAHOE** e annota il risultato di `sw_vers`.
