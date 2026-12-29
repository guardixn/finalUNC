local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"gethwid">

local function Read(Test: Test, ...: string): string
    local Success: boolean, Value: unknown = Test:Try(Test.Target, ...)

    if not Success then
        Test:Fail("the call", "a string", "an error")
    end

    if type(Value) ~= "string" then
        return Test:Fail("the type of the result", "string", typeof(Value))
    end

    return Value
end

local Definition: Types.Definition = {
    Name = "gethwid",
    Category = "Miscellaneous",
    Tier = "Extended",
    Aliases = { "get_hwid", "get_user_identifier" },
    Purpose = "Returns a private text that identifies this computer or this user",
    Signature = "gethwid(): string",
    Blind = "The checks run on one computer, so they cannot see if another user gets another id",
    Cases = {
        {
            Name = "returns one text",
            Level = "Core",
            Expect = "a string that is not empty. A second call and a call from another thread return the same text",
            Fix = "Make the id one time, keep it, and return it with lua_pushlstring. If the read of the hardware data fails, use another source or raise an error. An empty text is the same for all users, and a new random value cannot identify a user",
            Run = function(Test: Test)
                local First: string, Other: unknown = Read(Test), nil

                Test:True(First ~= "", "the id is not empty")

                local Thread: thread = task.spawn(function(): ()
                    Other = select(2, pcall(Test.Target))
                end)

                Test:Defer(function(): ()
                    pcall(task.cancel, Thread)
                end)

                Test:True(Read(Test) == First, "the second call gives the same id")
                Test:Until(function(): boolean
                    return Other ~= nil
                end)
                Test:True(Other == First, "a call from another thread gives the same id")
                Test:Skip("the id is a fixed text, but one computer cannot show that another user gets another id")
            end,
        },
        {
            Name = "ignores arguments",
            Level = "Strict",
            Expect = "a call with an argument returns the same id",
            Fix = "Push the stored id. Do not return the value at stack index 1, which is the argument of the script",
            Run = function(Test: Test)
                Test:True(Read(Test, Test:Random()) == Read(Test), "a call with an argument gives the same id")
            end,
        },
        {
            Name = "is not the name of the executor",
            Level = "Strict",
            Expect = "the id differs from the result of identifyexecutor",
            Fix = "Return a value that belongs to the computer or the user. The name of the executor is the same for everyone",
            Run = function(Test: Test)
                local Name, Version = Test:Need("identifyexecutor")()
                local Id: string = Read(Test)

                Test:True(Id ~= Name and Id ~= Version, "the id differs from the name and the version of the executor")
            end,
        },
    },
}

return Definition
