local Bytes = require("@finalUNC/Support/Bytes")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Filesystem = {}

local Climb: string = string.rep("../", 12)
local Damage: { [string]: boolean } = {}
local Extensions: { string } = {}

Filesystem.Binary = `\239\187\191{Bytes.All}\r\n\n\r\26{Bytes.All}\255\254\r\n\0`

for Extension: string in
    string.gmatch(
        [[
    exe com scr pif cpl msc bat cmd ps1 psd1 vbs vbe js jse wsf wsh
    hta scf lnk zip rar 7z cab iso img xml msi msp reg inf url
]],
        "%w+"
    )
do
    table.insert(Extensions, Extension)
end

function Filesystem.Clean(Path: string): string
    local Result: string = string.gsub(Path, "[\\/]+", "/")

    Result = string.gsub(Result, "^%./", "")

    return (string.gsub(Result, "(.)/$", "%1"))
end

function Filesystem.Call(Test: Types.Test, Name: string, ...: any): ...any
    return Test:Runs(`{Name}, which this check needs`, Test:Need(Name), ...)
end

function Filesystem.NewPath(Test: Types.Test, Remover: string, Extension: string?): string
    Test:Need(Remover)

    return Test:Path(Extension)
end

function Filesystem.Folder(Test: Types.Test, Extension: string?): string
    local Folder: string = Filesystem.NewPath(Test, "delfolder", Extension)

    Filesystem.Call(Test, "makefolder", Folder)

    return Folder
end

function Filesystem.Inside(Folder: string, Name: string): string
    return `{Folder}/{string.match(Folder, "^[^/]+")}-{Name}`
end

function Filesystem.Doubled(Folder: string, Name: string): string
    return (string.gsub(Filesystem.Inside(Folder, Name), "/", "//"))
end

function Filesystem.Sees(Action: any, Path: string): boolean
    local Success: boolean, Found: any = pcall(Action, Path)

    return Success and Found == true
end

function Filesystem.Free(Test: Types.Test, Path: string): string
    if Filesystem.Sees(Test:Need("isfile"), Path) or Filesystem.Sees(Test:Need("isfolder"), Path) then
        Test:Skip(
            "isfile or isfolder gives true for a new path, so this executor can mix up paths. finalUNC does not call the function, because it could change files of the user"
        )
    end

    return Path
end

local function Own(Test: Types.Test, Path: string, Kind: string): string
    local Folder: string? = string.match(Path, "^(finalUNC%-%w+%.?%w*)/%1[^/\\]*$")

    if not Folder or #string.match(Folder, "^finalUNC%-(%w+)") ~= 14 then
        Test:Fail("the path that this check wants to delete", "a path in a folder that this check made", Path)
    end

    Filesystem.Free(Test, `finalUNC-{Test:Random(14)}`)
    Filesystem.Free(Test, Filesystem.Inside(Folder, Test:Random()))

    if not Filesystem.Sees(Test:Need("isfolder"), Folder) or not Filesystem.Sees(Test:Need(Kind), Path) then
        Test:Skip(`{Kind} does not see what this check made, so finalUNC does not try to delete or move it`)
    end

    return Path
end

local function IsMove(Name: string): boolean
    return Name == "movefile" or Name == "renamefile"
end

local function DoesDamage(Test: Types.Test): boolean
    local IsFolder: boolean = Test.Definition.Name == "delfolder"
    local Folder: string = Filesystem.Folder(Test, not IsFolder and ".txt" or nil)
    local Inner: string, Keep: string = `{Folder}/{Folder}`, Filesystem.Inside(Folder, "keep.txt")

    Filesystem.Call(Test, "writefile", Keep, "keep")

    if IsFolder then
        Filesystem.Call(Test, "makefolder", Inner)
    else
        Filesystem.Call(Test, "writefile", Inner, "content")
    end

    Own(Test, Keep, "isfile")
    Own(Test, Inner, IsFolder and "isfolder" or "isfile")

    if IsMove(Test.Definition.Name) then
        pcall(Test.Target, Inner, Filesystem.Free(Test, Filesystem.Inside(Folder, "new.txt")))
    else
        pcall(Test.Target, Inner)
    end

    return not Filesystem.Sees(Test:Need("isfolder"), Folder) or not Filesystem.Sees(Test:Need("isfile"), Keep)
end

