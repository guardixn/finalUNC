local GameModules: {[string]: any} = Import("Support/GameModules")
local Lobby: {[string]: any} = Import("Support/Lobby")
local Values: {[string]: any} = Import("Core/Values")

local Witness: {[string]: any} = {}

local MostModules: number = 20
local TextMethods: {string} = {"byte", "format", "packsize", "rep"}
local FrameMethods: {string} = {
    "restoreRotationType",
    "setRotationTypeOverride",
    "restoreMouseBehavior",
    "setMouseBehaviorOverride",
    "OnRenderStepped",
    "Update"
}

local Places: {[string]: boolean} = {
    CoreGui = true,
    CorePackages = true,
    Players = true,
    ReplicatedFirst = true,
    ReplicatedStorage = true,
    StarterGui = true,
    StarterPlayer = true,
    Workspace = true
}

local Globals: any, OwnSource: string = nil, ""
local HasProvenCaller: boolean = false
local WaitingCalls: {any}, Patches: {any} = {}, {}

local function FrameModule(): any
    local Module: any, Loader: any = GameModules.PlayerModule()

    if not Loader then
        return nil
    end

    local Camera: any = Module:FindFirstChild("CameraModule")

    return Camera and Camera:FindFirstChild("CameraUtils") or Module:FindFirstChild("ControlModule")
end

local function IsReal(Candidate: any): boolean
    for _, v: string in TextMethods do
        if Candidate.string[v] ~= ("")[v] then
            return false
        end
    end

    for _, v: any in {game, game.ChildAdded, newproxy(true), {}, IsReal} do
        if Candidate.typeof(v) ~= Values.TypeOf(v) then
            return false
        end
    end

    local Info: any = Candidate.debug.info

    return Values.TypeOf(Candidate.game) == "Instance"
        and Info(1, "f") == IsReal
        and Info(IsReal, "s") == Info(1, "s")
        and Info(Candidate.typeof, "s") == "[C]"
end

local function FromCaller(): {any}
    local Caller: any, Space: any = Lobby.Find("Shared", "Objects.Caller"), nil

    if Caller then
        Caller:Invoke("Call", function(): ()
            Space = getfenv(0)
        end)
    end

    return {Space}
end

local function FromModule(Module: any): {any}
    local Found: {any} = {}

    for Position: number, v: any in GameModules.Functions(Module and GameModules.Require(Module)) do
        Found[Position] = getfenv(v)
    end

    return Found
end

local function FromKnownModule(): {any}
    return FromModule(Lobby.Find("Shared", "Modules.Loaded") or FrameModule())
end

local function FromLoadedModules(Test: any): {any}
    local Found: {any} = {}

    for Position: number, Module: any in GameModules.Loaded(Test) do
        if Position > MostModules then
            break
        end

        for _, v: any in FromModule(Module) do
            table.insert(Found, v)
        end
    end

    return Found
end

function Witness.Game(Test: any): any
    if Globals then
        return Globals
    end

    local IsImitated: boolean = false

    for _, Read: any in {FromCaller, FromKnownModule, FromLoadedModules} do
        for _, v: any in Read(Test) do
            local Success: boolean, Result: any = pcall(IsReal, v)

            if Success and Result == true then
                Globals, OwnSource = v, v.debug.info(1, "s")

                return v
            end

            IsImitated = true
        end
    end

    if IsImitated and Lobby.Exists() then
        Test:Fail("the globals of a game script", "the functions of Roblox", "other functions, so the executor imitates the game")
    end

    return Test:Unproven("no script of this game shows its globals, and this check looks at the result from there")
end

function Witness.IsNative(Game: any, Function: any): boolean
    return Game.type(Function) == "function" and Game.debug.info(Function, "s") == "[C]"
end

