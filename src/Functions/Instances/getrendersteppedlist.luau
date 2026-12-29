local Instances = require("@finalUNC/Support/Instances")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getrendersteppedlist">

local function Bind(Test: Test, Priority: number): (any, string)
    local RunService, Name: string = Instances.Service(Test, "RunService"), Test:Random()

    local function Action(): string
        return Name
    end

    RunService:BindToRenderStep(Name, Priority, Action)
    Test:Defer(function()
        RunService:UnbindFromRenderStep(Name)
    end)

    return Action, Name
end

local function Find(Test: Test, Action: any): any
    local List = Test:Type(Test:Runs("getrendersteppedlist", Test.Target), "table", "the return value")

    for _, v: any in List do
        if Test:Type(v, "table", "an entry of the list").Function == Action then
            return v
        end
    end

    return nil
end

local function WaitFor(Test: Test, Action: any): any
    local Entry: any

    Test:Until(function()
        Entry = Find(Test, Action)

        return Entry
    end)

    return Test:Type(Entry, "table", "the entry whose Function is the bound function")
end

local Definition: Types.Definition = {
    Name = "getrendersteppedlist",
    Category = "Instances",
    Tier = "Extended",
    Aliases = { "get_render_stepped_list", "get_renderstepped_list" },
    Purpose = "Returns the functions that are bound with RunService:BindToRenderStep",
    Signature = "getrendersteppedlist(): {{Name: string, Priority: number, Function: ((number) -> ())?, Thread: thread?}}",
    Cases = {
        {
            Name = "finds a new binding",
            Level = "Core",
            Expect = "the list has an entry whose Function is the function that was bound",
            Fix = "Read the map of render step bindings in RunService and push the stored function with lua_getref. The connections of RenderStepped are a different list",
            Run = function(Test: Test)
                WaitFor(Test, (Bind(Test, 321)))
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

                local List, Found: any = Test:Type(Test.Target(), "table", "the return value"), nil

                for _, v: any in List do
                    if v.Name == "TestbedRender" then
                        Found = v
                    end
                end

                Test:Type(Found, "table", "the entry TestbedRender")
                Instances.CheckGameFunction(Test, Found.Function, "Input", "Render", "the function of TestbedRender")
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
                Instances.Service(Test, "RunService"):UnbindFromRenderStep(Name)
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
                local Calls: number = 0

                local function Handler(): ()
                    Calls += 1
                end

                local Connection: RBXScriptConnection = Instances.Service(Test, "RunService").RenderStepped
                    :Connect(Handler)

                Test:Defer(function()
                    Connection:Disconnect()
                end)
                WaitFor(Test, (Bind(Test, 321)))
                Test:Equal(Find(Test, Handler), nil, "the entry for the connected function")
            end,
        },
        {
            Name = "Thread is a thread or nil",
            Level = "Strict",
            Expect = "the field Thread of the entry is a thread, or it is not there",
            Fix = "Push the thread that owns the binding with lua_pushthread, or leave the field out. Do not push a number or a light userdata",
            Run = function(Test: Test)
                Test:OneOf(typeof(WaitFor(Test, (Bind(Test, 321))).Thread), { "thread", "nil" }, "the type of Thread")
            end,
        },
    },
}

return Definition
