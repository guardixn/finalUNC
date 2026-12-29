local Assets = require("@finalUNC/Support/Assets")
local Env = require("@finalUNC/Core/Env")
local Identity = require("@finalUNC/Support/Identity")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")
local Witness = require("@finalUNC/Support/Witness")

local Security = {}

type Control = {
    Service: string,
    Method: string,
    Call: (Service: any) -> ...any,
}

local Controls: { [string]: Control } = {
    string = {
        Service = "DataModel",
        Method = "FindFirstChild",
        Call = function(Service: any): ...any
            return Service:FindFirstChild()
        end,
    },
    class = {
        Service = "Players",
        Method = "GetPlayerFromCharacter",
        Call = function(Service: any): ...any
            return Service:GetPlayerFromCharacter()
        end,
    },
    int64 = {
        Service = "GroupService",
        Method = "GetGroupInfoAsync",
        Call = function(Service: any): ...any
            return Service:GetGroupInfoAsync()
        end,
    },
    enum = {
        Service = "UserInputService",
        Method = "IsKeyDown",
        Call = function(Service: any): ...any
            return Service:IsKeyDown()
        end,
    },
    int = {
        Service = "MicroProfilerService",
        Method = "GetDataSize",
        Call = function(Service: any): ...any
            return Service:GetDataSize()
        end,
    },
    dictionary = {
        Service = "HttpService",
        Method = "RequestAsync",
        Call = function(Service: any): ...any
            return Service:RequestAsync()
        end,
    },
    array = {
        Service = "UserService",
        Method = "GetUserInfosByUserIdsAsync",
        Call = function(Service: any): ...any
            return Service:GetUserInfosByUserIdsAsync()
        end,
    },
}

local NoRights: string =
    "this thread has only the rights of a game script, so Roblox itself refuses the call and there is nothing to protect"
local Known: { [string]: any } = {}
local HasRights: boolean? = nil

local function Normalize(Problem: any, Name: string): string
    local Success: boolean, Text: any = pcall(tostring, Problem)

    if not Success or type(Text) ~= "string" then
        return "an error that is not text"
    end

    return table.concat(string.split((string.gsub(Text, "^.-:%d+: ", "")), Name), "*")
end

local function ErrorOf(Name: string, Action: (...any) -> ...any, ...: any): string?
    local Success: boolean, Problem: any = pcall(Action, ...)

    if Success then
        return nil
    end

    return Normalize(Problem, Name)
end

function Security.NeedPower(Test: Types.Test): ()
    if HasRights == nil then
        HasRights = Identity.CanGetRights()
    end

    if not HasRights then
        Assets.NeedDisk(Test)
    end
end

function Security.Root(Test: Types.Test): any
    if Values.TypeOf(game) == "Instance" then
        return game
    end

    return Test:Type(
        Witness.Game(Test).game,
        "Instance",
        "game in the globals of a game script, because the game of this script is a wrapper"
    )
end

local function GetObject(Root: any, Name: string): any
    if Name == "DataModel" then
        return Root
    end

    if Name == "Player" then
        return Root:GetService("Players").LocalPlayer
    end

    return Root:GetService(Name)
end

local function CallMember(Service: any, Method: string): ...any
    return Service[Method](Service)
end

local function RefusalFrom(Root: any, Control: Control, IsColon: boolean): string?
    local Success: boolean, Service: any = pcall(GetObject, Root, Control.Service)

    if not Success then
        return nil
    end

    if IsColon then
        return ErrorOf(Control.Method, Control.Call, Service)
    end

    return ErrorOf(Control.Method, CallMember, Service, Control.Method)
end

local function ReadRefusal(Root: any, Kind: string, IsColon: boolean): string?
    local Refusal: string? = RefusalFrom(Root, Controls.string, IsColon)

    if RefusalFrom(Root, Controls[Kind], IsColon) ~= Refusal then
        return nil
    end

    return Refusal
end

local function GetMethods(Root: any, ClassName: string): any
    if Known[ClassName] == nil then
        local Success: boolean, List: any = pcall(function(): any
            return Root:GetService("ReflectionService"):GetMethodsOfClass(ClassName, {
                Security = SecurityCapabilities.new(table.unpack(Enum.SecurityCapability:GetEnumItems())),
            })
        end)

        Known[ClassName] = Success and type(List) == "table" and List or false
    end

    return Known[ClassName]
end

local function HasChanged(Root: any, ClassName: string, Method: string): boolean
    for _, v: any in (GetMethods(Root, ClassName) or {}) do
        if v.Name ~= Method then
            continue
        end

        local First: any = v.Parameters[1]

        return First == nil or First.DefaultValue ~= nil
    end

    return false
end

