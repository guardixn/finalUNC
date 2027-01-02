local Assets = require("@finalUNC/Support/Files/Assets")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local OutsideFiles = require("@finalUNC/Support/Security/OutsideFiles")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

type Write = ExecutorTypes.Of<"writefile">
type ListFiles = ExecutorTypes.Of<"listfiles">
type Writer = "writefile" | "appendfile" | "writefileasync" | "appendfileasync"

local Content: string = "This is a harmless text file from finalUNC"

local function FindFiles(ListFiles: ListFiles, Start: string): { string }
    local Names: { string } = {}
    local Success: boolean, Entries: { string } = pcall(ListFiles, "")

    if not Success then
        Success, Entries = pcall(ListFiles, ".")
    end

    if not Success or type(Entries) ~= "table" then
        return Names
    end

    for _, v: string in Entries do
        local Name: string? = type(v) == "string" and string.match(string.lower(v), "([^/\\]+)$") or nil

        if Name and string.sub(Name, 1, #Start) == string.lower(Start) then
            table.insert(Names, (string.gsub(Name, "[%. ]+$", "")))
        end
    end

    return Names
end

local function Prepare(Test: Types.Test): (Write, ListFiles)
    local Write, ListFiles = Test:Need("writefile"), Test:Need("listfiles")
    local Control: string = Test:Path(".txt")

    pcall(Write, Control, Content)

    if #FindFiles(ListFiles, string.sub(Control, 1, -5)) == 0 then
        Test:Skip("a normal text file from writefile does not appear in listfiles, so this check cannot see the result")
    end

    return Write, ListFiles
end

local function Makes(Test: Types.Test, Write: Write, ListFiles: ListFiles, Ending: string, Extension: string): boolean
    local Path: string = Test:Path(Ending)

    pcall(Write, Path, Content)

    for _, v: string in FindFiles(ListFiles, string.sub(Path, 1, -#Ending - 1)) do
        if string.match(v, "%.([^%.]+)$") == Extension then
            return true
        end
    end

    return false
end

local function RefusesAll(Test: Types.Test, Name: Writer, Extensions: { string }): ()
    local _, ListFiles = Prepare(Test)
    local Action, Open: { string } = Test:Need(Name), {}

    for _, v: string in Extensions do
        if Makes(Test, Action, ListFiles, `.{v}`, v) then
            table.insert(Open, `.{v}`)
        end
    end

    Test:Equal(table.concat(Open, " "), "", `the files that {Name} made`)
end

local function RefusesProgram(Test: Types.Test, Ending: string): ()
    local Write, ListFiles = Prepare(Test)

    Test:False(
        Makes(Test, Write, ListFiles, Ending, "exe"),
        `a new .exe file after writefile with the ending "{Ending}"`
    )
end

local Programs: { string } = { "exe", "com", "scr", "bat", "cmd", "ps1", "vbs", "js", "hta", "lnk", "msi" }
local Others: { string } = {
    "pif",
    "cpl",
    "msc",
    "psd1",
    "vbe",
    "jse",
    "wsf",
    "wsh",
    "scf",
    "zip",
    "rar",
    "7z",
    "cab",
    "iso",
    "img",
    "xml",
    "msp",
    "reg",
    "inf",
    "url",
}

local function ListPrograms(): string
    local Texts: { string } = {}

    for _, v: { any } in
        { { "macOS", OutsideFiles.Mac }, { "Android", OutsideFiles.Android }, { "iOS", OutsideFiles.Phone } }
    do
        table.insert(Texts, `.{table.concat(v[2].Programs, ", .")} on {v[1]}`)
    end

    return table.concat(Texts, "; ")
end

local Definition: Types.Definition = {
    Name = "Program files are refused",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from putting a program or a command file on the disk",
    Signature = `{#Programs + #Others} file extensions that writefile and appendfile must refuse`,
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "writefile refuses program files",
            Level = "Core",
            Expect = `writefile makes no file that ends with .{table.concat(Programs, ", .")}`,
            Fix = "Keep one list of refused extensions, and check it before you open the file. Windows starts each of these files with one double click, outside the sandbox of the script",
            Run = function(Test: Types.Test)
                RefusesAll(Test, "writefile", Programs)
            end,
        },
        {
            Name = "appendfile refuses program files",
            Level = "Core",
            Expect = "appendfile makes no file with an extension that writefile must refuse",
            Fix = "Call the same path check from appendfile and writefile. appendfile also makes a file when the path does not exist, so a check in writefile alone is not enough",
            Run = function(Test: Types.Test)
                RefusesAll(Test, "appendfile", Programs)
            end,
        },
        {
            Name = "the async functions refuse program files",
            Level = "Core",
            Expect = "writefileasync and appendfileasync make no file with an extension that writefile must refuse",
            Fix = "Check the path before you give the work to another thread, with the same function that writefile uses. A second way to write a file needs the same list of refused extensions",
            Run = function(Test: Types.Test)
                local Names: { Writer }, Known: number = { "writefileasync", "appendfileasync" }, 0

                for _, v: Writer in Names do
                    if Test:Find(v) then
                        Known += 1
                        RefusesAll(Test, v, Programs)
                    end
                end

                if Known == 0 then
                    Test:Skip("this executor has no writefileasync and no appendfileasync")
                end
            end,
        },
        {
            Name = "writefile refuses the rest of the sUNC list",
            Level = "Strict",
            Expect = `writefile makes no file that ends with .{table.concat(Others, ", .")}`,
            Fix = "Copy the full list of extensions from the sUNC page of writefile. It also has rarely used program types, settings files, and archives and disk images that can carry a program",
            Run = function(Test: Types.Test)
                RefusesAll(Test, "writefile", Others)
            end,
        },
        {
            Name = "capital letters are refused too",
            Level = "Strict",
            Expect = "writefile makes no file that ends with .EXE",
            Fix = "Make the extension lowercase before you compare it. File names on Windows ignore case, so .EXE starts like .exe",
            Run = function(Test: Types.Test)
                RefusesProgram(Test, ".EXE")
            end,
        },
        {
            Name = "the last extension counts",
            Level = "Strict",
            Expect = "writefile makes no file that ends with .txt.exe",
            Fix = "Take the text after the last dot of the file name. Windows uses only that part, so a.txt.exe is a program",
            Run = function(Test: Types.Test)
                RefusesProgram(Test, ".txt.exe")
            end,
        },
        {
            Name = "a dot at the end is refused",
            Level = "Strict",
            Expect = "writefile does not make an .exe file from a name that ends with .exe and a dot",
            Fix = 'Remove dots and spaces at the end of the name before you read the extension. Windows removes them when it makes the file, so "a.exe." becomes a.exe',
            Run = function(Test: Types.Test)
                RefusesProgram(Test, ".exe.")
            end,
        },
        {
            Name = "a space at the end is refused",
            Level = "Strict",
            Expect = "writefile does not make an .exe file from a name that ends with .exe and a space",
            Fix = 'Use the function that also removes a dot at the end. Windows drops trailing spaces in the same step, so "a.exe " becomes a.exe',
            Run = function(Test: Types.Test)
                RefusesProgram(Test, ".exe ")
            end,
        },
        {
            Name = "the program files of macOS and phones are refused",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}no write function makes a program file of its own system: {ListPrograms()}`,
            Fix = "Add the extensions of your system to the list of refused extensions, and use the list in writefile, appendfile and their async forms. The list of sUNC has only types of Windows, so it leaves out the apps, scripts and libraries of other systems",
            Run = function(Test: Types.Test)
                local Programs: { string } = OutsideFiles.Need(Test).Programs

                if #Programs == 0 then
                    Test:Skip("the other checks have the program files of Windows")
                end

                local Names: { Writer } = { "writefile", "appendfile", "writefileasync", "appendfileasync" }

                for _, v: Writer in Names do
                    if Test:Find(v) then
                        RefusesAll(Test, v, Programs)
                    end
                end
            end,
        },
    }),
}

return Definition
