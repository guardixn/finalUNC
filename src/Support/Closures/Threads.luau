local Closures = require("@finalUNC/Support/Closures/Closures")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Function = ExecutorTypes.Function

type Handle = {
    Name: string,
    Value: unknown,
    IsOwn: boolean,
}

local Threads = {}

local StateFunctions: { string } = { "getgamestate", "getluastate", "getactorthreads" }
local ProvenOthHooks: { [Function]: boolean } = {}
local FinallySeconds: number = 0.25
local HasFinally: boolean? = nil

function Threads.OthTarget(Test: Types.Test): Function
    return Closures.Wrap(Test, Closures.Echo("Original"))
end

local function RemoveOthHook(Target: Function, Original: unknown): ()
    local Unhook: any = Env.Find("oth.unhook")

    pcall(Unhook, Target, Original)
    pcall(Unhook, Target)
end

function Threads.TryOthTrap(Test: Types.Test): (Hooks.Trap, unknown, unknown)
    local Hook: Function, Trap = Test:Need("oth.hook"), Hooks.NewTrap()
    local Success: boolean, Result: any = pcall(Hook, Hooks.Method, Trap.Hook)
    local Original: Function? = Success and type(Result) == "function" and Result or nil

    Trap.SetOriginal(Original)

    local During = Trap.Read()

    RemoveOthHook(Hooks.Method, Original)

    return Trap, During, Original
end

function Threads.ProveOthHook(Test: Types.Test): ()
    local Hook = Test:Need("oth.hook")

    if ProvenOthHooks[Hook] then
        return
    end

    local Trap, During = Threads.TryOthTrap(Test)

    if During ~= Trap.Answer then
        Test:Skip(
            "oth.hook does not change string.reverse for the VM, so this check proves nothing. See its own result"
        )
    end

    ProvenOthHooks[Hook] = true
end

function Threads.OthHook(Test: Types.Test, Target: Function, Action: Function): Function
    local Original = Test:Runs("oth.hook", Test:Need("oth.hook"), Target, Action)

    Test:Defer(function(): ()
        RemoveOthHook(Target, Original)
    end)

    return Test:Type(Original, "function", "the return value of oth.hook")
end

function Threads.HookedTarget(Test: Types.Test): (Function, Function)
    local Target = Threads.OthTarget(Test)
    local Original = Threads.OthHook(Test, Target, function(): string
        return "Hooked"
    end)

    return Target, Original
end

function Threads.ReadInHook(Test: Types.Test, Read: (Target: Function) -> any): any
    local Target, Seen: any = Threads.OthTarget(Test), nil

    Threads.OthHook(Test, Target, function(): ()
        Seen = Read(Target)
    end)
    Target()

    return Seen
end

function Threads.NewThread(Test: Types.Test): thread
    local Thread: thread = coroutine.create(function(): any
        return coroutine.yield("First")
    end)

    coroutine.resume(Thread)
    Test:Defer(function(): ()
        coroutine.close(Thread)
    end)

    return Thread
end

function Threads.FindScript(Test: Types.Test, List: unknown, Script: Instance): thread?
    local Game, Source: string = Witness.Game(Test), Script:GetFullName()

    for _, v: unknown in next, Test:Type(List, "table", "the return value") do
        if type(v) == "thread" and table.find(Witness.Stack(Game, v), Source) then
            return v
        end
    end

    return nil
end

local function WatchEnd(Test: Types.Test, Wait: Function): ({ any }?, string)
    local Result: string, HasEnded: boolean, Report: { any }? = Values.RandomName(), false, nil
    local Thread: thread = task.spawn(function(): string
        pcall(Wait)
        HasEnded = true

        return Result
    end)

    Test:Defer(function(): ()
        pcall(task.cancel, Thread)
    end)

    if HasEnded then
        Test:Skip("the call did not wait, so its thread ended before the check could watch it")
    end

    Test:Has("coroutine.finally")(Thread, function(...: any): ()
        Report = { ... }
    end)

    if not Test:Until(function(): boolean
        return HasEnded
    end, 15) then
        Test:Skip("the call did not return in 15 seconds")
    end

    Test:Until(function(): unknown
        return Report
    end, FinallySeconds)

    return Report, Result
end

function Threads.CheckFinally(Test: Types.Test, Wait: Function): ()
    if not Test:Has("coroutine.finally") then
        Test:Skip("this version of Roblox has no coroutine.finally")
    end

    if HasFinally == nil then
        HasFinally = WatchEnd(Test, task.wait) ~= nil
    end

    if not HasFinally then
        Test:Skip("this version of Roblox does not call the function of coroutine.finally for its own threads")
    end

    local Report, Result: string = WatchEnd(Test, Wait)
    local Arguments = Test:Type(Report, "table", "the arguments of the function from coroutine.finally")

    Test:Equal(Arguments[1], "finished", "the first argument")
    Test:Equal(Arguments[2], Result, "the second argument, which is the result of the thread")
end

function Threads.Mailbox(Test: Types.Test): (Folder, string)
    local Name: string = Values.RandomName()
    local Folder = Test:Make("Folder", {
        Name = Name,
        Parent = game:GetService("ReplicatedStorage"),
    })

    return Folder, `local Folder = game:GetService("ReplicatedStorage"):FindFirstChild("{Name}")`
end

local function NewHandles(Test: Types.Test): ({ Handle }, boolean)
    local HasActor: boolean = false
    local Handles: { Handle } = {
        {
            Name = "a thread of the script",
            Value = Threads.NewThread(Test),
            IsOwn = true,
        },
    }

    for _, v: string in StateFunctions do
        local Success: boolean, Value: any = pcall((Env.Find(v)))

        if Success and v == "getactorthreads" and type(Value) == "table" then
            Value = select(2, next(Value))
            HasActor = Value ~= nil
        end

        if Success and Value ~= nil then
            table.insert(Handles, {
                Name = `a value from {v}`,
                Value = Value,
                IsOwn = false,
            })
        end
    end

    return Handles, HasActor
end

local function StartWith(Test: Types.Test, Handle: Handle): (boolean, string?)
    local Folder, Source: string = Threads.Mailbox(Test)
    local Success: boolean, Problem: unknown =
        pcall(Test.Target, Handle.Value, `{Source} Folder:SetAttribute("Ran", true)`)

    if not Success then
        return false, `the error {tostring(Problem)}`
    end

    return Test:Until(function(): unknown
        return Folder:GetAttribute("Ran")
    end, 2), nil
end

function Threads.RunHandle(Test: Types.Test): Handle
    local Handles: { Handle }, HasActor: boolean = NewHandles(Test)
    local Refusals: { string } = {}

    for _, v: Handle in Handles do
        local IsRunning: boolean, Refusal: string? = StartWith(Test, v)

        if IsRunning then
            Test:Note(`{Test.TargetName} accepted {v.Name}`)
            return v
        end

        if Refusal then
            table.insert(Refusals, Refusal)
        end
    end

    if #Refusals == #Handles and not HasActor then
        Test:Note(`the last result was {Refusals[#Refusals]}`)
        Test:Skip(`{Test.TargetName} refused each handle, and this game has no Actor thread to try`)
    end

    return Test:Fail("the attribute that the source sets", "true", Refusals[#Refusals] or "no call ran the source")
end

return Threads
