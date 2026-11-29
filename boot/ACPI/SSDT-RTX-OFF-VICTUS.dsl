// HP Victus 8C2D. The firmware's PEG1 endpoint is the discrete NVIDIA GPU.
DefinitionBlock ("", "SSDT", 2, "VICTUS", "RTXOFF", 0x00000001)
{
    External (\_SB.PC00.PEG1.PEGP._OFF, MethodObj)

    Scope (\_SB)
    {
        Device (VDGO)
        {
            Name (_HID, "VIC0001")

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }
                Return (Zero)
            }

            Method (_INI, 0, Serialized)
            {
                If (_OSI ("Darwin") && CondRefOf (\_SB.PC00.PEG1.PEGP._OFF))
                {
                    \_SB.PC00.PEG1.PEGP._OFF ()
                }
            }
        }
    }
}
