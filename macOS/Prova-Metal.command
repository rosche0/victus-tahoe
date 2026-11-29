#!/bin/bash
set -euo pipefail
export LC_ALL=C

cd -- "$(dirname -- "$0")"
kit=$PWD
active="$kit/../EFI/OC/config.plist"
setup="$kit/config-prima-configurazione.plist"
graphics="$kit/config-metal.plist"
package="$kit/WhateverXe-Graphics-0.4.5.pkg"

checksum() {
    /usr/bin/shasum -a 256 "$1" | /usr/bin/awk '{print $1}'
}

if [[ "$(/usr/bin/uname -m)" != x86_64 || "$(/usr/bin/sw_vers -buildVersion)" != 25G342 ]]; then
    echo "Apri questo comando nel Tahoe 26.7.3 installato sul Victus."
    exit 1
fi

cpu=$(/usr/sbin/sysctl -n machdep.cpu.brand_string)
devices=$(/usr/sbin/ioreg -r -c IOPCIDevice -d 1 -l -w 0)
if [[ "$cpu" != *i5-12450H* || "$devices" != *'"device-id" = <a3460000>'* ]]; then
    echo "La grafica Intel 46A3 del Victus non è stata rilevata."
    exit 1
fi

/usr/bin/shasum -a 256 -c SHA256SUMS
current=$(checksum "$active")
if [[ "$current" == "$(checksum "$graphics")" ]]; then
    echo
    /usr/bin/sw_vers
    /usr/sbin/sysctl hw.physicalcpu hw.logicalcpu
    /usr/sbin/system_profiler SPDisplaysDataType
    /usr/sbin/ioreg -r -c VoodooI2CDeviceNub -d 1
    exit 0
fi
if [[ "$current" != "$(checksum "$setup")" ]]; then
    echo "Avvia la SanDisk con il profilo di prova Metal prima di installare."
    exit 1
fi

anchor=$(/usr/sbin/ioreg -r -c AMFIAnchor -d 1 -l)
if ! /usr/bin/grep -Eq '"InstallStatus" = 1[[:space:]]*$' <<< "$anchor" ||
   [[ "$anchor" != *'"LoadedAnchors"'* ]]; then
    echo "Il certificato del driver non è stato caricato. Conserva questa schermata."
    exit 1
fi

echo "Inserisci la password dell'account amministratore macOS se richiesta."
/usr/bin/sudo /usr/sbin/installer -pkg "$package" -target /
/usr/sbin/pkgutil --pkg-info org.b00t0x.WhateverXe.Tahoe

if [[ "$(checksum "$active")" != "$current" ]]; then
    echo "La configurazione è cambiata durante l'installazione."
    exit 1
fi
temporary=$(/usr/bin/mktemp "$kit/../EFI/OC/config-metal.XXXXXX")
trap '/bin/rm -f -- "$temporary"' EXIT
/bin/cp -- "$graphics" "$temporary"
if [[ "$(checksum "$temporary")" != "$(checksum "$graphics")" ]]; then
    echo "Verifica della copia sulla SanDisk fallita."
    exit 1
fi
/bin/mv -f -- "$temporary" "$active"
echo "Installazione completata. Riavvia, scegli MACOS-TAHOE e apri di nuovo questo comando per vedere Metal e il trackpad."
