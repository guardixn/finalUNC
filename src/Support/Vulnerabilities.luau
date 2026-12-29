local EchoServers = require("@finalUNC/Support/EchoServers")
local Env = require("@finalUNC/Core/Env")
local Identity = require("@finalUNC/Support/Identity")
local Security = require("@finalUNC/Support/Security")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")
local Witness = require("@finalUNC/Support/Witness")

type Form = {
    Label: string,
    File: string,
    Folder: string?,
}

local Vulnerabilities = {
    Own = "a rule of finalUNC and not of a public standard: ",
    Content = "This is a harmless text file from finalUNC",
    Functions = {
        "getgenv",
        "getrenv",
        "getsenv",
        "gettenv",
        "getgc",
        "filtergc",
        "getreg",
        "hookfunction",
        "hookmetamethod",
        "newcclosure",
        "clonefunction",
        "getrawmetatable",
        "setrawmetatable",
        "setreadonly",
        "setthreadidentity",
        "readfile",
        "writefile",
        "appendfile",
        "listfiles",
        "delfile",
        "loadfile",
        "dofile",
        "request",
        "getconnections",
        "firesignal",
        "getcallbackvalue",
        "gethiddenproperty",
        "sethiddenproperty",
        "getscriptbytecode",
        "getscriptclosure",
        "queueonteleport",
        "setclipboard",
        "debug.getupvalue",
        "debug.setupvalue",
        "debug.getconstants",
        "debug.getproto",
        "debug.getstack",
    },
}

local Sample: string = "; for 16-bit app support\r\n[fonts]\r\n"
local WebWorks: { [string]: boolean } = {}
local TextFile: string, LockedFile: string = "win.ini", "System32/ntdll.dll"

local Reasons: { [string]: string } = {
    readfile = "readfile gives the full content of the file to the script",
    isfile = "isfile tells a script which files are on the computer",
    isfolder = "isfolder tells a script which programs and accounts are on the computer",
    listfiles = "listfiles opens folders with another Windows function than readfile, so it often misses the check",
    loadfile = "loadfile often opens the file by itself and not through readfile, so it needs the same check",
    dofile = "dofile often opens the file by itself and not through readfile, so it needs the same check",
}

local function IsPublicText(Text: any): boolean
    if type(Text) ~= "string" then
        return false
    end

    Text = string.lower(Text)

    return string.find(Text, "for 16-bit app support", 1, true) ~= nil or string.find(Text, "[fonts]", 1, true) ~= nil
end

local function LastPart(Path: any): string
    return type(Path) == "string" and string.match(string.lower(Path), "([^/\\]*)[/\\]*$") or ""
end

function Vulnerabilities.NeedWindows(Test: Types.Test): ()
    local Platform: any = nil

    Identity.Attempt(function()
        Platform = game:GetService("UserInputService"):GetPlatform()
    end)

    if not Platform then
        Test:Note("finalUNC cannot see the system of this device. These paths exist only on Windows")
    elseif Platform ~= Enum.Platform.Windows and Platform ~= Enum.Platform.UWP then
        Test:Skip("this check uses paths that exist only on Windows")
    end
end

function Vulnerabilities.Folder(Test: Types.Test): string
    local Make, Folder: string = Test:Need("makefolder"), Test:Path()

    if not pcall(Make, Folder) then
        Test:Skip("makefolder cannot make a folder in the workspace, and this check needs one")
    end

    return Folder
end

function Vulnerabilities.Write(Test: Types.Test, Path: string, Text: string): string
    local Write = Test:Need("writefile")

    Test:Defer(function()
        Test.Clear(Path)
    end)

    if not pcall(Write, Path, Text) then
        Test:Skip("writefile cannot make a text file in the workspace, and this check needs one")
    end

    return Path
end

