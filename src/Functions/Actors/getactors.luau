local Actors = require("@finalUNC/Support/Actors")
local Proof = require("@finalUNC/Support/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getactors">

local function Find(Test: Test, Wanted: { any }): any
    local List: any = nil

    Test:Until(function()
        List = Test:Type(Test.Target(), "table", "the return value")

        for _, v: any in Wanted do
            if not table.find(List, v) then
                return false
            end
        end

        return true
    end, 3)

    for _, v: any in Wanted do
        Test:Contains(List, v, "the list while the Actor runs code")
    end

    return List
end

local Definition: Types.Definition = {
    Name = "getactors",
    Category = "Actors",
    Tier = "Extended",
    Aliases = { "get_actors", "actor.getactors" },
    Purpose = "Returns the active Actors, so that you can run code in them",
    Signature = "getactors(): {Actor}",
    Lane = "Actors",
    Timeout = 20,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "finds an Actor that runs code",
            Level = "Core",
            Expect = "a new Actor is in the list while code runs in it",
            Fix = "Walk the live list of Actor states in ScriptContext on each call. A list that you fill when the executor starts, or an empty table, misses each Actor that appears later",
            Run = function(Test: Test)
                Find(Test, { Actors.HoldNew(Test).Actor })
            end,
        },
        {
            Name = "finds the Actors of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, both Actors that run scripts of the game are in the list",
            Fix = "Take the list from ScriptContext. A list with only the Actors that your own runonactor used misses the ones that the game started, and a script needs exactly those",
            Run = function(Test: Test)
                local First, Second = Actors.InLobby("Parallel"), Actors.InLobby("Messages")

                if not First or not Second then
                    Test:Skip("only the finalUNC lobby has Actors that surely run scripts of the game")
                end

                Find(Test, { First, Second })
            end,
        },
        {
            Name = "contains only Actors",
            Level = "Core",
            Expect = "each Instance in the list has the class Actor. Lynx adds a thread for a state whose Actor is gone, which passes too",
            Fix = "Read the weak Actor pointer of each state, lock it, and push it with pushInstance. Do not return the thread or a raw pointer, and skip a state whose Actor is gone",
            Run = function(Test: Test)
                for Position: any, v: any in Find(Test, { Actors.HoldNew(Test).Actor }) do
                    Test:OneOf(typeof(v), { "Instance", "thread" }, `the type of entry {tostring(Position)}`)

                    if typeof(v) == "Instance" then
                        Test:Equal(v.ClassName, "Actor", `the ClassName of entry {tostring(Position)}`)
                    end
                end
            end,
        },
        {
            Name = "an entry works with runonactor",
            Level = "Strict",
            Expect = "runonactor can start code with the entry of the test Actor",
            Fix = "Push the same Instance that the game has. If you make your own object for the entry, it has the correct name but the class check in runonactor refuses it",
            Run = function(Test: Test)
                local Actor = Actors.HoldNew(Test).Actor
                local List = Find(Test, { Actor })
                local Entry: any = List[table.find(List, Actor)]
                local Report = Actors.Finish(
                    Test,
                    Actors.Again(Test, Entry, {
                        Body = [[Report:SetAttribute("Works", true)]],
                    })
                )

                Test:True(Report:GetAttribute("Works"), "the source that got the entry ran")
            end,
        },
        {
            Name = "does not list other containers of scripts",
            Level = "Strict",
            Expect = "a Model with a LocalScript in it is not in the list",
            Fix = "Take the entries from the Actor states and not from a search for parents of scripts",
            Run = function(Test: Test)
                local Model = Test:Make("Model", {
                    Parent = workspace,
                })

                Instance.new("LocalScript").Parent = Model
                Actors.HoldNew(Test)
                Test:Lacks(Test.Target(), Model, "the list")
            end,
        },
    }),
}

return Definition
