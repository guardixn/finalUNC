local InputCases = require("@finalUNC/Support/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"iskeytoggled">

local Key: any = InputCases.Buttons.toggle
local CapsLock: number, NumLock: number, ScrollLock: number = 0x14, 0x90, 0x91

local function RestoreLock(Session: any): ()
    local Used: any = Session.Used[Key.Name]

    if not Used or Used.Presses % 2 == 0 then
        return
    end

    Session:LetGo()

    if not Session:IsActive() then
        Session.Test:Note("Scroll Lock changed and could not be set back, so press Scroll Lock one time")
        return
    end

    Session.Test:Need(Key.Press)(ScrollLock)
    task.wait(0.05)
    Session.Test:Need(Key.Release)(ScrollLock)
end

local FollowLock: (any) -> () = InputCases.OnButton(Key, function(Session: any)
    local Test: Test = Session.Test
    local Before = Test.Target(ScrollLock)

    if not Session.Restores then
        Session.Restores = true
        Test:Defer(function()
            RestoreLock(Session)
        end)
    end

    for Turn: number = 1, 2 do
        InputCases.PressFirst(Session, Key)
        InputCases.Use(Session, Key.Release, Key)
        Test:Until(function()
            return not Session:IsDown(Key.Name)
        end, 1)

        local Want: boolean = Turn == 1 and not Before or Turn == 2 and Before

        local HasChanged: boolean = Test:Until(function()
            return Test.Target(ScrollLock) == Want and Test.Target(ScrollLock) == Want
        end, 1)

        Session:Check(
            HasChanged,
            `iskeytoggled(0x91) in two calls after press {Turn}`,
            tostring(Want),
            tostring(not Want)
        )
    end
end)

local Definition: Types.Definition = {
    Name = "iskeytoggled",
    Category = "Input",
    Tier = "Extended",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Tells whether a lock key such as Caps Lock is on",
    Signature = "iskeytoggled(KeyCode: number): boolean",
    Cases = {
        {
            Name = "follows the lock key",
            Level = "Core",
            Expect = "Caps Lock, Num Lock and Scroll Lock each give true or false. The result for Scroll Lock changes after one press, stays the same in the next call, and changes back after a second press",
            Fix = "Test the low bit of GetKeyState with & 1 and push the result with lua_pushboolean. The low bit of GetAsyncKeyState only says that the key was pressed since the last call, and the high bit is the key that is down now",
            Run = function(Test: Test)
                for _, v: number in { CapsLock, NumLock, ScrollLock } do
                    Test:Type(Test.Target(v), "boolean", string.format("iskeytoggled(0x%X)", v))
                end

                FollowLock(Test)
            end,
        },
        {
            Name = "a code that does not exist is never on",
            Level = "Strict",
            Expect = "the codes 0 and 256 give false or an error",
            Fix = "Accept 1 to 255 and refuse the rest. A code above 255 reads past the end of a table with 256 key states",
            Run = InputCases.RefusesBadCodes,
        },
    },
}

return Definition
