# Avvio di Tahoe sul Victus

## Avviare la copia già presente sul Samsung

Il volume `MACOS-TAHOE` contiene Tahoe 26.7.3 (25G342). La SanDisk `TAHOEUSB` contiene il profilo OpenCore con tutti gli otto core abilitati. Il 28 novembre 2026 è stata corretta la patch ACPI del controller GPIO. Il prossimo avvio sul Victus deve confermare l'arrivo alla configurazione iniziale o al desktop.

1. Lascia inserita la SanDisk. Accendi il Victus, premi **Esc**, poi **F9**, e seleziona la voce **UEFI** della SanDisk. Nel menu OpenCore scegli **MACOS-TAHOE**. [Menu di avvio HP](https://support.hp.com/in-en/document/ish_6930187-6931079-16)
2. Se le scritte si fermano, attendi 10 minuti. Se compare un messaggio `panic(`, fotografa le prime righe del messaggio. Se lo schermo resta fisso, fotografa le ultime righe visibili e annota l'ora per ritrovare il log del tentativo sulla chiavetta.
3. Al desktop, apri `PASSAGGIO-VICTUS-CHATGPT.txt` sul volume `TAHOEUSB`. Registra la versione e i core riconosciuti con `sw_vers` e `sysctl hw.physicalcpu hw.logicalcpu hw.activecpu`.

## Prima installazione su una partizione vuota

La chiavetta `TAHOEUSB` usa OpenCore 1.0.8 e la Recovery Apple 26.6.2 (25G83). La versione obiettivo a installazione avvenuta è Tahoe 26.7.3. I file della chiavetta e la configurazione sono stati verificati da Windows. La prova fisica parte dal menu UEFI.

1. Collega il cavo Ethernet e lascia inserita la SanDisk. Al riavvio premi **Esc**, poi **F9**, e scegli la voce **UEFI** della SanDisk. In OpenCore seleziona **macOS Base System** o la voce **Recovery** esterna. [Menu di avvio HP](https://support.hp.com/in-en/document/ish_6930187-6931079-16)
2. In Recovery apri **Utility Disco → Vista → Mostra tutti i dispositivi**. Espandi il Samsung NVMe e seleziona la partizione figlia **MACOS-TAHOE**. Nella finestra **Inizializza**, verifica che l'elemento selezionato sia **MACOS-TAHOE** e usa **APFS**. Se la voce o il formato non compaiono, torna indietro e registra una schermata di Utility Disco. [Utility Disco Apple](https://support.apple.com/guide/mac-help/use-macos-recovery-on-an-intel-based-mac-mchl338cf9a8/mac)
3. Chiudi Utility Disco, scegli **Reinstalla macOS Tahoe** e seleziona **MACOS-TAHOE** come destinazione. Recovery scarica i file da Apple usando una connessione con DHCP. [Installazione da macOS Recovery](https://support.apple.com/en-us/102655)
4. Ai riavvii richiama OpenCore da **F9** con la chiavetta inserita. Seleziona l'entry **macOS Installer** sul Samsung durante l'installazione. Quando l'installazione è terminata, avvia **MACOS-TAHOE** e annota il risultato di `sw_vers`.
