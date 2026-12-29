local Closures = require("@finalUNC/Support/Closures")
local Env = require("@finalUNC/Core/Env")
local Hooks = require("@finalUNC/Support/Hooks")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Threads = {}

local StateFunctions: { string } = { "getgamestate", "getluastate", "getactorthreads" }
local ProvenOthHooks: { [any]: boolean } = {}
local FinallySeconds: number = 0.25
local HasFinally: boolean? = nil

function Threads.OthTarget(Test: Types.Test): any
    return Closures.Wrap(Test, Closures.Echo("Original"))
end

local function RemoveOthHook(Target: any, Original: any): ()
    local Unhook: any = Env.Find("oth.unhook")

    pcall(Unhook, Target, Original)
    pcall(Unhook, Target)
end

function Threads.SetOthTrap(Test: Types.Test): any
    local Hook, Trap = Test:Need("oth.hook"), Hooks.NewTrap()
    local Success: boolean, Original: any = pcall(Hook, Hooks.Method, Trap.Hook)

    Trap.Original = Success and Original
    Trap.During = Trap.Read()
    RemoveOthHook(Hooks.Method, Trap.Original)

    return Trap
end

function Threads.ProveOthHook(Test: Types.Test): ()
    local Hook = Test:Need("oth.hook")

    if not ProvenOthHooks[Hook] then
        local Trap = Threads.SetOthTrap(Test)

        if Trap.During ~= Trap.Answer then
            Test:Skip(
                "oth.hook does not change string.reverse for the VM, so this check proves nothing. See its own result"
            )
        end

        ProvenOthHooks[Hook] = true
    end
end

function Threads.OthHook(Test: Types.Test, Target: any, Action: (...any) -> ...any): any
    local Original = Test:Runs("oth.hook", Test:Need("oth.hook"), Target, Action)

    Test:Defer(function()
        RemoveOthHook(Target, Original)
    end)

    return Test:Type(Original, "function", "the return value of oth.hook")
end

function Threads.HookedTarget(Test: Types.Test): (any, any)
    local Target = Threads.OthTarget(Test)
    local Original = Threads.OthHook(Test, Target, function(): string
        return "Hooked"
    end)

    return Target, Original
end

function Threads.ReadInHook(Test: Types.Test, Read: (Target: any) -> any): any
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
    Test:Defer(function()
        coroutine.close(Thread)
    end)

    return Thread
end

local function WatchEnd(Test: Types.Test, Wait: () -> ()): ({ any }?, string)
    local Result: string, HasEnded: boolean, Report: { any }? = Values.RandomName(), false, nil
    local Thread: thread = task.spawn(function(): string
        pcall(Wait)
        HasEnded = true

        return Result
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

    Test:Until(function(): any
        return Report
    end, FinallySeconds)

    return Report, Result
end

function Threads.CheckFinally(Test: Types.Test, Wait: () -> ()): ()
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

    Test:Type(Report, "table", "the arguments of the function from coroutine.finally")
    Test:Equal(Report[1], "finished", "the first argument")
    Test:Equal(Report[2], Result, "the second argument, which is the result of the thread")
end

function Threads.Mailbox(Test: Types.Test): (any, string)
    local Name: string = Values.RandomName()
    local Folder = Test:Make("Folder", {
        Name = Name,
        Parent = game:GetService("ReplicatedStorage"),
    })

    return Folder, `local Folder = game:GetService("ReplicatedStorage"):FindFirstChild("{Name}")`
end

local function NewHandles(Test: Types.Test): ({ any }, boolean)
    local HasActor: boolean = false
    local Handles: { any } = {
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
            })
        end
    end

    return Handles, HasActor
end

local function StartWith(Test: Types.Test, Handle: any): (boolean, string?)
    local Folder, Source: string = Threads.Mailbox(Test)
    local Success: boolean, Problem: any = pcall(Test.Target, Handle.Value, `{Source} Folder:SetAttribute("Ran", true)`)

    if not Success then
        return false, `the error {tostring(Problem)}`
    end

    return Test:Until(function()
        return Folder:GetAttribute("Ran")
    end, 2), nil
end

function Threads.RunHandle(Test: Types.Test): any
    local Handles: { any }, HasActor: boolean = NewHandles(Test)
    local Refusals: { string } = {}

    for _, v: any in Handles do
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
