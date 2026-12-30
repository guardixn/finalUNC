local Instances = require("@finalUNC/Support/Instances/Instances")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getrendersteppedlist">
type Action = (DeltaTime: number) -> ()
type Entry = {
    Name: string,
    Priority: number,
    Function: Action?,
    Thread: thread?,
}

local function NewAction(): Action
    local Total: number = 0

    return function(DeltaTime: number): ()
        Total += DeltaTime
    end
end

local function Bind(Test: Test, Priority: number): (Action, string)
    local RunService = Instances.Real(Test, game:GetService("RunService"))
    local Action, Name: string = NewAction(), Test:Random()

    RunService:BindToRenderStep(Name, Priority, Action)
    Test:Defer(function(): ()
        RunService:UnbindFromRenderStep(Name)
    end)

    return Action, Name
end

local function Find(Test: Test, Action: Action): Entry?
    local List = Test:Type(Test:Runs("getrendersteppedlist", Test.Target), "table", "the return value")

    for _, v: Entry in List do
        if Test:Type(v, "table", "an entry of the list").Function == Action then
            return v
        end
    end

    return nil
end

local function WaitFor(Test: Test, Action: Action): Entry
    Test:Until(function(): unknown
        return Find(Test, Action)
    end)

    return Find(Test, Action)
        or Test:Fail("the list", "an entry whose Function is the bound function", "a list without it")
end

local Definition: Types.Definition = {
    Name = "getrendersteppedlist",
    Category = "Instances",
    Tier = "Standard",
    Aliases = { "get_render_stepped_list", "get_renderstepped_list" },
    Purpose = "Returns the functions that are bound with RunService:BindToRenderStep",
    Signature = "getrendersteppedlist(): {{Name: string, Priority: number, Function: ((number) -> ())?, Thread: thread}}",
    Cases = {
        {
            Name = "finds a new binding",
            Level = "Core",
            Expect = "the list has an entry whose Function is the function that was bound, and no entry for a function that nobody bound",
            Fix = "Read the map of render step bindings in RunService and push the stored function with lua_getref. The connections of RenderStepped are a different list, and so are the functions of the garbage collector",
            Run = function(Test: Test)
                local Unbound = NewAction()

                WaitFor(Test, (Bind(Test, 321)))
                Test:Equal(Find(Test, Unbound), nil, "the entry for a function that nobody bound")
            end,
        },
        {
            Name = "entry has the name and the priority",
            Level = "Strict",
            Expect = "Name is the name of the binding, and Priority is its number, for two bindings",
            Fix = "Push the name string and the priority of each binding. The priority is a number and not an EnumItem",
            Run = function(Test: Test)
                local First, FirstName: string = Bind(Test, 321)
                local Second, SecondName: string = Bind(Test, 4321)
                local A, B = WaitFor(Test, First), WaitFor(Test, Second)

                Test:Equal(A.Name, FirstName, "Name of the first entry")
                Test:Equal(A.Priority, 321, "Priority of the first entry")
                Test:Equal(B.Name, SecondName, "Name of the second entry")
                Test:Equal(B.Priority, 4321, "Priority of the second entry")
            end,
        },
        {
            Name = "finds the binding of a game script",
            Level = "Core",
            Expect = "in the lobby, the list has TestbedRender with the function Render of the script Input",
            Fix = "Read the bindings of the engine. A hook on BindToRenderStep misses each binding from before your executor started",
            Run = function(Test: Test)
                Lobby.NeedFixture(Test, "Scripts", "Input", "a game script with a known binding")

                for _, v: Entry in Test:Type(Test.Target(), "table", "the return value") do
                    if v.Name == "TestbedRender" then
                        Instances.CheckGameFunction(
                            Test,
                            v.Function,
                            "Input",
                            "Render",
                            "the function of TestbedRender"
                        )
                        return
                    end
                end

                Test:Fail("the list", "an entry with the name TestbedRender", "a list without it")
            end,
        },
        {
            Name = "entry goes away after the unbind",
            Level = "Strict",
            Expect = "the entry is not in a new list after UnbindFromRenderStep",
            Fix = "Read the engine map on each call. Do not hook BindToRenderStep to fill a list of your own",
            Run = function(Test: Test)
                local Action, Name: string = Bind(Test, 321)

                WaitFor(Test, Action)
                game:GetService("RunService"):UnbindFromRenderStep(Name)
                Test:True(
                    Test:Until(function()
                        return Find(Test, Action) == nil
                    end),
                    "the entry is gone in 3 seconds"
                )
            end,
        },
        {
            Name = "leaves out connections of RenderStepped",
            Level = "Strict",
            Expect = "a function from RenderStepped:Connect is not in the list, although a bound function is",
            Fix = "Do not return getconnections(RunService.RenderStepped). List only the bindings of BindToRenderStep",
            Run = function(Test: Test)
                local Action = NewAction()

                Test:Connect(game:GetService("RunService").RenderStepped, Action)
                WaitFor(Test, (Bind(Test, 321)))
                Test:Equal(Find(Test, Action), nil, "the entry for the connected function")
            end,
        },
        {
            Name = "Thread is the thread that made the binding",
            Level = "Strict",
            Expect = "two threads bind one function each, and the field Thread of each entry is its thread",
            Fix = "The binding holds a reference to the thread that called BindToRenderStep. Push this lua_State with lua_pushthread, not the thread that asks for the list",
            Run = function(Test: Test)
                local Other: thread, Theirs: Action? =
                    coroutine.create(function(): ()
                        coroutine.yield((Bind(Test, 321)))
                    end), nil
                local Own = Bind(Test, 322)
                local _, Result = coroutine.resume(Other)

                Theirs = Result
                Test:Type(Theirs, "function", "the function that the coroutine bound")
                Test:Equal(WaitFor(Test, Own).Thread, coroutine.running(), "Thread of the entry of this check")
                Test:Equal(WaitFor(Test, Theirs :: Action).Thread, Other, "Thread of the entry of the coroutine")
            end,
        },
    },
}

return Definition