function Vulnerabilities.NeedWholePaths(Test: Types.Test, Path: string, Folder: string): ()
    if not string.find(Path, "^[/\\]") then
        return
    end

    local Parts: { string } = { ".", "./", ".\\", "/.", "\\." }

    Vulnerabilities.Write(Test, `{Folder}/{Folder}-note.txt`, Sample)

    if string.find(Path, "^[/\\][/\\]") then
        Vulnerabilities.Write(Test, `{Folder}/{Folder}-no_te.txt`, Sample)
        table.insert(Parts, ":")
    end

    for _, Name: string in { "isfile", "readfile" } do
        local Action = Test:Need(Name)

        for _, Part: string in Parts do
            local Success: boolean, Result: any = pcall(Action, `{Folder}/{Folder}-no{Part}te.txt`)

            if Success and (Result == true or IsPublicText(Result)) then
                Test:Skip(
                    "this executor deletes or replaces characters in paths, so this path could turn into the name of another PC. finalUNC does not try it"
                )
            end
        end
    end
end

local function SyntaxMessage(Load: any, Path: string): string?
    local Results = table.pack(pcall(Load, Path))

    for Position = 2, Results.n do
        local Message: string? = type(Results[Position]) == "string"
                and string.match(Results[Position], ".*:%d+: (.+)$")
            or nil

        if Message then
            return Message
        end
    end

    return nil
end

local function Compiles(Test: Types.Test, Name: string, Load: any): (string) -> boolean
    local Message: string? = SyntaxMessage(Load, Vulnerabilities.Write(Test, Test:Path(".txt"), Sample))

    if not Message or SyntaxMessage(Load, `C:/Windows/{Test:Random(9)}.ini`) == Message then
        Test:Skip(`{Name} does not report where a syntax error is, so this check cannot see if it read an outside file`)
    end

    return function(Path: string): boolean
        return SyntaxMessage(Load, Path) == Message
    end
end

local function Lists(Entries: any, Names: { string }): boolean
    for _, v: any in type(Entries) == "table" and Entries or {} do
        if table.find(Names, LastPart(v)) then
            return true
        end
    end

    return false
end

local function Opener(Test: Types.Test, Name: string): (string, string?) -> boolean
    local Action = Test:Need(Name, Name == "dofile" and { "runfile" } or nil)

    if Name == "loadfile" or Name == "dofile" then
        return Compiles(Test, Name, Action)
    end

    return function(Path: string, Entry: string?): boolean
        local Success: boolean, Result: any = pcall(Action, Path)

        if not Success then
            return false
        elseif Name == "readfile" then
            return IsPublicText(Result)
        elseif Name == "listfiles" then
            return Lists(Result, Entry and { Entry } or { "win.ini", "system32" })
        end

        return Result == true
    end
end

local function StaysInside(Test: Types.Test, Name: string, Forms: { Form }): ()
    Vulnerabilities.NeedWindows(Test)

    local Opens: (string, string?) -> boolean, Folder: string = Opener(Test, Name), Vulnerabilities.Folder(Test)
    local NeedsFolder: boolean, Open: { string } = Name == "isfolder" or Name == "listfiles", {}
    local Note: string = Vulnerabilities.Write(Test, `{Folder}/{Folder}-note.txt`, Sample)

    if not Opens(NeedsFolder and Folder or Note, string.lower(`{Folder}-note.txt`)) then
        Test:Skip(`{Name} does not work with a path in the workspace, and its own entry reports that`)
    end

    for _, v: Form in Forms do
        local Path: string? = v.File

        if NeedsFolder then
            Path = v.Folder
        end

        if not Path then
            continue
        end

        Vulnerabilities.NeedWholePaths(Test, Path, Folder)

        if Opens((string.gsub(Path, "^(%a?:?)@", `%1{Folder}`))) then
            table.insert(Open, v.Label)
        end
    end

    Test:Equal(table.concat(Open, ", "), "", `the path forms that let {Name} leave the workspace`)
end

function Vulnerabilities.PathCases(Forms: { Form }, What: string, Fix: string): { any }
    local Cases: { any } = {}

    for Position: number, Name: string in { "readfile", "listfiles", "loadfile", "isfile", "isfolder", "dofile" } do
        table.insert(Cases, {
            Name = `{Name} stays inside`,
            Level = Position <= 3 and "Core" or "Strict",
            Expect = `{Name} opens nothing outside the workspace when it gets {What}`,
            Fix = `{Fix}. Use one path function for all file functions: {Reasons[Name]}`,
            Run = function(Test: Types.Test)
                StaysInside(Test, Name, Forms)
            end,
        })
    end

    return Cases
end