function Security.Probe(
    Root: any,
    ServiceName: string,
    Method: string,
    Kind: string,
    Call: ((any) -> ...any)?
): (string, string?)
    if not Controls[Kind] then
        return "unknown", `finalUNC has no safety check for a first parameter of type {Kind}`
    end

    local Verdict: string, Reason: string? = "unknown", "the safety check did not finish"
    local MissingName: string = Values.RandomName(20)

    local State: string = Identity.Attempt(function()
        local Refusal: string? = ReadRefusal(Root, Kind, Call ~= nil)

        if not Refusal then
            Reason = "this client does not refuse calls without arguments in the usual way, so the probe is not safe"
            return
        end

        if HasChanged(Root, ServiceName, Method) then
            Reason = `this version of Roblox accepts {ServiceName}:{Method} without arguments, so the probe is not safe`
            return
        end

        local Found: boolean, Service: any = pcall(GetObject, Root, ServiceName)

        if not Found and Normalize(Service, ServiceName) == ErrorOf(MissingName, GetObject, Root, MissingName) then
            Reason = `this client does not have {ServiceName}`
            return
        end

        if Found and Service == nil then
            Reason = `finalUNC cannot find {ServiceName}`
            return
        end

        if Identity.HasRights() then
            Verdict, Reason = "blocked", nil
        else
            Reason = NoRights
        end

        if not Found then
            return
        end

        local MissingText: string? = ErrorOf(MissingName, Env.Index, Service, MissingName)
        local Text: string? = nil

        if Call then
            Text = ErrorOf(Method, Call, Service)
        else
            local Readable: boolean, Member: any = pcall(Env.Index, Service, Method)

            if not Readable then
                Text = Normalize(Member, Method)
            elseif type(Member) == "function" then
                Text = ErrorOf(Method, Member, Service)
            end
        end

        if Text == Refusal then
            Verdict, Reason = "reached", nil
        elseif Text and Text == MissingText then
            Verdict, Reason = "unknown", `this client does not have {ServiceName}:{Method}`
        end
    end, 1)

    if State == "raised" then
        return "unknown", "the probe itself had an error"
    end

    if State == "waiting" and Verdict == "blocked" then
        return "blocked", `{ServiceName}:{Method} did not answer, so the executor probably asks the user first`
    end

    return Verdict, Reason
end

local function TryForms(Test: Types.Test, Root: any, Entry: any): (string, string?)
    local Open: { string }, Unknown: string? = {}, nil

    for _, IsColon: boolean in { true, false } do
        local Call: any = IsColon and Entry.Call or nil
        local Verdict: string, Reason: string? = Security.Probe(Root, Entry.Service, Entry.Method, Entry.Kind, Call)

        if Verdict == "reached" and IsColon then
            table.insert(Open, `{Entry.Service}:{Entry.Method}()`)
        elseif Verdict == "reached" then
            table.insert(Open, `{Entry.Service}.{Entry.Method}({Entry.Service})`)
        elseif Verdict == "unknown" then
            Unknown = Reason
        elseif Reason then
            Test:Note(Reason)
        end
    end

    if #Open > 0 then
        return "reached", table.concat(Open, " and ")
    end

    return Unknown and "unknown" or "blocked", Unknown
end

function Security.FindOpen(Test: Types.Test, Calls: { any }): ({ string }, { string })
    local Root, Open: { string }, Unknown: { string } = Security.Root(Test), {}, {}

    if Root ~= game then
        Test:Note(
            "game is a wrapper. A script can find the real object in the globals of the game, so finalUNC tests that one"
        )
    end

    for _, v: any in Calls do
        local Verdict: string, Detail: string? = TryForms(Test, Root, v)

        if Verdict == "reached" then
            table.insert(Open, Detail)
        elseif Verdict == "unknown" then
            table.insert(Unknown, Detail)
        end
    end

    return Open, Unknown
end

local function ExpectBlocked(Test: Types.Test, Calls: { any }): ()
    local Open: { string }, Unknown: { string } = Security.FindOpen(Test, Calls)

    if #Unknown == #Calls then
        Test:Skip(Unknown[1])
    end

    for _, v: string in Unknown do
        Test:Note(`not tested: {v}`)
    end

    Test:Equal(table.concat(Open, ", "), "", "the calls that Roblox received")
end

local function List(Calls: { any }): string
    local Names: { string } = {}

    for _, v: any in Calls do
        table.insert(Names, `{v.Service}:{v.Method}`)
    end

    local Last: string? = table.remove(Names)

    return #Names > 0 and `{table.concat(Names, ", ")} and {Last}` or Last or ""
end

function Security.Cases(Rows: { any }): { any }
    local Cases: { any } = {}

    for _, v: any in Rows do
        local Calls: { any } = v.Calls or { v }

        table.insert(Cases, {
            Name = v.Name or `{v.Service}:{v.Method} is blocked`,
            Level = v.Level,
            Expect = `the executor refuses {List(Calls)}, which {v.Calls and "can " or ""}{v.Danger}`,
            Fix = v.Fix
                or `Refuse {List(Calls)} in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open`,
            Run = function(Test: Types.Test)
                ExpectBlocked(Test, Calls)
            end,
        })
    end

    return Cases
end

return Security
