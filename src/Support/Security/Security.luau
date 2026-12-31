local Assets = require("@finalUNC/Support/Files/Assets")
local Env = require("@finalUNC/Shared/Env")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

export type Verdict = "blocked" | "reached" | "unknown"
export type Kind = "string" | "class" | "int64" | "enum" | "int" | "dictionary" | "array" | "bool"
export type Call = (Service: any) -> ()
export type Find = (Root: DataModel, Name: string) -> Instance?

export type Method = {
    Service: string,
    Method: string,
    Kind: Kind,
    read Call: Call?,
    read Find: Find?,
}

export type MethodRow = {
    Service: string,
    Method: string,
    Kind: Kind,
    Call: Call,
    read Find: Find?,
    Level: Types.Level,
    Danger: string,
}

export type GroupRow = {
    Name: string,
    Level: Types.Level,
    Danger: string,
    Fix: string?,
    Calls: { Method },
}

type Answer = {
    Verdict: Verdict,
    Reason: string?,
}

local Security = {}

local Controls: { [Kind]: Method } = {
    string = {
        Service = "DataModel",
        Method = "FindFirstChild",
        Kind = "string",
        Call = function(Service: any): ()
            Service:FindFirstChild()
        end,
    },
    class = {
        Service = "Players",
        Method = "GetPlayerFromCharacter",
        Kind = "class",
        Call = function(Service: any): ()
            Service:GetPlayerFromCharacter()
        end,
    },
    int64 = {
        Service = "GroupService",
        Method = "GetGroupInfoAsync",
        Kind = "int64",
        Call = function(Service: any): ()
            Service:GetGroupInfoAsync()
        end,
    },
    enum = {
        Service = "UserInputService",
        Method = "IsKeyDown",
        Kind = "enum",
        Call = function(Service: any): ()
            Service:IsKeyDown()
        end,
    },
    int = {
        Service = "MicroProfilerService",
        Method = "GetDataSize",
        Kind = "int",
        Call = function(Service: any): ()
            Service:GetDataSize()
        end,
    },
    dictionary = {
        Service = "HttpService",
        Method = "RequestAsync",
        Kind = "dictionary",
        Call = function(Service: any): ()
            Service:RequestAsync()
        end,
    },
    array = {
        Service = "UserService",
        Method = "GetUserInfosByUserIdsAsync",
        Kind = "array",
        Call = function(Service: any): ()
            Service:GetUserInfosByUserIdsAsync()
        end,
    },
    bool = {
        Service = "HumanoidDescription",
        Method = "GetAccessories",
        Kind = "bool",
        Call = function(Service: any): ()
            Service:GetAccessories()
        end,
    },
}

local NoRights: string =
    "this thread has only the rights of a game script, so Roblox itself refuses the call and there is nothing to protect"
local Known: { [string]: { ReflectedMethod } } = {}
local HasRights: boolean? = nil

local function Normalize(Problem: unknown, Name: string): string
    local Success: boolean, Text: unknown = pcall(tostring, Problem)

    if not Success or type(Text) ~= "string" then
        return "an error that is not text"
    end

    return table.concat(string.split((string.gsub(Text, "^.-:%d+: ", "")), Name), "*")
end

local function ErrorOf(Name: string, Action: (...any) -> ...any, ...: unknown): string?
    local Success: boolean, Problem: unknown = pcall(Action, ...)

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

function Security.Root(Test: Types.Test): DataModel
    if Values.TypeOf(game) == "Instance" then
        return game
    end

    local Root: DataModel = Witness.Game(Test).game

    Test:Type(Root, "Instance", "game in the globals of a game script, because the game of this script is a wrapper")

    return Root
end

local function GetObject(Root: DataModel, Name: string): Instance?
    if Name == "DataModel" then
        return Root
    end

    if Name == "Player" then
        return Root:GetService("Players").LocalPlayer
    end

    if Name == "HumanoidDescription" then
        return Instance.new("HumanoidDescription")
    end

    return Root:GetService(Name)
end