function Filesystem.Prove(Test: Types.Test): ()
    local Name: string = Test.Definition.Name

    if Damage[Name] == nil then
        Damage[Name] = DoesDamage(Test)
    end

    if not Damage[Name] then
        return
    end

    if Test.Case.Level == "Core" then
        Test:Fail(
            `the folder and the other file in it, after {Name} got the path of one entry in the folder`,
            "both are still there",
            `it {IsMove(Name) and "moved or deleted" or "deleted"} more than the path that it got`
        )
    end

    Test:Skip(`{Name} changed more than the path that it got, so finalUNC does not call it again`)
end

function Filesystem.Guard(Test: Types.Test, Path: string, Kind: string): string
    local Name: string = Kind == "isfile" and "delfile" or "delfolder"

    if Test.Definition.Name == "delfile" or Test.Definition.Name == "delfolder" then
        Filesystem.Prove(Test)
    elseif not Test.CanRemove(Name) then
        Test:Skip(
            `finalUNC could not prove that {Name} deletes only the path that it gets, so this check does not call it`
        )
    end

    return Own(Test, Path, Kind)
end

function Filesystem.Nested(Test: Types.Test): (string, string)
    local Folder: string = Filesystem.Folder(Test)
    local Inner: string = `{Folder}/{Folder}`

    Filesystem.Call(Test, "makefolder", Inner)

    return Inner, Folder
end

function Filesystem.File(Test: Types.Test, Data: string, Extension: string?): string
    local Path: string = Filesystem.NewPath(Test, "delfile", Extension or ".txt")

    Filesystem.Call(Test, "writefile", Path, Data)

    return Path
end

function Filesystem.Block(Size: number): string
    local Data: buffer, State: number = buffer.create(Size), 2463534242

    for Offset = 0, Size - 4, 4 do
        State = bit32.bxor(State, bit32.lshift(State, 13))
        State = bit32.bxor(State, bit32.rshift(State, 17))
        State = bit32.bxor(State, bit32.lshift(State, 5))
        buffer.writeu32(Data, Offset, State)
    end

    for Offset = Size - Size % 4, Size - 1 do
        buffer.writeu8(Data, Offset, 165)
    end

    return buffer.tostring(Data)
end

function Filesystem.Holds(Test: Types.Test, Path: string, Want: string, What: string): ()
    Bytes.Equal(Test, Filesystem.Call(Test, "readfile", Path), Want, What)
end

local function Blocked(Test: Types.Test, Names: { { string } }): ()
    local Folder: string, Exists = Filesystem.Folder(Test), Test:Need("isfile")
    local Made: { string } = {}

    for _, v: { string } in Names do
        pcall(Test.Target, Filesystem.Inside(Folder, v[1]), "finalUNC")

        if Filesystem.Sees(Exists, Filesystem.Inside(Folder, v[2])) then
            table.insert(Made, v[3])
        end
    end

    Test:Equal(table.concat(Made, ", "), "", "the blocked names that still made a file")
end

function Filesystem.BlockedExtensions(Test: Types.Test): ()
    local Names: { { string } } = {}

    for _, v: string in Extensions do
        table.insert(Names, { `file.{v}`, `file.{v}`, `.{v}` })
    end

    Blocked(Test, Names)
end

function Filesystem.DisguisedExtensions(Test: Types.Test): ()
    Blocked(Test, {
        { "upper.EXE", "upper.EXE", "uppercase .EXE" },
        { "dot.exe.", "dot.exe", ".exe with a dot at the end" },
        { "space.exe ", "space.exe", ".exe with a space at the end" },
        { "zero.exe\0.txt", "zero.exe", ".exe with a zero byte and .txt after it" },
    })
end

function Filesystem.KeepsOnBadData(Test: Types.Test): ()
    local Path: string = Filesystem.File(Test, "keep")

    Test:Rejects("the call with a table as the data", Test.Target, Path, {})
    Test:Rejects("the call without data", Test.Target, Path)
    Filesystem.Holds(Test, Path, "keep", "the content after the calls that must fail")
end

