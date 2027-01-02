local Console = require("@finalUNC/Support/Screen/Console")
local Platform = require("@finalUNC/Support/Client/Platform")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"messagebox">

local YesNo: number, TryAgain: number, Information: number, Refused: number = 4 + 32, 6 + 48, 64, 15
local Numbers: { [string]: number } = {
    Yes = 6,
    No = 7,
    ["Try Again"] = 10,
    Continue = 11,
}

local function Show(Test: Test, Text: string, Caption: string, Flags: number): Console.Call
    if Platform.IsMac() then
        Test:Skip(
            "the flags and the button numbers of messagebox come from the Windows function MessageBoxW. macOS has no such function, and no public standard says what messagebox gives there"
        )
    end

    Platform.Need(Test, { "Windows" }, "only Windows has the message box that this check needs")

    return Console.StartCall(Test, Text, Caption, Flags)
end

local function Click(Test: Test, Call: Console.Call): unknown
    local HasClicked: boolean = Test:Until(function(): boolean
        return Call.IsDone
    end, 60)

    if not HasClicked then
        Test:Skip("nobody clicked a button of the message box within 60 seconds")
    end

    if not Call.Success then
        Test:Fail("messagebox", "the number of the button", `the error {tostring(Call.Result)}`)
    end

    return Call.Result
end

local function ExpectButton(Test: Test, Flags: number, Button: string): ()
    local Text: string = `Click the button "{Button}". If there is no such button, click another one.`
    local Call: Console.Call = Show(Test, Text, Values.RandomName(), Flags)

    Test:Equal(Click(Test, Call), Numbers[Button], `the result after a click on {Button}`)
end

local Definition: Types.Definition = {
    Name = "messagebox",
    Category = "Interface",
    Tier = "Standard",
    Device = "Windows",
    Aliases = { "messageboxasync" },
    Purpose = "Shows a Windows message box and returns the number of the button that the user clicked",
    Signature = "messagebox(Text: string, Caption: string, Flags: number): number",
    Lane = "Solo",
    Timeout = 75,
    OptIn = "Prompt",
    Cases = {
        {
            Name = "gives the number of the button",
            Level = "Core",
            Timeout = 130,
            Expect = "in a box with Yes and No, a click on Yes gives 6 and a click on No gives 7. finalUNC asks in random order",
            Fix = "Return the ID that MessageBoxW gives. IDYES is 6 and IDNO is 7. Do not number the buttons from left to right",
            Run = function(Test: Test)
                for _, Button: string in Values.Shuffle({ "Yes", "No" }) do
                    ExpectButton(Test, YesNo, Button)
                end
            end,
        },
        {
            Name = "Try Again gives 10 and Continue gives 11",
            Level = "Strict",
            Expect = "a box with Cancel, Try Again and Continue gives the number of Windows for one of the last two",
            Fix = "Do not use a result table of your own. IDTRYAGAIN is 10 and IDCONTINUE is 11, while 4 is the older IDRETRY",
            Run = function(Test: Test)
                ExpectButton(Test, TryAgain, Values.Shuffle({ "Try Again", "Continue" })[1])
            end,
        },
        {
            Name = "the game continues while the box is open",
            Level = "Core",
            Expect = "only the calling thread waits, and at least 5 frames run in one second",
            Fix = "Call MessageBoxW on a worker thread, yield the Luau thread with lua_yield, and resume it on the scheduler with the result",
            Run = function(Test: Test)
                local Call: Console.Call =
                    Show(Test, "Wait two seconds, then click OK.", Values.RandomName(), Information)

                Test:False(Call.IsDone, "the end of the call before a click")
                Console.GameContinues(Test)
                Test:Equal(Click(Test, Call), 1, "the result after a click on OK")
            end,
        },
        {
            Name = "flags that Windows refuses give 0",
            Level = "Strict",
            Expect = "button style 15 does not exist, so Windows opens no window and the result is 0",
            Fix = "Pass Flags to MessageBoxW without a change and push its int result with lua_pushinteger. Do not replace a result of 0 with nil or 1",
            Run = function(Test: Test)
                local Text: string = "You must not see this box. Click any button to close it."
                local Call: Console.Call = Show(Test, Text, Values.RandomName(), Refused)

                if
                    not Test:Until(function()
                        return Call.IsDone
                    end, 0.5) and Click(Test, Call) ~= 0
                then
                    Test:Skip("this executor shows a message box of its own, so the rule of Windows does not apply")
                end

                if not Call.Success then
                    Test:Skip(
                        "this executor checks the flags itself and raises an error for a style that does not exist"
                    )
                end

                Test:Equal(Call.Result, 0, "the result for flags that Windows refuses")
            end,
        },
    },
}

return Definition