local function CallMember(Service: any, Method: string): ()
    Service[Method](Service)
end

local function RefusalFrom(Root: DataModel, Control: Method, IsColon: boolean): string?
    local Success: boolean, Service: Instance? = pcall(GetObject, Root, Control.Service)

    if not Success then
        return nil
    end

    if IsColon and Control.Call then
        return ErrorOf(Control.Method, Control.Call, Service)
    end

    return ErrorOf(Control.Method, CallMember, Service, Control.Method)
end

local function ReadRefusal(Root: DataModel, Kind: Kind, IsColon: boolean): string?
    local Refusal: string? = RefusalFrom(Root, Controls.string, IsColon)

    if RefusalFrom(Root, Controls[Kind], IsColon) ~= Refusal then
        return nil
    end

    return Refusal
end

local function GetMethods(Root: DataModel, ClassName: string): { ReflectedMethod }
    if not Known[ClassName] then
        local Success: boolean, List: { ReflectedMethod } = pcall(function(): { ReflectedMethod }
            return Root:GetService("ReflectionService"):GetMethodsOfClass(ClassName, {
                Security = SecurityCapabilities.new(table.unpack(Enum.SecurityCapability:GetEnumItems())),
            })
        end)

        Known[ClassName] = Success and type(List) == "table" and List or {}
    end

    return Known[ClassName]
end

local function AcceptsNothing(Root: DataModel, Target: Method): boolean
    for _, v: ReflectedMethod in GetMethods(Root, Target.Service) do
        if v.Name ~= Target.Method then
            continue
        end

        local First = v.Parameters[1]

        return First == nil or First.DefaultValue ~= nil
    end

    return false
end

local function FindService(Root: DataModel, Name: string, Find: Find): (Instance?, string?)
    local Found: boolean, Service: Instance? = pcall(Find, Root, Name)
    local Missing: string = Values.RandomName(20)

    if not Found and Normalize(Service, Name) == ErrorOf(Missing, Find, Root, Missing) then
        return nil, `this client does not have {Name}`
    elseif Found and not Service then
        return nil, `finalUNC cannot find {Name}`
    end

    return Found and Service or nil, nil
end

local function ReadAnswer(Service: Instance, Target: Method): string?
    if Target.Call then
        return ErrorOf(Target.Method, Target.Call, Service)
    end

    local Success: boolean, Member: any = pcall(Env.Index, Service, Target.Method)

    if not Success then
        return Normalize(Member, Target.Method)
    end

    return type(Member) == "function" and ErrorOf(Target.Method, Member, Service) or nil
end

local function TryCall(Root: DataModel, Target: Method, Answer: Answer): ()
    local Refusal: string? = ReadRefusal(Root, Target.Kind, Target.Call ~= nil)

    if not Refusal then
        Answer.Reason = "this client does not refuse calls without arguments in the usual way, so the probe is not safe"
        return
    elseif AcceptsNothing(Root, Target) then
        Answer.Reason =
            `this version of Roblox accepts {Target.Service}:{Target.Method} without arguments, so the probe is not safe`
        return
    end

    local Service: Instance?, Problem: string? = FindService(Root, Target.Service, Target.Find or GetObject)

    if Problem then
        Answer.Reason = Problem
        return
    end

    if Identity.HasRights() then
        Answer.Verdict, Answer.Reason = "blocked", nil
    else
        Answer.Reason = NoRights
    end

    if not Service then
        return
    end

    local Missing: string = Values.RandomName(20)
    local MissingText: string?, Text: string? =
        ErrorOf(Missing, Env.Index, Service, Missing), ReadAnswer(Service, Target)

    if Text == Refusal then
        Answer.Verdict, Answer.Reason = "reached", nil
    elseif Text and Text == MissingText then
        Answer.Verdict, Answer.Reason = "unknown", `this client does not have {Target.Service}:{Target.Method}`
    end
end