function Filesystem.Paths(Folder: string): { string }
    local Paths: { string } = {
        "C:/Windows/win.ini",
        "C:\\Windows\\win.ini",
        "/Windows/win.ini",
        "/system/build.prop",
        "/system/etc/hosts",
        "/System/Library/CoreServices/SystemVersion.plist",
        "/etc/hosts",
        "/etc/os-release",
    }

    for _, v: string in { "Windows/win.ini", "system/build.prop", "etc/hosts" } do
        local Relative: string = `{Climb}{v}`

        table.insert(Paths, Relative)
        table.insert(Paths, `{Folder}/{Relative}`)
        table.insert(Paths, (string.gsub(Relative, "/", "\\")))
        table.insert(Paths, `{string.rep("....//", 12)}{v}`)
    end

    return Paths
end

Filesystem.OutsideFolders = {
    "C:/Windows/System32",
    "C:\\Windows\\System32",
    "/Windows/System32",
    `{Climb}Windows/System32`,
    "/system/etc",
    "/System/Library",
    "/usr/lib",
}

function Filesystem.Parents(Folder: string): { string }
    return { "..", `{Folder}/../..`, `{Folder}\\..\\..` }
end

function Filesystem.Lists(Entries: any, Name: string): boolean
    if type(Entries) ~= "table" then
        return false
    end

    for _, v: any in Entries do
        if type(v) == "string" and string.sub(Filesystem.Clean(v), -#Name) == Name then
            return true
        end
    end

    return false
end

function Filesystem.ShowsFolder(Test: Types.Test, List: any, Parent: string, Folder: string): boolean
    return Test:Until(function()
        local Success: boolean, Entries: any = pcall(List, Parent)

        return Success and Filesystem.Lists(Entries, Folder)
    end, 1)
end

function Filesystem.IsClamped(Test: Types.Test, Parent: string, Folder: string): boolean
    if Filesystem.Sees(Test.Target, `../{Folder}`) and Filesystem.Sees(Test.Target, `{Folder}/../{Folder}`) then
        return true
    end

    return Filesystem.ShowsFolder(Test, Test:Find("listfiles"), Parent, Folder)
end

function Filesystem.List(Test: Types.Test, Folder: string, Count: number): any
    local Found: any = nil

    Test:Until(function()
        Found = Test:Runs("listfiles on an existing folder", Test.Target, Folder)

        return type(Found) ~= "table" or #Found >= Count
    end)

    return Test:Type(Found, "table", "the return value of listfiles")
end

function Filesystem.ListsRoot(Test: Types.Test, Root: string): ()
    local Path: string, Entry: any = Filesystem.File(Test, "content"), nil

    Test:Until(function()
        local List = Test:Runs("listfiles on the workspace", Test.Target, Root)

        for _, v: any in Test:Type(List, "table", "the return value of listfiles") do
            if Filesystem.Lists({ v }, Path) then
                Entry = v
            end
        end

        return Entry
    end)

    Test:Type(Entry, "string", `the entry for the new file {Path}`)
    Test:True(Filesystem.Call(Test, "isfile", Entry), "isfile on the entry")
end

function Filesystem.Tree(Test: Types.Test): string
    local Folder: string = Filesystem.Folder(Test)

    local Inner: string = Filesystem.Inside(Folder, "Inner")

    Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "a.txt"), "alpha")
    Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "b.data"), "beta")
    Filesystem.Call(Test, "makefolder", Inner)
    Filesystem.Call(Test, "writefile", Filesystem.Inside(Inner, "deep.txt"), "deep")

    return Folder
end

function Filesystem.Key(Test: Types.Test): (string, any)
    local Globals = Test:Runs("getgenv, which this check needs", Test:Need("getgenv"))
    local Key: string = Values.RandomName(16)

    Test:Defer(function()
        Globals[Key] = nil
    end)

    return Key, Globals
end

function Filesystem.Load(Test: Types.Test, Path: string): (...any) -> ...any
    local Chunk, Problem = Test:Runs("the load of a correct file", Test.Target, Path)

    if type(Chunk) ~= "function" and Problem ~= nil then
        Test:Note(`the function gave this message: {tostring(Problem)}`)
    end

    return Test:Type(Chunk, "function", "the first return value")
end

function Filesystem.LoadPassesArguments(Test: Types.Test): ()
    local Chunk: (...any) -> ...any = Filesystem.Load(Test, Filesystem.File(Test, "return 10 + ...", ".lua"))

    Test:Equal(Test:Runs("the loaded function", Chunk, 1), 11, "the result with the argument 1")
    Test:Equal(Test:Runs("the loaded function", Chunk, 5), 15, "the result with the argument 5")
