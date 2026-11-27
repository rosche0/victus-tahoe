# Contributing

Open an issue for a reproducible hardware result or an implementation proposal. Use a short branch from main and open one pull request per change. Link the issue and record the tests that ran.

Run `pwsh -File Windows/Verifica-Sorgenti.ps1` to check the project on Windows without the target hardware. On macOS with Xcode or Command Line Tools, run `bash macOS/Compila.sh /tmp/prova-tahoe` to build the Intel probe. For hardware changes, record the OS build, device IDs, whether the machine started cold or resumed from sleep, and the relevant probe output.

Keep OEM firmware, Apple recovery and installer media, local EFI trees and raw hardware logs in the local work directory. Report failures with the smallest useful excerpt. Device vendor and product IDs are useful evidence. Remove device serials, account names, network names, MAC addresses and credentials from logs.

For the initial tracked video fixtures, the Windows tool encoded 12 frames from FFmpeg's `testsrc2=size=320x180:rate=30` generator. Update `fixtures/video/SHA256SUMS` with any deliberate replacement and report the resulting NVENC and NVDEC checks.

The repository owner will choose a source license before a public release.