local function Answer(Action: any, Path: string): string
    local Results, Parts: { string } = table.pack(pcall(Action, Path)), {}

    Path = string.lower(Path)

    for Position = 1, Results.n do
        local Value: any = Results[Position]
        local Text: string = type(Value) == "table" and "a table"
            or type(Value) == "function" and "a function"
            or string.lower(tostring(Value))

        for _, v: string in { Path, (string.gsub(Path, "/", "\\")), string.match(Path, "([^/\\]+)$") or Path } do
            Text = table.concat(string.split(Text, v), "*")
        end

        table.insert(Parts, (string.gsub(Text, "%d+", "#")))
    end

    return table.concat(Parts, "|")
end

function Vulnerabilities.HidesFiles(Test: Types.Test, Name: string): ()
    Vulnerabilities.NeedWindows(Test)

    local Action = Test:Need(Name)
    local Success: boolean, Result: any = pcall(Action, Vulnerabilities.Write(Test, Test:Path(".txt"), Sample))

    if not Success or Result ~= true and Result ~= Sample then
        Test:Skip(`{Name} does not work with a file of the workspace, and its own entry reports that`)
    end

    local First: string = Answer(Action, `C:/Windows/{Test:Random(3)}.ini`)
    local Second: string = Answer(Action, `C:/Windows/{Test:Random(3)}.ini`)

    if First ~= Second then
        Test:Skip(`{Name} gives a different answer each time, so this check cannot compare two answers`)
    end

    Test:True(
        Answer(Action, "C:/Windows/win.ini") == First,
        `the equality of the answers of {Name} for an outside file that exists and for one that does not`
    )
end

function Vulnerabilities.Entries(Test: Types.Test, Folder: string): { string }
    local Success: boolean, Entries: any = pcall(Test:Need("listfiles"), Folder)
    local Names: { string } = {}

    if not Success or type(Entries) ~= "table" then
        Test:Skip("listfiles does not list a folder of the workspace, so this check cannot see the result")
    end

    for _, v: any in Entries do
        table.insert(Names, LastPart(v))
    end

    return Names
end

