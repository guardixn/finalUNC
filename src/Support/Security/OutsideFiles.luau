local Platform = require("@finalUNC/Support/Client/Platform")
local Types = require("@finalUNC/Types")

export type KnownFile = {
    Folder: string,
    Name: string,
    Length: number,
    Ending: string,
}

export type System = {
    Files: { KnownFile },
    Entries: { string },
    Marks: { string },
    Samples: { string },
}

local OutsideFiles = {}

local Windows: System = {
    Files = {
        {
            Folder = "C:/Windows/",
            Name = "win.ini",
            Length = 3,
            Ending = ".ini",
        },
    },
    Entries = { "win.ini", "system32" },
    Marks = { "for 16%-bit app support", "%[fonts%]" },
    Samples = { "; for 16-bit app support\r\n[fonts]\r\n" },
}

local Mac: System = {
    Files = {
        {
            Folder = "/System/Library/CoreServices/",
            Name = "SystemVersion.plist",
            Length = 13,
            Ending = ".plist",
        },
        {
            Folder = "/etc/",
            Name = "hosts",
            Length = 5,
            Ending = "",
        },
    },
    Entries = { "systemversion.plist", "hosts" },
    Marks = { "<key>productversion</key>", "127%.0%.0%.1%s+localhost" },
    Samples = {
        '<?xml version="1.0" encoding="UTF-8"?>\n<key>ProductVersion</key>\n',
        "##\n# Host Database\n#\n127.0.0.1\tlocalhost\n",
    },
}

OutsideFiles.Windows, OutsideFiles.Mac = Windows, Mac

function OutsideFiles.Need(Test: Types.Test): System
    local Name: string? = Platform.Read()

    if Name == "OSX" then
        return Mac
    elseif not Name then
        Test:Note("finalUNC cannot see the system of this device. These paths exist only on Windows")
    elseif Name ~= "Windows" and Name ~= "UWP" then
        Test:Skip("this check uses paths that exist only on Windows")
    end

    return Windows
end

function OutsideFiles.NeedWindows(Test: Types.Test, MacReason: string): ()
    if OutsideFiles.Need(Test) == Mac then
        Test:Skip(MacReason)
    end
end

function OutsideFiles.IsText(System: System, Value: unknown): boolean
    if type(Value) ~= "string" then
        return false
    end

    local Text: string = string.lower(Value)

    for _, v: string in System.Marks do
        if string.find(Text, v) then
            return true
        end
    end

    return false
end

function OutsideFiles.Missing(Test: Types.Test, File: KnownFile, Length: number): string
    return `{File.Folder}{Test:Random(Length)}{File.Ending}`
end

function OutsideFiles.NoteRefusal(Test: Types.Test, System: System): ()
    if System == Mac then
        Test:Note(
            "finalUNC cannot see if its known files exist on this system. So this result proves only that these calls were refused"
        )
    end
end

return OutsideFiles