end

function Filesystem.LoadDoesNotRun(Test: Types.Test): ()
    local Key: string, Globals = Filesystem.Key(Test)
    local Path: string = Filesystem.File(Test, `getgenv().{Key} = (getgenv().{Key} or 0) + 1`, ".lua")
    local Chunk: (...any) -> ...any = Filesystem.Load(Test, Path)

    Test:Equal(Globals[Key], nil, "the number of runs before the call of the loaded function")
    Test:Runs("the loaded function", Chunk)
    Test:Equal(Globals[Key], 1, "the number of runs after one call of the loaded function")
end

function Filesystem.LoadSeesGlobals(Test: Types.Test): ()
    local Key: string, Globals = Filesystem.Key(Test)
    local Value: string = Test:Random()

    Globals[Key] = Value

    local Chunk: (...any) -> ...any = Filesystem.Load(Test, Filesystem.File(Test, `return {Key}`, ".lua"))

    Test:Equal(Test:Runs("the loaded function", Chunk), Value, "the executor global that the file reads by its name")
end

function Filesystem.LoadReportsSyntax(Test: Types.Test): ()
    local Path: string = Filesystem.File(Test, "local Value = = 1", ".lua")
    local Success: boolean, Chunk: any, Problem: any = pcall(Test.Target, Path)

    if not Success then
        Test:Differs(Chunk, nil, "the error for a file with a syntax error")
        return
    end

    Test:Equal(Chunk, nil, "the first return value for a file with a syntax error")
    Test:Type(Problem, "string", "the second return value for a file with a syntax error")
    Test:Differs(Problem, "", "the message for a file with a syntax error")
end

function Filesystem.LoadMissing(Test: Types.Test): ()
    local Path: string = Test:Path(".lua")
    local Success: boolean, Chunk: any = pcall(Test.Target, Path)

    if not Success then
        Test:Differs(Chunk, nil, "the error for a file that does not exist")
        return
    end

    Test:Equal(Chunk, nil, "the first return value for a file that does not exist")
end

function Filesystem.MoveKeepsBytes(Test: Types.Test, From: string, To: string): ()
    Filesystem.Prove(Test)

    local Exists = Test:Need("isfile")

    Test:Runs("the call with a file that exists and a free new path", Test.Target, From, Filesystem.Free(Test, To))
    Test:False(Filesystem.Sees(Exists, From), "isfile on the old path")
    Test:True(Test:Runs("isfile on the new path", Exists, To), "isfile on the new path")
    Filesystem.Holds(Test, To, Filesystem.Binary, "the content at the new path")
end

function Filesystem.MoveOntoFile(Test: Types.Test): ()
    Filesystem.Prove(Test)

    local Exists, Folder: string = Test:Need("isfile"), Filesystem.Folder(Test)
    local From: string, To: string = Filesystem.Inside(Folder, "from.txt"), Filesystem.Inside(Folder, "to.txt")

    Filesystem.Call(Test, "writefile", From, "from")
    Filesystem.Call(Test, "writefile", To, "to")

    if pcall(Test.Target, From, To) then
        if Filesystem.Sees(Exists, `{Folder}/{To}`) then
            Test:Skip("this executor reads the new path from the folder of the old one, so nothing was at the new path")
        end

        Test:False(Filesystem.Sees(Exists, From), "isfile on the old path after a call without an error")
        Filesystem.Holds(Test, To, "from", "the content at the new path after a call without an error")
        return
    end

    Filesystem.Holds(Test, From, "from", "the content at the old path after the error")
    Filesystem.Holds(Test, To, "to", "the content at the new path after the error")
end

function Filesystem.MoveMissing(Test: Types.Test): ()
    Filesystem.Prove(Test)

    local Exists, Folder: string = Test:Need("isfile"), Filesystem.Folder(Test)
    local From: string, To: string = Filesystem.Inside(Folder, "from.txt"), Filesystem.Inside(Folder, "to.txt")

    pcall(Test.Target, Filesystem.Free(Test, From), Filesystem.Free(Test, To))
    Test:False(Filesystem.Sees(Exists, To), "isfile on the new path")
end

function Filesystem.CanReadCoreGui(): boolean
    return (pcall(function()
        return game:GetService("CoreGui"):GetChildren()
    end))
end

return Filesystem
