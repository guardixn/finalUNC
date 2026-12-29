local Instances = require("@finalUNC/Support/Instances")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getnilinstances">

local Definition: Types.Definition = {
    Name = "getnilinstances",
    Category = "Instances",
    Tier = "Standard",
    Aliases = { "get_nil_instances" },
    Purpose = "Returns a list of the Instances that Luau has a reference to and that are not in the game tree",
    Signature = "getnilinstances(): {Instance}",
    Cases = {
        {
            Name = "finds an Instance with no parent",
            Level = "Core",
            Expect = "the list has a copy from Instance:Clone() that never had a parent, as the same reference",
            Fix = "Go through the instance cache and keep each Instance whose Parent is null. Do not wait for AncestryChanged or DescendantRemoving, because they never fire for this part",
            Run = function(Test: Test)
                local Copy = Instances.Clone(Test, Test:Make("Part"))

                Test:Contains(Test:Runs("getnilinstances", Test.Target), Copy, "the list")
            end,
        },
        {
            Name = "leaves out an Instance in workspace",
            Level = "Core",
            Expect = "the list has a part with no parent, and does not have a folder in workspace",
            Fix = "Test the Parent of each entry. This function is not a second name for getinstances",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Folder = Test:Make("Folder", {
                    Parent = workspace,
                })
                local List = Test:Runs("getnilinstances", Test.Target)

                Test:Contains(List, Part, "the list")
                Test:Lacks(List, Folder, "the list")
            end,
        },
        {
            Name = "finds what a game script hid",
            Level = "Core",
            Expect = "in the lobby, the list has a Folder that only the script Vault holds and that never had a parent. The server knows its name",
            Fix = "Read the instance cache of the Luau state that runs the game scripts, and keep each entry whose Parent is null",
            Run = function(Test: Test)
                Lobby.NeedFixture(Test, "Scripts", "Vault", "a game script that hides an Instance")
                Instances.CheckHidden(Test, Test.Target())
            end,
        },
        {
            Name = "follows a change of Parent",
            Level = "Strict",
            Expect = "a folder leaves the list when it goes into workspace, and comes back when Parent is nil again",
            Fix = "Read the current Parent on each call. Do not keep a list or a flag from an earlier time",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder")

                Test:Contains(Test.Target(), Folder, "the list before the change")
                Folder.Parent = workspace
                Test:Lacks(Test.Target(), Folder, "the list after Parent = workspace")
                Folder.Parent = nil
                Test:Contains(Test.Target(), Folder, "the list after Parent = nil")
            end,
        },
        {
            Name = "has no descendant of game",
            Level = "Strict",
            Expect = "IsDescendantOf(game) is not true for any entry",
            Fix = "Filter each entry by its Parent, also services and Instances of the engine",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local List = Test.Target()
                local Count: number = 0

                Test:Contains(List, Part, "the list")

                for _, v: any in List do
                    local Success: boolean, Inside: any = pcall(Part.IsDescendantOf, v, game)

                    if Success and Inside then
                        Count += 1
                    end
                end

                Test:Equal(Count, 0, "the number of entries that are in game")
            end,
        },
        {
            Name = "result is an array that has only Instances",
            Level = "Strict",
            Expect = "the keys are 1 to n with no holes, and each value is an Instance or another engine Object",
            Fix = "Increase the index only when you add an entry. If you use the loop index of the cache, each skipped Instance leaves a hole",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local List = Test:Type(Test.Target(), "table", "the return value")
                local Total: number, Wrong: number = Instances.CountEntries(List)

                Test:Contains(List, Part, "the list")
                Test:Equal(Wrong, 0, "the number of values that are not engine objects")
                Test:Equal(#List, Total, "the length (#) of the list, compared with the number of its entries")
            end,
        },
    },
}

return Definition
