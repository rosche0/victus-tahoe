# HP Victus su macOS Tahoe

Il progetto nasce per l'HP Victus 15-fa1xxx con i5-12450H. Tahoe 26.7.3 è installato su una partizione dedicata e ha raggiunto la scelta della lingua sul portatile con otto core. Tahoe è l'ultima serie per Intel. Golden Gate 27 richiede Apple silicon. [Procedura di avvio](avvio.md) · [Versioni Apple](https://support.apple.com/en-us/100100) · [Compatibilità macOS 27](https://support.apple.com/en-us/127455)

La RTX 4050 Laptop `10DE:28A1` ha completato la codifica e decodifica H.264, HEVC e AV1 su Windows. Il pannello interno BOE094D è collegato alla Intel UHD `8086:46A3`. Il Wi-Fi MediaTek `14C3:7961` era connesso e il controller Bluetooth `13D3:3567` è stato riconosciuto. Queste misure sono il riferimento per confrontare Tahoe.

Il profilo di prova abilita il trackpad ELAN0788 e prepara un tentativo di accelerazione del pannello con la GPU Intel. La prova sul Victus deve confermare entrambi. [Prova di trackpad e Intel Metal](input-grafica.md)

Su Windows, con PowerShell 7, eseguire `pwsh -File Windows/Rileva-Victus.ps1 -CartellaRisultati risultati`. Passare `-FFmpeg` con un eseguibile dotato di NVENC e CUVID per ripetere la prova dei codec.

Una volta avviato Tahoe con i Command Line Tools Apple disponibili, eseguire `bash macOS/Esegui.sh`. La sonda legge gli ID dei componenti, esegue un piccolo calcolo sulle GPU Metal individuate e seleziona esplicitamente la RTX in VideoToolbox. Per il Wi-Fi verifica il collegamento dell'interfaccia al dispositivo PCI. Per Bluetooth rileva la presenza del modulo USB e del controller di sistema.

Per validare il portatile servono l'avvio ripetibile, il pannello interno e HDMI, Wi-Fi a 2,4 e 5 GHz, abbinamento Bluetooth, audio e microfono, tastiera e touchpad, webcam, porte USB, batteria e ripresa dalla sospensione. I risultati fisici vengono registrati nelle issue con build e condizioni di prova.
