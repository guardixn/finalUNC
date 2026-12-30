local Instances = require("@finalUNC/Support/Instances/Instances")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getinstances">

local Definition: Types.Definition = {
    Name = "getinstances",
    Category = "Instances",
    Tier = "Standard",
    Aliases = { "get_instances" },
    Purpose = "Returns a list of all Instances that Luau has a reference to, with Instances outside of the game tree",
    Signature = "getinstances(): {Instance}",
    Cases = {
        {
            Name = "finds an Instance with no parent",
            Level = "Core",
            Expect = "the list has a copy from Instance:Clone() that was never in the game tree, as the same reference",
            Fix = "Copy the values of the instance cache in the registry. game:GetDescendants() cannot find an Instance that has no parent",
            Run = function(Test: Test)
                local Copy = Instances.Clone(Test, Test:Make("Part"))

                Test:Contains(Test:Runs("getinstances", Test.Target), Copy, "the list")
            end,
        },
        {
            Name = "finds an Instance in workspace",
            Level = "Core",
            Expect = "the list has a folder that is in workspace, as the same reference",
            Fix = "Do not filter by Parent. That filter belongs only to getnilinstances",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder", {
                    Parent = workspace,
                })

                Test:Contains(Test:Runs("getinstances", Test.Target), Folder, "the list")
            end,
        },
        {
            Name = "finds what a game script hid",
            Level = "Core",
            Expect = "in the lobby, the list has a Folder that only the script Vault holds and that never had a parent. The server knows its name",
            Fix = "Read the instance cache of the Luau state that runs the game scripts. A list of the Instances that your own scripts made is not enough",
            Run = function(Test: Test)
                Lobby.NeedFixture(Test, "Scripts", "Vault", "a game script that hides an Instance")
                Instances.CheckHidden(Test, Test.Target())
            end,
        },
        {
            Name = "result is an array that has only Instances",
            Level = "Strict",
            Expect = "the keys are 1 to n with no holes, and each value is an Instance or another engine Object",
            Fix = "Write to a new table with a counter and lua_rawseti. Do not return the cache table itself, and skip each userdata that does not have the Instance tag",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local List = Test:Type(Test.Target(), "table", "the return value")
                local Total: number, Wrong: number = Instances.CountEntries(List)

                Test:Contains(List, Part, "the list")
                Test:Equal(Wrong, 0, "the number of values that are not engine objects")
                Test:Equal(#List, Total, "the length (#) of the list, compared with the number of its entries")
            end,
        },
        {
            Name = "each call reads the current state",
            Level = "Strict",
            Expect = "an Instance that is made after the first call is only in the second list",
            Fix = "Build a new table on each call. Do not keep a list from startup, and do not return the same table again",
            Run = function(Test: Test)
                local First = Test.Target()
                local Folder = Test:Make("Folder")
                local Second = Test.Target()

                Test:Contains(Second, Folder, "the second list")
                Test:Lacks(First, Folder, "the first list")
            end,
        },
    },
}

return Definition
