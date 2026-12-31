local Input = require("@finalUNC/Support/Input/Input")
local InputCases = require("@finalUNC/Support/Input/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"iskeydown">

type Facts = {
    WasDown: boolean,
    Other: unknown,
    First: unknown,
    Second: unknown,
    IsUp: boolean,
}

local Key: InputCases.Button = InputCases.Buttons.key
local F13: number, F24: number = 0x7C, 0x87

local function Becomes(Session: Input.Session, IsDown: boolean): boolean
    return Session.Test:Until(function(): boolean
        return Session.Test.Target(F13) == IsDown
    end, 1)
end

local function ExpectState(Passed: boolean, IsDown: boolean, When: string): Input.Finding
    return {
        Passed = Passed,
        What = `iskeydown {When}`,
        Expected = tostring(IsDown),
        Got = "another result for 1 second",
    }
end

local Share = Input.Shared("Keys", function(Session: Input.Session): Facts
    InputCases.PressFirst(Session, Key)

    local WasDown: boolean, Other: unknown = Becomes(Session, true), Session.Test.Target(F24)

    InputCases.Use(Session, "keyrelease", Key)
    Session:GoesUp(Key.Name, 1)

    local First: unknown, Second: unknown = Session.Test.Target(F13), Session.Test.Target(F13)

    return {
        WasDown = WasDown,
        Other = Other,
        First = First,
        Second = Second,
        IsUp = Becomes(Session, false),
    }
end)

local FollowKey = Share(function(Facts: Facts): Input.Finding
    return ExpectState(Facts.WasDown, true, "while keypress holds the F13 key")
end)

local Definition: Types.Definition = {
    Name = "iskeydown",
    Category = "Input",
    Tier = "Extra",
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
            Run = Share(function(Facts: Facts): Input.Finding
                if Facts.First ~= Facts.Second then
                    return {
                        Passed = false,
                        What = "two calls of iskeydown in a row after keyrelease",
                        Expected = "the same result two times",
                        Got = `{tostring(Facts.First)}, then {tostring(Facts.Second)}`,
                    }
                end

                return ExpectState(Facts.IsUp, false, "after keyrelease")
            end),
        },
        {
            Name = "sees only the key that you ask for",
            Level = "Strict",
            Expect = "iskeydown(0x87) stays false while the F13 key is down",
            Fix = "Pass the argument on to GetAsyncKeyState. A flag that says that any key is down gives true for each code",
            Run = Share(function(Facts: Facts): Input.Finding
                return {
                    Passed = Facts.Other == false,
                    What = "iskeydown for F24 while F13 is down",
                    Expected = "false",
                    Got = "another result",
                }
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
