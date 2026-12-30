local Teleport = require("@finalUNC/Support/Client/Teleport")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"clearqueueonteleport">

local Definition: Types.Definition = {
    Name = "clearqueueonteleport",
    Category = "Miscellaneous",
    Tier = "Standard",
    Aliases = {
        "clearteleportqueue",
        "clear_teleport_queue",
        "syn.clear_teleport_queue",
        "clear_queue_on_teleport",
        "clear_tp_queue",
        "cleartpqueue",
        "clearteleportscript",
    },
    Lane = "Teleport",
    Timeout = 30,
    Purpose = "Removes all code that waits for the next teleport",
    Signature = "clearqueueonteleport(): ()",
    Blind = "Without the Teleport setting, the checks cannot prove that the removed code stays away after a teleport",
    Cases = {
        {
            Name = "empties the queue",
            Level = "Core",
            Expect = "getteleportqueue is empty after two codes were queued and the queue was cleared. With Teleport = true, the queue is also proven by a teleport",
            Fix = "Clear the whole list, not only its last entry, and clear the list that queueonteleport fills",
            Run = function(Test: Test)
                Teleport.Protect(Test)

                local List, Queue = Test:Need("getteleportqueue"), Test:Need("queueonteleport")

                for _ = 1, 2 do
                    Queue(Teleport.NewCode())
                end

                Test:Runs("the call", Test.Target)

                local Entries = List()

                Test:Type(Entries, "table", "the result of getteleportqueue")
                Test:Equal(#Entries, 0, "the number of codes in the queue")
                Teleport.NeedProof(Test)
            end,
        },
        {
            Name = "accepts an empty queue",
            Level = "Strict",
            Expect = "a second call right after the first one does not raise an error",
            Fix = "Return at once when the list is empty. Do not remove the first or last entry of an empty list",
            Run = function(Test: Test)
                Teleport.Protect(Test)
                Test:Runs("the first call", Test.Target)
                Test:Runs("the call with an empty queue", Test.Target)
            end,
        },
        {
            Name = "the queue works after it was cleared",
            Level = "Strict",
            Expect = "code that is queued after the call is in the queue",
            Fix = "Empty the list and keep it. Do not free it and do not set a flag that blocks later codes",
            Run = function(Test: Test)
                Teleport.Protect(Test)

                local Queue, Code: string = Test:Need("queueonteleport"), Teleport.NewCode()

                Test:Runs("the call", Test.Target)
                Queue(Code)
                Test:Equal(Teleport.Find(Test, Code), 1, "the position of the new code in the queue")
            end,
        },
        {
            Name = "removed code does not run after a teleport",
            Level = "Core",
            OptIn = "Teleport",
            Expect = "code that was queued before the call does not run in the new game session",
            Fix = "Clear the native list from which the code runs after a teleport. Clearing a Luau table that is only a copy has no effect",
            Run = function(Test: Test)
                local Results = Teleport.Results(Test)

                Test:Equal(Results.Clear, "ran", "the state of the call before the teleport")

                if Results.First ~= "late" and Results.Second ~= "late" and Results.Cleared ~= "late" then
                    Test:Skip(
                        "no queued code ran after the last teleport, so the result says nothing about this function"
                    )
                end

                Test:Equal(Results.Cleared == "late", false, "the removed code ran after the teleport")
            end,
        },
    },
}

return Definition
