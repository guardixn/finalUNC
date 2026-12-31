local Env = require("@finalUNC/Shared/Env")
local Instances = require("@finalUNC/Support/Instances/Instances")
local Memory = require("@finalUNC/Support/Closures/Memory")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"cloneref">

local Definition: Types.Definition = {
    Name = "cloneref",
    Category = "Instances",
    Tier = "Standard",
    Aliases = { "clonereference", "clone_ref", "clone_reference", "duplicateref", "duplicate_ref" },
    Purpose = "Makes a second reference to the same Instance that is not equal to the first one",
    Signature = "cloneref<T>(Object: T & Instance): T",
    Cases = {
        {
            Name = "clone is an Instance that is not equal to the original",
            Level = "Core",
            Expect = "the Luau VM names the type Instance, and == between the clone and the original is false",
            Fix = "Clear the entry of the C++ pointer in the instance cache, then call pushInstance, so that it allocates a new userdata. Do not return the argument",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Clone = Test:Runs("cloneref with a Part", Test.Target, Part)

                Test:Type(Clone, "Instance", "the return value")
                Test:False(Clone == Part, "clone == original")
            end,
        },
        {
            Name = "clone and original are the same object",
            Level = "Core",
            Expect = "a name that you set through one reference is visible through the other one",
            Fix = "Push the same C++ Instance pointer again. Do not call Instance:Clone(), because that makes a new object",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Clone = Test:Runs("cloneref with a Part", Test.Target, Part)
                local First: string, Second: string = Test:Random(), Test:Random()

                Test:Type(Clone, "Instance", "the return value")
                Clone.Name = First
                Test:Equal(Part.Name, First, "the name of the original after a write through the clone")
                Part.Name = Second
                Test:Equal(Clone.Name, Second, "the name of the clone after a write through the original")
            end,
        },
        {
            Name = "each call gives a new reference",
            Level = "Strict",
            Expect = "two clones of one Instance are not equal, and a clone of a clone is not equal to its source",
            Fix = "Allocate a new userdata on each call. Do not keep one clone for each Instance in a table",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local First, Second = Test.Target(Part), Test.Target(Part)
                local Third = Test.Target(First)

                Test:Type(Third, "Instance", "the clone of the clone")
                Test:False(First == Second, "first clone == second clone")
                Test:False(Third == First, "clone of the clone == clone")
                Test:False(Third == Part, "clone of the clone == original")
            end,
        },
        {
            Name = "lookups still give the original",
            Level = "Strict",
            Expect = "FindFirstChild gives the original reference before and after the call",
            Fix = "Save the cache entry before you clear it, and write it back after pushInstance. If you do not, each game script receives your clone",
            Run = function(Test: Test)
                local Folder, Part, Name: string = Instances.Family(Test)

                Test:True(Folder:FindFirstChild(Name) == Part, "lookup == original before the call")

                local Clone = Test.Target(Part)

                Test:True(Folder:FindFirstChild(Name) == Part, "lookup == original after the call")
                Test:False(Folder:FindFirstChild(Name) == Clone, "lookup == clone after the call")
            end,
        },
        {
            Name = "engine reads the clone as the same Instance",
            Level = "Strict",
            Expect = "an ObjectValue that gets the clone gives the original reference back",
            Fix = "The new userdata must hold the C++ pointer with the Instance tag, as pushInstance makes it. A proxy object fails in each engine call",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Holder = Test:Make("ObjectValue")

                Holder.Value = Test.Target(Part)
                Test:True(Holder.Value == Part, "ObjectValue.Value == original")
            end,
        },
        {
            Name = "children and class are the same",
            Level = "Strict",
            Expect = "the clone finds the child of the original, and IsA gives the same result",
            Fix = "Push the original C++ pointer. A copy of the object has no link to the children of the original",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Name: string = Test:Random()
                local Child = Test:Make("Folder", {
                    Name = Name,
                    Parent = Part,
                })
                local Clone = Test.Target(Part)

                Test:True(Clone:FindFirstChild(Name) == Child, "child from the clone == child of the original")
                Test:True(Clone:IsA("BasePart"), 'IsA("BasePart") through the clone')
                Test:True(Child.Parent == Part, "Parent of the child == original")
            end,
        },
        {
            Name = "events of the clone fire for the original",
            Level = "Strict",
            Expect = "a connection through the clone runs when a property changes through the original",
            Fix = "Use the same C++ object. Its signals belong to the object and not to the userdata",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Fired: boolean = false

                Test:Connect(Test.Target(Part):GetPropertyChangedSignal("Transparency"), function(): ()
                    Fired = true
                end)
                Part.Transparency = 0.5
                Test:True(
                    Test:Until(function()
                        return Fired
                    end),
                    "the event fired in 3 seconds"
                )
            end,
        },
        {
            Name = "works with a service",
            Level = "Strict",
            Expect = "the clone of Players is not equal to Players, and gives the same LocalPlayer",
            Fix = "Handle services in the same way as other Instances. Do not add a special case that returns the service itself",
            Run = function(Test: Test)
                local Players = game:GetService("Players")
                local Clone = Test:Runs("cloneref with the Players service", Test.Target, Players)

                Test:False(Clone == Players, "clone == Players")
                Test:True(Clone.LocalPlayer == Players.LocalPlayer, "LocalPlayer of the clone == Players.LocalPlayer")
            end,
        },
        {
            Name = "clone of game works like game",
            Level = "Strict",
            Expect = "GetService gives the same service, game.HttpGet can be read, and workspace.Parent is still game",
            Fix = "In your hooks of __index and __namecall for game, compare the C++ pointer or the class DataModel. A comparison with the userdata of game misses each other reference",
            Run = function(Test: Test)
                local Clone = Test:Runs("cloneref with game", Test.Target, game)
                local Players = Clone:GetService("Players")

                Test:False(Clone == game, "clone == game")
                Test:True(Players == game:GetService("Players"), "Players through the clone == Players through game")
                Test:True(workspace.Parent == game, "workspace.Parent == game after the call")
                Test:Equal(
                    Env.Read(Clone, "HttpGet") ~= nil,
                    Env.Read(game, "HttpGet") ~= nil,
                    "the clone has HttpGet, as game has"
                )
            end,
        },
        {
            Name = "ignores extra arguments",
            Level = "Strict",
            Expect = 'cloneref(Folder, nil, 5, "x", {}) gives one clone of the folder, because remote spies pass all arguments of a call',
            Fix = "Read only argument 1. Do not check lua_gettop for an exact count, and return 1 value",
            Run = function(Test: Test)
                local Folder, Name: string = Test:Make("Folder"), Test:Random()
                local Results =
                    table.pack(Test:Runs("cloneref with five arguments", Test.Target, Folder, nil, 5, "x", {}))

                Test:Equal(Results.n, 1, "the number of return values")
                Test:Type(Results[1], "Instance", "the return value").Name = Name
                Test:Equal(Folder.Name, Name, "the name of the folder after a write through the clone")
            end,
        },
        {
            Name = "Destroy through the clone destroys the original",
            Level = "Strict",
            Expect = "after clone:Destroy(), the original has no parent and its Parent is locked",
            Fix = "Give the clone the pointer of the original object. If the original stays alive, the clone is a copy",
            Run = function(Test: Test)
                local Folder, Part = Instances.Family(Test)

                Test.Target(Part):Destroy()
                Test:Equal(Part.Parent, nil, "Parent of the original after Destroy through the clone")
                Test:Rejects("a write to Parent of the destroyed original", function()
                    Part.Parent = Folder
                end)
            end,
        },
        {
            Name = "clone does not keep the original reference",
            Level = "Strict",
            Expect = "after the script drops the original reference, the garbage collector frees it, although the clone still lives",
            Fix = "Do not store the argument in a table or in the registry. The clone needs only the pointer of the Instance",
            Run = function(Test: Test)
                local Holder, Name: string = Test:Make("Folder"), Test:Random()

                local function CountLeft(): number
                    local Seen: { Instance } = setmetatable({}, {
                        __mode = "v",
                    })
                    local Clone: Instance = Test:Runs("cloneref in a function that ends", function(): Instance
                        local Part: Part = Instance.new("Part")

                        Part.Name, Part.Parent = Name, Holder
                        Seen[1] = Part

                        return Test.Target(Part)
                    end)

                    Memory.Collect(Test)
                    Test:Equal(Clone.Name, Name, "the name that the clone reads")

                    return rawlen(Seen)
                end

                -- A check that runs at the same time, such as getinstances, can hold the object for a moment
                local Left: number = CountLeft()

                for _ = 1, 2 do
                    Left = Left > 0 and CountLeft() or 0
                end

                Test:Equal(Left, 0, "the number of original references that are still in memory")
            end,
        },
        {
            Name = "rejects a value that is not an Instance",
            Level = "Strict",
            Expect = "nil, no argument, a number, a string and a table each raise an error",
            Fix = "Check the userdata tag or typeof before you read the pointer, and call luaL_argerror. A read of lua_touserdata without a check can crash the client",
            Run = function(Test: Test)
                Test:Rejects("cloneref with no argument", Test.Target)
                Test:Rejects("cloneref with nil", Test.Target, nil)
                Test:Rejects("cloneref with a number", Test.Target, 5)
                Test:Rejects("cloneref with a string", Test.Target, "Part")
                Test:Rejects("cloneref with a table", Test.Target, {})
            end,
        },
        {
            Name = "rejects other userdata",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a CFrame, a signal and a newproxy value each raise an error",
            Fix = "lua_isuserdata is true for each Roblox type. Compare lua_userdatatag, or the metatable, with those of an Instance before you read the pointer",
            Run = function(Test: Test)
                Test:Rejects("cloneref with a CFrame", Test.Target, CFrame.new())
                Test:Rejects("cloneref with a signal", Test.Target, game:GetService("RunService").Heartbeat)
                Test:Rejects("cloneref with a newproxy value", Test.Target, newproxy(true))
            end,
        },
    },
}

return Definition
