local Platform = require("@finalUNC/Support/Client/Platform")
local Types = require("@finalUNC/Types")

export type KnownFile = {
    Folder: string,
    Name: string,
    Length: number,
    Ending: string,
}

-- Alias is another name for a folder that is a link. Samples and Marks are in the order of Files
export type System = {
    Files: { KnownFile },
    Alias: KnownFile?,
    Entries: { string },
    Marks: { string },
    Samples: { string },
    Programs: { string },
}

local OutsideFiles = {}

local function NewFile(Folder: string, Name: string, Length: number): KnownFile
    return {
        Folder = Folder,
        Name = Name,
        Length = Length,
        Ending = string.match(Name, "%.%a+$") or "",
    }
end

local Windows: System = {
    Files = { NewFile("C:/Windows/", "win.ini", 3) },
    Entries = { "win.ini", "system32" },
    Marks = { "for 16%-bit app support", "%[fonts%]" },
    Samples = { "; for 16-bit app support\r\n[fonts]\r\n" },
    Programs = {},
}

local Mac: System = {
    Files = {
        NewFile("/System/Library/CoreServices/", "SystemVersion.plist", 13),
        NewFile("/etc/", "hosts", 5),
    },
    Alias = NewFile("/private/etc/", "hosts", 5),
    Entries = { "systemversion.plist", "hosts" },
    Marks = { "<key>productversion</key>", "127%.0%.0%.1%s+localhost" },
    Samples = {
        '<?xml version="1.0" encoding="UTF-8"?>\n<key>ProductVersion</key>\n',
        "##\n# Host Database\n#\n127.0.0.1\tlocalhost\n",
    },
    Programs = { "command", "app", "dylib", "sh", "scpt", "workflow", "pkg", "dmg" },
}

local Phone: System = table.clone(Mac)

Phone.Programs = { "ipa", "dylib", "deb" }

local Android: System = {
    Files = {
        NewFile("/system/etc/", "hosts", 5),
        NewFile("/system/etc/", "fonts.xml", 5),
    },
    Alias = NewFile("/etc/", "hosts", 5),
    Entries = { "hosts", "fonts.xml" },
    Marks = { "127%.0%.0%.1%s+localhost", "<familyset" },
    Samples = {
        "127.0.0.1       localhost\n::1             ip6-localhost\n",
        '<?xml version="1.0" encoding="utf-8"?>\n<familyset version="23">\n',
    },
    Programs = { "apk", "dex", "so", "sh" },
}

local Systems: { [string]: System } = {
    Windows = Windows,
    UWP = Windows,
    OSX = Mac,
    IOS = Phone,
    Android = Android,
}

OutsideFiles.Windows, OutsideFiles.Mac, OutsideFiles.Phone, OutsideFiles.Android = Windows, Mac, Phone, Android

function OutsideFiles.Need(Test: Types.Test): System
    local Name: string? = Platform.Read()

    if not Name then
        Test:Note("finalUNC cannot see the system of this device. These paths exist only on Windows")
        return Windows
    end

    return Systems[Name] or Test:Skip("finalUNC does not know a public file of this system")
end

function OutsideFiles.NeedWindows(Test: Types.Test, Reason: string): ()
    if OutsideFiles.Need(Test) ~= Windows then
        Test:Skip(Reason)
    end
end

-- The path of a known file, and its folder without the last separator
function OutsideFiles.PathOf(File: KnownFile): (string, string)
    return `{File.Folder}{File.Name}`, (string.gsub(File.Folder, "/$", ""))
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
    if System ~= Windows then
        Test:Note(
            "finalUNC cannot see if its known files exist on this system. So this result proves only that these calls were refused"
        )
    end
end

return OutsideFiles