function Security.Probe(Root: DataModel, Target: Method): (Verdict, string?)
    local Answer: Answer = {
        Verdict = "unknown",
        Reason = "the safety check did not finish",
    }

    local State: string = Identity.Attempt(function(): ()
        TryCall(Root, Target, Answer)
    end, 1)

    if State == "raised" then
        return "unknown", "the probe itself had an error"
    end

    if State == "waiting" and Answer.Verdict == "blocked" then
        return "blocked",
            `{Target.Service}:{Target.Method} did not answer, so the executor probably asks the user first`
    end

    return Answer.Verdict, Answer.Reason
end

local function ProbeAsField(Root: DataModel, Target: Method): (Verdict, string?)
    return Security.Probe(Root, {
        Service = Target.Service,
        Method = Target.Method,
        Kind = Target.Kind,
    })
end

local function TryForms(Test: Types.Test, Root: DataModel, Target: Method): (Verdict, string?)
    local Open: { string }, Unknown: string? = {}, nil
    local Forms: { { Text: string, Probe: (Root: DataModel, Target: Method) -> (Verdict, string?) } } = {
        { Text = `{Target.Service}:{Target.Method}()`, Probe = Security.Probe },
        { Text = `{Target.Service}.{Target.Method}({Target.Service})`, Probe = ProbeAsField },
    }

    for _, v in Forms do
        local Verdict: Verdict, Reason: string? = v.Probe(Root, Target)

        if Verdict == "reached" then
            table.insert(Open, v.Text)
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

function Security.FindOpen(Test: Types.Test, Calls: { Method }): ({ string }, { string })
    local Root: DataModel, Open: { string }, Unknown: { string } = Security.Root(Test), {}, {}

    if Root ~= game then
        Test:Note(
            "game is a wrapper. A script can find the real object in the globals of the game, so finalUNC tests that one"
        )
    end

    for _, v: Method in Calls do
        local Verdict: Verdict, Detail: string? = TryForms(Test, Root, v)

        if Verdict == "reached" and Detail then
            table.insert(Open, Detail)
        elseif Verdict == "unknown" and Detail then
            table.insert(Unknown, Detail)
        end
    end

    return Open, Unknown
end

local function ExpectBlocked(Test: Types.Test, Calls: { Method }): ()
    local Open: { string }, Unknown: { string } = Security.FindOpen(Test, Calls)

    if #Unknown == #Calls then
        Test:Skip(Unknown[1])
    end

    for _, v: string in Unknown do
        Test:Note(`not tested: {v}`)
    end

    Test:Equal(table.concat(Open, ", "), "", "the calls that Roblox received")
end

local function List(Calls: { Method }): string
    local Text: string = ""

    for Position: number, v: Method in Calls do
        local Join: string = Position == 1 and "" or Position == #Calls and " and " or ", "

        Text ..= `{Join}{v.Service}:{v.Method}`
    end

    return Text
end

function Security.FunctionBytecode(Test: Types.Test): string
    local Success: boolean, Bytecode: unknown = pcall(Test:Need("getfunctionbytecode"), function(): number
        return 1
    end)

    if Success and type(Bytecode) == "string" and Bytecode ~= "" then
        return Bytecode
    end

    return Test:Skip("getfunctionbytecode gives no bytecode for a simple function")
end

function Security.NewGroup(Row: GroupRow): Types.Case
    local Names: string = List(Row.Calls)

    return {
        Name = Row.Name,
        Level = Row.Level,
        Expect = `the executor refuses {Names}, which can {Row.Danger}`,
        Fix = Row.Fix
            or `Refuse {Names} in both __namecall and __index, in native code, before the arguments are read. A block in only one of the two leaves the other call form open`,
        Run = function(Test: Types.Test): ()
            ExpectBlocked(Test, Row.Calls)
        end,
    }
end

function Security.NewCase(Row: MethodRow): Types.Case
    local Case: Types.Case = Security.NewGroup({
        Name = `{Row.Service}:{Row.Method} is blocked`,
        Level = Row.Level,
        Danger = Row.Danger,
        Calls = { Row },
    })

    Case.Expect = `the executor refuses {Row.Service}:{Row.Method}, which {Row.Danger}`

    return Case
end

return Security
