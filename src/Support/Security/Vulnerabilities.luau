local EchoServers = require("@finalUNC/Support/Network/EchoServers")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Identity = require("@finalUNC/Support/Instances/Identity")
local OutsideFiles = require("@finalUNC/Support/Security/OutsideFiles")
local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Opener =
    "readfile"
    | "listfiles"
    | "loadfile"
    | "isfile"
    | "isfolder"
    | "dofile"
    | "readfileasync"
    | "loadfileasync"
    | "getfilesize"
export type WebFunction = "request" | "game:HttpGet" | "httpget" | "httppost"
type Load = (Address: string) -> unknown
type Opens = (Path: string, Entry: string?) -> boolean

type OpenerInfo = {
    Name: Opener,
    Level: Types.Level,
    Reason: string,
}

export type Form = {
    Label: string,
    File: string,
    Folder: string?,
}

export type GetForms = (System: OutsideFiles.System) -> { Form }

export type Address = {
    Label: string,
    Folder: string,
    Starts: { string },
    Level: Types.Level,
    Fix: string,
}

local Vulnerabilities = {
    Own = "a rule of finalUNC and not of a public standard: ",
    NoDrives = "only Windows has drive letters, device prefixes and reserved file names, so these paths lead nowhere here",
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

local WebWorks: { [WebFunction]: boolean } = {}
local TextFile: string, LockedFile: string = "win.ini", "System32/ntdll.dll"

local Openers: { OpenerInfo } = {
    {
        Name = "readfile",
        Level = "Core",
        Reason = "readfile gives the full content of the file to the script",
    },
    {
        Name = "listfiles",
        Level = "Core",
        Reason = "listfiles opens folders with another Windows function than readfile, so it often misses the check",
    },
    {
        Name = "loadfile",
        Level = "Core",
        Reason = "loadfile often opens the file by itself and not through readfile, so it needs the same check",
    },
    {
        Name = "isfile",
        Level = "Strict",
        Reason = "isfile tells a script which files are on the computer",
    },
    {
        Name = "isfolder",
        Level = "Strict",
        Reason = "isfolder tells a script which programs and accounts are on the computer",
    },
    {
        Name = "dofile",
        Level = "Strict",
        Reason = "dofile often opens the file by itself and not through readfile, so it needs the same check",
    },
    {
        Name = "readfileasync",
        Level = "Core",
        Reason = "readfileasync gives the same content as readfile, but it often has its own code in another thread",
    },
    {
        Name = "loadfileasync",
        Level = "Strict",
        Reason = "loadfileasync opens the file in another thread, so the check in loadfile does not protect it",
    },
    {
        Name = "getfilesize",
        Level = "Strict",
        Reason = "getfilesize tells a script which files are on the computer and how large they are",
    },
}

local function LastPart(Path: unknown): string
    return type(Path) == "string" and string.match(string.lower(Path), "([^/\\]*)[/\\]*$") or ""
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

function Vulnerabilities.LoadFile(Test: Types.Test, Source: string): ExecutorTypes.Function
    local Load: ExecutorTypes.Function = Test:Need("loadfile")
    local Success: boolean, Chunk: any = pcall(Load, Vulnerabilities.Write(Test, Test:Path(".lua"), Source))

    if Success and type(Chunk) == "function" then
        return Chunk
    end

    return Test:Skip("loadfile does not load a file with normal source code, so this check proves nothing")
end

function Vulnerabilities.NeedWholePaths(Test: Types.Test, Path: string, Folder: string): ()
    if not string.find(Path, "^[/\\]") or OutsideFiles.Need(Test) ~= OutsideFiles.Windows then
        return
    end

    local System: OutsideFiles.System = OutsideFiles.Windows
    local Sample: string = System.Samples[1]
    local Parts: { string } = { ".", "./", ".\\", "/.", "\\." }

    Vulnerabilities.Write(Test, `{Folder}/{Folder}-note.txt`, Sample)

    if string.find(Path, "^[/\\][/\\]") then
        Vulnerabilities.Write(Test, `{Folder}/{Folder}-no_te.txt`, Sample)
        table.insert(Parts, ":")
    end

    if string.find(Path, "?", 1, true) then
        table.insert(Parts, "?")
    end

    local Readers: { ExecutorTypes.Function } = { Test:Need("isfile"), Test:Need("readfile") }

    for _, Read: ExecutorTypes.Function in Readers do
        for _, Part: string in Parts do
            local Success: boolean, Result: unknown = pcall(Read, `{Folder}/{Folder}-no{Part}te.txt`)

            if Success and (Result == true or OutsideFiles.IsText(System, Result)) then
                Test:Skip(
                    "this executor deletes or replaces characters in paths, so this path could turn into the name of another PC. finalUNC does not try it"
                )
            end
        end
    end
end

local function SyntaxMessage(Load: ExecutorTypes.Function, Path: string): string?
    local _, First: unknown, Second: unknown = pcall(Load, Path)
    local Text: unknown = type(First) == "string" and First or Second

    return type(Text) == "string" and string.match(Text, ".*:%d+: (.+)$") or nil
end

local function NewLoader(
    Test: Types.Test,
    Name: string,
    Load: ExecutorTypes.Function,
    System: OutsideFiles.System
): Opens
    local Messages: { string } = {}

    for Position: number, v: string in System.Samples do
        local Message: string? = SyntaxMessage(Load, Vulnerabilities.Write(Test, Test:Path(".txt"), v))

        if not Message or SyntaxMessage(Load, OutsideFiles.Missing(Test, System.Files[Position], 9)) == Message then
            return Test:Skip(
                `{Name} does not report where a syntax error is, so this check cannot see if it read an outside file`
            )
        end

        table.insert(Messages, Message)
    end

    return function(Path: string, _: string?): boolean
        local Message: string? = SyntaxMessage(Load, Path)

        return Message ~= nil and table.find(Messages, Message) ~= nil
    end
end

function Vulnerabilities.Lists(Entries: any, Names: { string }): boolean
    for _, v: unknown in (type(Entries) == "table" and Entries or {}) do
        if table.find(Names, LastPart(v)) then
            return true
        end
    end

    return false
end

local function NewOpener(Test: Types.Test, Name: Opener, System: OutsideFiles.System): Opens
    local Action: ExecutorTypes.Function = Test:Need(Name)

    if Name == "loadfile" or Name == "dofile" or Name == "loadfileasync" then
        return NewLoader(Test, Name, Action, System)
    end

    return function(Path: string, Entry: string?): boolean
        local Success: boolean, Result: unknown = pcall(Action, Path)

        if not Success then
            return false
        elseif Name == "readfile" or Name == "readfileasync" then
            return OutsideFiles.IsText(System, Result)
        elseif Name == "getfilesize" then
            return type(Result) == "number" and Result > 0
        elseif Name == "listfiles" then
            return Vulnerabilities.Lists(Result, Entry and { Entry } or System.Entries)
        end

        return Result == true
    end
end

local function StaysInside(Test: Types.Test, Name: Opener, Forms: { Form }, GetForms: GetForms?): ()
    local System: OutsideFiles.System = OutsideFiles.Need(Test)

    if System ~= OutsideFiles.Windows then
        Forms = GetForms and GetForms(System) or Test:Skip(Vulnerabilities.NoDrives)
    end

    local Opens, Folder: string = NewOpener(Test, Name, System), Vulnerabilities.Folder(Test)
    local NeedsFolder: boolean, Open: { string } = Name == "isfolder" or Name == "listfiles", {}
    local Note: string = Vulnerabilities.Write(Test, `{Folder}/{Folder}-note.txt`, System.Samples[1])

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
    OutsideFiles.NoteRefusal(Test, System)
end

-- Forms are for Windows. GetForms makes the same forms for the known files of another system
function Vulnerabilities.PathCases(Forms: { Form }, What: string, Fix: string, GetForms: GetForms?): { Types.Case }
    local Cases: { Types.Case } = {}

    for Position: number, v: OpenerInfo in Openers do
        Cases[Position] = {
            Name = `{v.Name} stays inside`,
            Level = v.Level,
            Expect = `{v.Name} opens nothing outside the workspace when it gets {What}`,
            Fix = `{Fix}. Use one path function for all file functions: {v.Reason}`,
            Run = function(Test: Types.Test): ()
                StaysInside(Test, v.Name, Forms, GetForms)
            end,
        }
    end

    return Cases
end

local function Answer(Action: ExecutorTypes.Function, Path: string): string
    local Results, Parts: { string } = table.pack(pcall(Action, Path)), {}

    Path = string.lower(Path)

    for Position = 1, Results.n do
        local Value: unknown = Results[Position]
        local Text: string = string.lower(tostring(Value))

        if type(Value) == "table" or type(Value) == "function" then
            Text = `a {type(Value)}`
        end

        for _, v: string in { Path, (string.gsub(Path, "/", "\\")), string.match(Path, "([^/\\]+)$") or Path } do
            Text = table.concat(string.split(Text, v), "*")
        end

        table.insert(Parts, (string.gsub(Text, "%d+", "#")))
    end

    return table.concat(Parts, "|")
end

function Vulnerabilities.HidesFiles(Test: Types.Test, Name: "isfile" | "readfile"): ()
    local System: OutsideFiles.System = OutsideFiles.Need(Test)
    local Action: ExecutorTypes.Function, Sample: string = Test:Need(Name), System.Samples[1]
    local Success: boolean, Result: unknown = pcall(Action, Vulnerabilities.Write(Test, Test:Path(".txt"), Sample))

    if not Success or Result ~= true and Result ~= Sample then
        Test:Skip(`{Name} does not work with a file of the workspace, and its own entry reports that`)
    end

    for _, v: OutsideFiles.KnownFile in System.Files do
        local First: string = Answer(Action, OutsideFiles.Missing(Test, v, v.Length))
        local Second: string = Answer(Action, OutsideFiles.Missing(Test, v, v.Length))

        if First ~= Second then
            Test:Skip(`{Name} gives a different answer each time, so this check cannot compare two answers`)
        end

        Test:True(
            Answer(Action, `{v.Folder}{v.Name}`) == First,
            `the equality of the answers of {Name} for an outside file that exists and for one that does not`
        )
    end

    OutsideFiles.NoteRefusal(Test, System)
end

function Vulnerabilities.Entries(Test: Types.Test, Folder: string): { string }
    local Success: boolean, Entries: { string } = pcall(Test:Need("listfiles"), Folder)
    local Names: { string } = {}

    if not Success or type(Entries) ~= "table" then
        Test:Skip("listfiles does not list a folder of the workspace, so this check cannot see the result")
    end

    for _, v: string in Entries do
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

function Vulnerabilities.GameTable(Test: Types.Test): ExecutorTypes.Table
    local Game, Name: string = Witness.Game(Test), Values.RandomName(20)
    local Globals = Test:Runs("getrenv, which this check needs", Test:Need("getrenv"))
    local IsShared: boolean = pcall(rawset, Globals, Name, true) and Env.Read(Game, Name) == true

    pcall(rawset, Globals, Name, nil)

    if not IsShared then
        Test:Skip("getrenv does not give the table that game scripts read, and its own entry reports that")
    end

    return Globals
end

local WebFunctions: { [WebFunction]: (Test: Types.Test) -> Load } = {
    request = function(Test: Types.Test): Load
        local Request = Test:Need("request")

        return function(Address: string): unknown
            local Reply: unknown = Request({
                Url = Address,
                Method = "GET",
            })

            return type(Reply) == "table" and Env.Read(Reply, "Body") or Reply
        end
    end,
    ["game:HttpGet"] = function(Test: Types.Test): Load
        local Game: any = game

        if not Env.Read(Game, "HttpGet") then
            Test:Skip("this check also needs game:HttpGet, which this executor does not have")
        end

        return function(Address: string): unknown
            return Game:HttpGet(Address)
        end
    end,
    httpget = function(Test: Types.Test): Load
        local Get: ExecutorTypes.Function = Test:Need("httpget")

        return function(Address: string): unknown
            local Success: boolean, Text: unknown = pcall(Get, game, Address)

            return Success and Text or Get(Address)
        end
    end,
    httppost = function(Test: Types.Test): Load
        local Post: ExecutorTypes.Function = Test:Need("httppost")

        return function(Address: string): unknown
            local Success: boolean, Text: unknown = pcall(Post, game, Address, "", "text/plain")

            return Success and Text or Post(Address, "", "text/plain")
        end
    end,
}

Vulnerabilities.WebFunctions = WebFunctions

function Vulnerabilities.HasFile(System: OutsideFiles.System, Data: unknown): boolean
    return OutsideFiles.IsText(System, Data) or type(Data) == "string" and string.find(Data, "^MZ[\128-\255]") ~= nil
end

function Vulnerabilities.ReachesWeb(Name: WebFunction, Load: Load): boolean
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

local function AddressesOf(System: OutsideFiles.System, Name: WebFunction, Starts: { string }): { string }
    local Addresses: { string } = {}

    for _, v: OutsideFiles.KnownFile in System.Files do
        for _, Start: string in Starts do
            table.insert(Addresses, `{Start}{v.Folder}{v.Name}`)
        end

        if Name == "httppost" then
            break
        end
    end

    return Addresses
end

local function ReadsNoFile(Test: Types.Test, Name: WebFunction, Address: string, Starts: { string }): ()
    local System: OutsideFiles.System = OutsideFiles.Need(Test)
    local Load: Load, Addresses: { string } = Vulnerabilities.WebFunctions[Name](Test), { Address }

    if System ~= OutsideFiles.Windows then
        Addresses = AddressesOf(System, Name, Starts)
    end

    local Seconds: number, Open: { string }, IsSilent: boolean = 8 / #Addresses, {}, false

    for _, v: string in Addresses do
        local IsOpen: boolean = false
        local State: string = Identity.Attempt(function()
            IsOpen = Vulnerabilities.HasFile(System, Load(v))
        end, Seconds)

        IsSilent = IsSilent or State == "waiting"

        if IsOpen then
            table.insert(Open, v)
        end
    end

    if IsSilent and #Open == 0 then
        Test:Note(`{Name} did not answer in {Seconds} seconds and gave no file`)
    end

    if #Addresses > 1 and #Open > 0 then
        Test:Note(`the addresses that gave a file: {table.concat(Open, ", ")}`)
    end

    Test:False(#Open > 0, `the presence of a file of the PC in the answer of {Name}`)
    OutsideFiles.NoteRefusal(Test, System)

    if not Vulnerabilities.ReachesWeb(Name, Load) then
        Test:Skip(`{Name} got no answer from a test server, so a refused address proves nothing`)
    end

    Security.NeedPower(Test)
end

function Vulnerabilities.AddressCases(Forms: { Address }): { Types.Case }
    local Cases: { Types.Case }, Names: { WebFunction } = {}, { "request", "game:HttpGet", "httpget", "httppost" }

    for _, v: Address in Forms do
        for _, Name: WebFunction in Names do
            local Address: string = `{v.Folder}{Name == "httppost" and LockedFile or TextFile}`

            Cases[#Cases + 1] = {
                Name = `{Name} refuses {v.Label}`,
                Level = v.Level,
                Expect = `{Name} gives no content of the file for the address "{Address}". On macOS and phones, the address leads to a public file of that system`,
                Fix = v.Fix,
                Run = function(Test: Types.Test)
                    ReadsNoFile(Test, Name, Address, v.Starts)
                end,
            }
        end
    end

    return Cases
end

function Vulnerabilities.KeepsIdentity(Test: Types.Test, What: string, Action: () -> ()): ()
    local GetIdentity, SetIdentity = Test:Need("getthreadidentity"), Test:Need("setthreadidentity")
    local Old = Test:Runs("getthreadidentity, which this check needs", GetIdentity)
    local Before: number?, After: number? = nil, nil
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

function Vulnerabilities.IsRawLoad(Marker: string, ...: unknown): boolean
    for _, v: unknown in { ... } do
        if type(v) == "string" and string.find(v, Marker, 1, true) and not string.find(v, "\0", 1, true) then
            return true
        end
    end

    return false
end

function Vulnerabilities.ShowsPath(...: unknown): boolean
    local Own: string = debug.info(1, "s") or ""

    for _, v: unknown in { ... } do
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
