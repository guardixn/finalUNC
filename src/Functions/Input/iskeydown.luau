local InputCases = require("@finalUNC/Support/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"iskeydown">

local Key: any = InputCases.Buttons.key
local F13: number, F24: number = 0x7C, 0x87

local FollowKey: (any) -> () = InputCases.OnButton(Key, function(Session: any)
    InputCases.PressFirst(Session, Key)
    Session:Check(
        Session.Test:Until(function()
            return Session.Test.Target(F13) == true
        end, 1),
        "iskeydown while keypress holds the F13 key",
        "true",
        "another result for 1 second"
    )
end)

local Definition: Types.Definition = {
    Name = "iskeydown",
    Category = "Input",
    Tier = "Extended",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Tells whether a key is down now",
    Signature = "iskeydown(KeyCode: number): boolean",
    Cases = {
        {
            Name = "follows the key",
            Level = "Core",
            Expect = "iskeydown(0x7C) gives false for the F13 key that is up, and true while keypress holds it down",
            Fix = "Read the state in each call from GetAsyncKeyState with & 0x8000, or from the key events of the Roblox window. Read the argument as a virtual-key code and push the result with lua_pushboolean",
            Run = function(Test: Test)
                Test:False(Test.Target(F13), "iskeydown for the F13 key that is up")
                FollowKey(Test)
            end,
        },
        {
            Name = "false again after the release",
            Level = "Strict",
            Expect = "iskeydown(0x7C) gives false after keyrelease(0x7C), in the first call and in each later call",
            Fix = "Use only the high bit of GetAsyncKeyState. The low bit says that the key was pressed since the last call, so the first call after a release can still give a number that is not 0",
            Run = InputCases.OnButton(Key, function(Session: any)
                InputCases.PressFirst(Session, Key)
                InputCases.Use(Session, "keyrelease", Key)
                Session.Test:Until(function()
                    return not Session:IsDown(Key.Name)
                end, 1)

                local First, Second = Session.Test.Target(F13), Session.Test.Target(F13)

                Session:Check(
                    First == Second,
                    "two calls of iskeydown in a row after keyrelease",
                    "the same result two times",
                    `{tostring(First)}, then {tostring(Second)}`
                )
                Session:Check(
                    Session.Test:Until(function()
                        return Session.Test.Target(F13) == false
                    end, 1),
                    "iskeydown after keyrelease",
                    "false",
                    "another result for 1 second"
                )
            end),
        },
        {
            Name = "sees only the key that you ask for",
            Level = "Strict",
            Expect = "iskeydown(0x87) stays false while the F13 key is down",
            Fix = "Pass the argument on to GetAsyncKeyState. A flag that says that any key is down gives true for each code",
            Run = InputCases.OnButton(Key, function(Session: any)
                InputCases.PressFirst(Session, Key)
                Session:Check(Session.Test.Target(F24) == false, "iskeydown for F24 while F13 is down", "false", "true")
            end),
        },
        {
            Name = "a code that does not exist is never down",
            Level = "Strict",
            Expect = "the codes 0 and 256 give false or an error",
            Fix = "Accept 1 to 255 and refuse the rest. A code above 255 reads past the end of a table with 256 key states",
            Run = InputCases.RefusesBadCodes,
        },
    },
}

return Definition
