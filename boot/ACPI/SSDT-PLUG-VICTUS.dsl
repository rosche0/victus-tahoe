// HP Victus board 8C2D, enabled ACPI processor IDs from its MADT.
// Legacy processor aliases are exposed only to Darwin.
DefinitionBlock ("", "SSDT", 2, "VICTUS", "CPU8", 0x00000001)
{
    Scope (\_SB)
    {
        Processor (C000, 0x00, 0x00000510, 0x06)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, 0x00)

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }
                Return (Zero)
            }

            Method (_DSM, 4, NotSerialized)
            {
                If (Arg2 == Zero)
                {
                    Return (Buffer (One) { 0x03 })
                }
                Return (Package (0x02) { "plugin-type", One })
            }
        }

        Processor (C001, 0x01, 0x00000510, 0x06)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, 0x01)

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }
                Return (Zero)
            }
        }

        Processor (C002, 0x02, 0x00000510, 0x06)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, 0x02)

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }
                Return (Zero)
            }
        }

        Processor (C003, 0x03, 0x00000510, 0x06)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, 0x03)

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }
                Return (Zero)
            }
        }

        Processor (C004, 0x04, 0x00000510, 0x06)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, 0x04)

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }
                Return (Zero)
            }
        }

        Processor (C005, 0x05, 0x00000510, 0x06)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, 0x05)

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }
                Return (Zero)
            }
        }

        Processor (C006, 0x06, 0x00000510, 0x06)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, 0x06)

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }
                Return (Zero)
            }
        }

        Processor (C007, 0x07, 0x00000510, 0x06)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, 0x07)

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (0x0F)
                }
                Return (Zero)
            }
        }

    }
}