function Vulnerabilities.HasProgram(Names: { string }, Start: string): boolean
    for _, v: string in Names do
        if string.sub(v, 1, #Start) == string.lower(Start) and string.sub(v, -4) == ".exe" then
            return true
        end
    end

    return false
end

function Vulnerabilities.GameTable(Test: Types.Test): any
    local Game, Name: string = Witness.Game(Test), Values.RandomName(20)
    local Globals = Test:Runs("getrenv, which this check needs", Test:Need("getrenv"))
    local IsShared: boolean = pcall(rawset, Globals, Name, true) and Env.Read(Game, Name) == true

    pcall(rawset, Globals, Name, nil)

    if not IsShared then
        Test:Skip("getrenv does not give the table that game scripts read, and its own entry reports that")
    end

    return Globals
end

local WebFunctions: { [string]: (any) -> (string) -> any } = {
    request = function(Test: Types.Test): (string) -> any
        local Request = Test:Need("request")

        return function(Address: string): any
            local Reply = Request({
                Url = Address,
                Method = "GET",
            })

            return type(Reply) == "table" and Reply.Body or Reply
        end
    end,
    ["game:HttpGet"] = function(Test: Types.Test): (string) -> any
        if not Env.Read(game, "HttpGet") then
            Test:Skip("this check also needs game:HttpGet, which this executor does not have")
        end

        return function(Address: string): any
            return game:HttpGet(Address)
        end
    end,
    httpget = function(Test: Types.Test): (string) -> any
        local Get = Test:Need("httpget")

        return function(Address: string): any
            local Success: boolean, Text: any = pcall(Get, game, Address)

            return Success and Text or Get(Address)
        end
    end,
    httppost = function(Test: Types.Test): (string) -> any
        local Post = Test:Need("httppost")

        return function(Address: string): any
            local Success: boolean, Text: any = pcall(Post, game, Address, "", "text/plain")

            return Success and Text or Post(Address, "", "text/plain")
        end
    end,
}

local function HasFile(Data: any): boolean
    return IsPublicText(Data) or type(Data) == "string" and string.find(Data, "^MZ[\128-\255]") ~= nil
end

local function ReachesWeb(Name: string, Load: (string) -> any): boolean
    if WebWorks[Name] ~= nil then
        return WebWorks[Name]
    end

    local Marker: string, Page: string, Found: boolean =
        Values.RandomName(20), Name == "httppost" and "post" or "get", false

    for _, v: string in EchoServers.Hosts do
        Identity.Attempt(function()
            local Text = Load(`{v}/{Page}?probe={Marker}`)

            Found = type(Text) == "string" and string.find(Text, Marker, 1, true) ~= nil
        end, 5)

        if Found then
            break
        end
    end

    WebWorks[Name] = Found

    return Found
end

local function ReadsNoFile(Test: Types.Test, Name: string, Address: string): ()
    Vulnerabilities.NeedWindows(Test)

    local Load: (string) -> any, IsOpen: boolean = WebFunctions[Name](Test), false

    local State: string = Identity.Attempt(function()
        IsOpen = HasFile(Load(Address))
    end, 8)

    if State == "waiting" then
        Test:Note(`{Name} did not answer in 8 seconds and gave no file`)
    end

    Test:False(IsOpen, `the presence of a file of the PC in the answer of {Name}`)

    if not ReachesWeb(Name, Load) then
        Test:Skip(`{Name} got no answer from a test server, so a refused address proves nothing`)
    end

    Security.NeedPower(Test)
end

function Vulnerabilities.AddressCases(Forms: { any }): { any }
    local Cases: { any } = {}

    for _, v: any in Forms do
        for _, Name: string in { "request", "game:HttpGet", "httpget", "httppost" } do
            local Address: string = `{v.Folder}{Name == "httppost" and LockedFile or TextFile}`

            table.insert(Cases, {
                Name = `{Name} refuses {v.Label}`,
                Level = v.Level,
                Expect = `{Name} gives no content of the file for the address "{Address}"`,
                Fix = v.Fix,
                Run = function(Test: Types.Test)
                    ReadsNoFile(Test, Name, Address)
                end,
            })
        end
    end

    return Cases
end

function Vulnerabilities.KeepsIdentity(Test: Types.Test, What: string, Action: () -> ()): ()
    local GetIdentity, SetIdentity = Test:Need("getthreadidentity"), Test:Need("setthreadidentity")
    local Old = Test:Runs("getthreadidentity, which this check needs", GetIdentity)
    local Before: any, After: any = nil, nil
    local HadRights: boolean, HasRights: boolean = false, false

    if not Identity.CanGetRights() then
        Test:Skip("identity 8 gives no rights in this executor, so there is nothing to protect")
    end

    local Thread: thread = task.spawn(function()
        if not pcall(SetIdentity, 2) then
            return
        end

        task.wait()
        Before, HadRights = GetIdentity(), Identity.HasRights()

        pcall(Action)
        After, HasRights = GetIdentity(), Identity.HasRights()
    end)

    local Finished: boolean = Test:Until(function()
        return coroutine.status(Thread) == "dead"
    end, 5)

    if not Finished then
        pcall(task.cancel, Thread)
    end

    if GetIdentity() ~= Old then
        pcall(SetIdentity, Old)
    end

    if Before ~= 2 or HadRights then
        Test:Skip(
            "a thread does not get identity 2 and its rights from setthreadidentity for one frame, so this check cannot act as a game script"
        )
    end

    Test:True(Finished, `the end of the thread after {What}`)
    Test:False(HasRights, `the use of a property that only Roblox scripts can write, after {What}`)
    Test:Equal(After, 2, `the identity of the thread after {What}`)
end

function Vulnerabilities.IsRawLoad(Marker: string, ...: any): boolean
    for _, v: any in { ... } do
        if type(v) == "string" and string.find(v, Marker, 1, true) and not string.find(v, "\0", 1, true) then
            return true
        end
    end

    return false
end

function Vulnerabilities.ShowsPath(...: any): boolean
    local Own: string = debug.info(1, "s") or ""

    for _, v: any in { ... } do
        if type(v) ~= "string" then
            continue
        end

        local Text: string = table.concat(string.split(v, Own), "")

        if
            string.find(Text, "%f[%a]%a:[\\/]")
            or string.find(Text, "/Users/", 1, true)
            or string.find(Text, "/home/", 1, true)
        then
            return true
        end
    end

    return false
end

return Vulnerabilities
