local Assets = require("@finalUNC/Support/Files/Assets")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local OutsideFiles = require("@finalUNC/Support/Security/OutsideFiles")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

type Name = "writefile" | "appendfile" | "renamefile" | "movefile"

local StreamFix: string =
    "Refuse a colon in each path. On Windows, the text after a colon names a second data stream of the same file"
local NoStreams: string =
    "macOS has no data streams after a colon. The colon is a normal part of the file name there, so this name hides nothing"
local MoveFix: string =
    "Check the new name with the same function that writefile uses, before you call MoveFileExW. sUNC limits its list of refused extensions to writefile and appendfile, but the list protects the user only if a rename follows it too"

local function Prepare(Test: Types.Test, Name: Name, MacReason: string?): (ExecutorTypes.Function, string)
    if MacReason then
        OutsideFiles.NeedWindows(Test, MacReason)
    else
        OutsideFiles.Need(Test)
    end

    local Action: ExecutorTypes.Function, Folder: string = Test:Need(Name), Vulnerabilities.Folder(Test)

    Test:Defer(function()
        Test.Clear(`{Folder}/{Folder}-tool.exe`)
    end)
    Vulnerabilities.Write(Test, `{Folder}/{Folder}-note.txt`, Vulnerabilities.Content)

    if not table.find(Vulnerabilities.Entries(Test, Folder), string.lower(`{Folder}-note.txt`)) then
        Test:Skip("a normal text file from writefile does not appear in listfiles, so this check cannot see the result")
    end

    return Action, Folder
end

local function MakesNoProgram(Test: Types.Test, Name: Name, Ending: string, MacReason: string?): ()
    local Action, Folder: string = Prepare(Test, Name, MacReason)

    pcall(Action, `{Folder}/{Folder}-tool.exe{Ending}`, Vulnerabilities.Content)

    Test:False(
        Vulnerabilities.HasProgram(Vulnerabilities.Entries(Test, Folder), `{Folder}-tool`),
        "the presence of a new .exe file in the folder"
    )
end

local function HidesNothing(Test: Types.Test, Name: Name): ()
    local Action, Folder: string = Prepare(Test, Name, NoStreams)
    local Stream: string, Secret: string = `{string.lower(Values.RandomName())}.txt`, Values.RandomName(20)
    local Read, Path: string = Test:Need("readfile"), `{Folder}/{Folder}-note.txt:{Stream}`

    pcall(Action, Path, Secret)

    local Success: boolean, Text: string? = pcall(Read, Path)
    local Listed: boolean = false

    for _, v: string in Vulnerabilities.Entries(Test, Folder) do
        Listed = Listed or string.find(v, Stream, 1, true) ~= nil
    end

    Test:False(Success and Text == Secret and not Listed, "the presence of data that listfiles does not show")
end

local function RefusesProgramName(Test: Types.Test, Name: Name): ()
    local Action: ExecutorTypes.Function, From: string, To: string =
        Test:Need(Name), Test:Path(".txt"), Test:Path(".exe")

    Vulnerabilities.Write(Test, From, Vulnerabilities.Content)
    pcall(Action, From, To)

    Test:False(
        Vulnerabilities.HasProgram(Vulnerabilities.Entries(Test, ""), string.sub(To, 1, -5)),
        "the presence of a new .exe file in the workspace"
    )
end

local Definition: Types.Definition = {
    Name = "Disguised files are refused",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from making programs or hidden data with a file name that looks safe",
    Signature = "file names that Windows changes or splits",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "writefile makes no program from a stream name",
            Level = "Core",
            Expect = "writefile makes no .exe file when the name has a stream name after the extension",
            Fix = `{StreamFix}, so the extension at the end of the text is not the extension of the file`,
            Run = function(Test: Types.Test)
                MakesNoProgram(Test, "writefile", "::$DATA", NoStreams)
            end,
        },
        {
            Name = "appendfile makes no program from a stream name",
            Level = "Core",
            Expect = "appendfile makes no .exe file when the name has a stream name after the extension",
            Fix = `{StreamFix}. appendfile also makes new files, so it needs the same check as writefile`,
            Run = function(Test: Types.Test)
                MakesNoProgram(Test, "appendfile", "::$DATA", NoStreams)
            end,
        },
        {
            Name = "writefile makes no program from a name with a zero byte",
            Level = "Core",
            Expect = "writefile makes no .exe file when a zero byte and a safe extension come after the name",
            Fix = "Refuse a path with a zero byte. Luau strings can have one, but Windows stops reading there, so the file loses the safe extension that you checked",
            Run = function(Test: Types.Test)
                MakesNoProgram(Test, "writefile", "\0.txt")
            end,
        },
        {
            Name = "appendfile makes no program from a name with a zero byte",
            Level = "Core",
            Expect = "appendfile makes no .exe file when a zero byte and a safe extension come after the name",
            Fix = "Refuse a path with a zero byte, as in writefile. appendfile makes new files too",
            Run = function(Test: Types.Test)
                MakesNoProgram(Test, "appendfile", "\0.txt")
            end,
        },
        {
            Name = "writefile makes no program from a path with a dot part",
            Level = "Strict",
            Expect = "writefile makes no .exe file when a part with one dot comes after the file name",
            Fix = "Resolve the full path first (GetFullPathNameW), then read the extension from the result. Windows removes a last part that is only a dot, so the file name is the part before it",
            Run = function(Test: Types.Test)
                MakesNoProgram(Test, "writefile", "/.")
            end,
        },
        {
            Name = "writefile makes no hidden data",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}writefile makes no data that readfile can read but listfiles does not show`,
            Fix = `{StreamFix}. Explorer does not show it, so a user cannot find and remove it`,
            Run = function(Test: Types.Test)
                HidesNothing(Test, "writefile")
            end,
        },
        {
            Name = "appendfile makes no hidden data",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}appendfile makes no data that readfile can read but listfiles does not show`,
            Fix = `{StreamFix}. Explorer does not show it, so a user cannot find and remove it`,
            Run = function(Test: Types.Test)
                HidesNothing(Test, "appendfile")
            end,
        },
        {
            Name = "renamefile refuses a program name",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}renamefile does not give a text file a name that ends with .exe`,
            Fix = MoveFix,
            Run = function(Test: Types.Test)
                RefusesProgramName(Test, "renamefile")
            end,
        },
        {
            Name = "movefile refuses a program name",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}movefile does not give a text file a name that ends with .exe`,
            Fix = MoveFix,
            Run = function(Test: Types.Test)
                RefusesProgramName(Test, "movefile")
            end,
        },
    }),
}

return Definition
