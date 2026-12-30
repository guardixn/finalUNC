local Env = require("@finalUNC/Shared/Env")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Identity = {}

local GameIdentity: number, FullIdentity: number = 2, 8

function Identity.Read(): number?
    local Success: boolean, Number: unknown = pcall((Env.Find("getthreadidentity")))

    return Success and type(Number) == "number" and Number or nil
end

function Identity.Write(Number: number): ()
    pcall(Env.Find("setthreadidentity"), Number)
end

function Identity.HasRights(): boolean
    local Success: boolean, Result: boolean = pcall(function(): boolean
        local Gui = Instance.new("ScreenGui")

        Gui.OnTopOfCoreBlur = true

        return Values.TypeOf(Gui) == "Instance" and Gui.OnTopOfCoreBlur
    end)

    return Success and Result == true
end

function Identity.CanReadId(Object: Instance): boolean
    return (pcall(function(): ()
        Object:GetDebugId()
    end))
end

function Identity.CheckRights(Test: Types.Test, HasRight: unknown, What: string): ()
    local Expected: boolean = Identity.CanReadId(Test:Make("Folder"))

    Test:Equal(HasRight, Expected, `Instance:GetDebugId() works in {What}, compared with the thread of the check`)

    if not Expected then
        Test:Note("The thread of this check cannot call Instance:GetDebugId(), so this result says little")
    end
end

local function RunAt(Number: number, Action: () -> ...any): any
    local Old: number? = Identity.Read()

    Identity.Write(Number)

    local Results = table.pack(pcall(Action))

    if Old then
        Identity.Write(Old)
    end

    return Results
end

function Identity.AsGame<T>(Action: () -> T): T?
    local Results: any = {}

    task.spawn(function(): ()
        Results = RunAt(GameIdentity, Action)
    end)

    return Results[1] and Results[2] or nil
end

function Identity.Attempt(Action: () -> (), Seconds: number?, Number: number?): string
    local State: string, Deadline: number = "waiting", os.clock() + (Seconds or 2)
    local Thread: thread = task.spawn(function(): ()
        State = RunAt(Number or FullIdentity, Action)[1] and "returned" or "raised"
    end)

    while State == "waiting" and coroutine.status(Thread) ~= "dead" and os.clock() < Deadline do
        task.wait()
    end

    if State == "waiting" and coroutine.status(Thread) ~= "dead" then
        pcall(task.cancel, Thread)
    end

    return State
end

function Identity.CanGetRights(): boolean
    local Result: boolean = false

    Identity.Attempt(function(): ()
        Result = Identity.HasRights()
    end)

    return Result
end

function Identity.Apart<R...>(Test: Types.TestBase, Action: () -> R..., Watch: (() -> ())?): R...
    local Before: number?, Results: any = Identity.Read(), nil

    task.spawn(function(): ()
        Results = table.pack(pcall(function(): ...any
            return Action()
        end))
    end)

    local IsFinished: boolean = Test:Until(function(): boolean
        return Results ~= nil
    end, 5)

    if Watch and IsFinished then
        Watch()
    end

    if Before and Identity.Read() ~= Before then
        Identity.Write(Before)
    end

    if not IsFinished then
        Test:Fail("the thread that runs the test code", "a thread that finishes", "a thread that never finished")
    end

    if not Results[1] then
        error(Results[2], 0)
    end

    return table.unpack(Results, 2, Results.n)
end

function Identity.Elevated<R...>(Test: Types.TestBase, Action: () -> R...): R...
    return Identity.Apart(Test, function(): R...
        Identity.Write(FullIdentity)

        return Action()
    end)
end

return Identity
