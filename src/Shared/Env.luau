local Safe = require("@finalUNC/Shared/Safe")
local Types = require("@finalUNC/Types")

local Env = {}

local Globals: { [string]: any } = getfenv()
local Aliases: { [string]: { string } } = {}
local Functions: { string } = {}

function Env.Index(Container: any, Key: any): any
    return Container[Key]
end

function Env.NewIndex(Container: any, Key: any, Value: any): ()
    Container[Key] = Value
end

function Env.Read(Container: any, Key: any): any
    local Success: boolean, Value: any = pcall(Env.Index, Container, Key)

    if not Success then
        return nil
    end

    return Value
end

local function Walk(Root: any, Path: string): any
    local Current: any = Root

    for Part: string in string.gmatch(Path, "[^%.]+") do
        Current = Env.Read(Current, Part)

        if Current == nil then
            return nil
        end
    end

    return Current
end

local HasAsked: boolean, Shared: any = false, nil

local function SharedGlobals(): any
    if HasAsked then
        return Shared
    end

    local Success: boolean, Result: any = Safe.Call(Env.Read(Globals, "getgenv"))

    Shared = Success and type(Result) == "table" and Result or nil
    HasAsked = true

    return Shared
end

function Env.Resolve(Path: string): any
    local Found: any = Walk(Globals, Path)

    if Found == nil then
        Found = Walk(SharedGlobals(), Path)
    end

    return Found
end

function Env.Learn(Definitions: { Types.Definition }): ()
    for _, v: Types.Definition in Definitions do
        Aliases[v.Name] = v.Aliases or {}

        if not v.Virtual and not v.IsValue then
            Functions[#Functions + 1] = v.Name
        end
    end
end

function Env.FunctionNames(): { string }
    return Functions
end

function Env.NamesOf(Name: string): { string }
    local Names: { string } = { Name }

    for _, v: string in (Aliases[Name] or {}) do
        Names[#Names + 1] = v
    end

    return Names
end

function Env.FindFirst(Names: { string }): (any, string?)
    for _, v: string in Names do
        local Found: any = Env.Resolve(v)

        if Found ~= nil then
            return Found, v
        end
    end

    return nil, nil
end

function Env.Find(Name: string): (any, string?)
    return Env.FindFirst(Env.NamesOf(Name))
end

function Env.IsCallable(Value: any): boolean
    if type(Value) == "function" then
        return true
    end

    if type(Value) ~= "table" and type(Value) ~= "userdata" then
        return false
    end

    local Success: boolean, Meta: any = pcall(getmetatable, Value)

    if not Success or Meta == nil then
        return false
    end

    return type(Meta) ~= "table" or rawget(Meta, "__call") ~= nil
end

local function Label(Value: unknown): string
    local Success: boolean, Text: unknown = pcall(tostring, Value)

    if not Success or type(Text) ~= "string" then
        return ""
    end

    return string.match(string.sub(string.gsub(Text, "[%c]", " "), 1, 60), "^%s*(.-)%s*$") or ""
end

function Env.Executor(): (string, string)
    local Identify: any = Env.Find("identifyexecutor")
    local Success: boolean, Name: any, Version: any = Safe.Call(Identify)

    Name = Success and type(Name) == "string" and Label(Name) or ""

    if Name == "" then
        return "Unknown executor", ""
    end

    return Name, Version ~= nil and Label(Version) or ""
end

return Env