function Witness.Stack(Game: any, Thread: thread?): {string}
    local Info: any, Sources: {string} = Game.debug.info, {}
    local Level: number = Thread and 0 or 2

    while true do
        local Source: string? = nil

        if Thread then
            Source = Info(Thread, Level, "s")
        else
            Source = Info(Level, "s")
        end

        if not Source then
            return Sources
        end

        Sources[#Sources + 1] = Source
        Level += 1
    end
end

function Witness.IsGameSource(Source: string): boolean
    return Source ~= OwnSource and Places[string.match(Source, "^(%w+)%.") or ""] == true
end

local function CalledByGame(Stack: {string}): boolean
    for _, v: string in Stack do
        if v ~= "[C]" and v ~= OwnSource then
            return Witness.IsGameSource(v)
        end
    end

    return false
end

function Witness.StartsInGame(Stack: {string}): boolean
    for Position: number = #Stack, 1, -1 do
        if Stack[Position] ~= "[C]" then
            return Witness.IsGameSource(Stack[Position])
        end
    end

    return false
end

local function FindCaller(Test: any): any
    local Game: any, Caller: any = Witness.Game(Test), Lobby.Find("Shared", "Objects.Caller")

    if not Caller or HasProvenCaller then
        return Caller
    end

    local Stack: {string} = {}

    Test:Type(Caller, "Instance", "the BindableFunction Caller of the lobby")
    Caller:Invoke("Call", function(): ()
        Stack = Witness.Stack(Game)
    end)

    if not CalledByGame(Stack) then
        local What: string = "the scripts on the stack when a game script calls a function of this check"

        Test:Fail(What, "only this script and the game script", table.concat(Stack, ", "))
    end

    HasProvenCaller = true

    return Caller
end

local function RemovePatches(): ()
    for _, v: any in Patches do
        if rawget(v.Functions, v.Name) == v.New then
            rawset(v.Functions, v.Name, v.Old)
        end
    end

    table.clear(Patches)
end

local function RunWaitingCalls(): ()
    local Calls: {any} = WaitingCalls

    WaitingCalls = {}
    RemovePatches()

    for _, v: any in Calls do
        v.Results = table.pack(pcall(v.Action))
    end
end

local function AddPatches(Game: any, Functions: any): ()
    for _, Name: string in FrameMethods do
        local Original: any = Functions[Name]

        if type(Original) ~= "function" then
            continue
        end

        local function New(...: any): ...any
            if #WaitingCalls > 0 and Witness.StartsInGame(Witness.Stack(Game)) then
                RunWaitingCalls()
            end

            return Original(...)
        end

        table.insert(Patches, {
            Functions = Functions,
            Name = Name,
            Old = rawget(Functions, Name),
            New = New
        })
        rawset(Functions, Name, New)
    end
end

local function StopWaiting(Call: any): ()
    local Position: number? = table.find(WaitingCalls, Call)

    if Position then
        table.remove(WaitingCalls, Position)
    end

    if #WaitingCalls == 0 then
        RemovePatches()
    end
end

local function RunInFrame(Test: any, Game: any, Action: () -> ...any): any
    local Module: any, Call: any = FrameModule(), {
        Action = Action
    }

    if #Patches == 0 then
        local Functions: any = Module and GameModules.Require(Module)

        if type(Functions) == "table" and not table.isfrozen(Functions) then
            AddPatches(Game, Functions)
        end
    end

    if #Patches == 0 then
        return nil
    end

    table.insert(WaitingCalls, Call)
    Test:Defer(function(): ()
        StopWaiting(Call)
    end)
    Test:Until(function(): any
        return Call.Results
    end, 2)
    StopWaiting(Call)

    return Call.Results
end

function Witness.Run(Test: any, Action: (...any) -> ...any, ...: any): ...any
    local Game: any, Caller: any = Witness.Game(Test), FindCaller(Test)

    if Caller then
        return Caller:Invoke("Call", Action, ...)
    end

    local Arguments: any = table.pack(...)
    local Results: any = RunInFrame(Test, Game, function(): ...any
        return Action(table.unpack(Arguments, 1, Arguments.n))
    end)

    if not Results then
        Test:Unproven("no script of this game calls a function for the check")
    elseif not Results[1] then
        error(Results[2], 0)
    end

    return table.unpack(Results, 2, Results.n)
end

function Witness.Index(Test: any, Object: any, Key: string): any
    local Caller: any = FindCaller(Test)

    if not Caller then
        Test:Unproven("no script of this game reads an object for the check")
    end

    return Caller:Invoke("Index", Object, Key)
end

function Witness.Listen(Test: any): (() -> (), (number?) -> boolean)
    local Game: any, WasHeard: boolean = Witness.Game(Test), false

    local function Mark(): ()
        WasHeard = WasHeard or Witness.StartsInGame(Witness.Stack(Game))
    end

    local function Wait(Seconds: number?): boolean
        return Test:Until(function(): boolean
            return WasHeard
        end, Seconds or 1)
    end

    return Mark, Wait
end

return Witness