local Console = require("@finalUNC/Support/Console")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestOf<"messagebox">

local YesNo: number, TryAgain: number, Information: number, Refused: number = 4 + 32, 6 + 48, 64, 15

local function Show(Test: Test, Text: string, Caption: string, Flags: number): any
    local State: { [string]: any } = {}
    local Success: boolean, Platform: any = pcall(function()
        return game:GetService("UserInputService"):GetPlatform()
    end)

    if Success and Platform ~= Enum.Platform.Windows then
        Test:Skip("only Windows has the message box that this check needs")
    end

    local Thread: thread = task.spawn(function()
        State.Results = table.pack(pcall(Test.Target, Text, Caption, Flags))
    end)

    Test:Defer(function()
        pcall(task.cancel, Thread)
    end)

    return State
end

local function Click(Test: Test, State: any): any
    if not Test:Until(function()
        return State.Results
    end, 60) then
        Test:Skip("nobody clicked a button of the message box within 60 seconds")
    end

    if not State.Results[1] then
        Test:Fail("messagebox", "the number of the button", `the error {tostring(State.Results[2])}`)
    end

    return State.Results[2]
end

local function ExpectButton(Test: Test, Flags: number, Button: string, Number: number): ()
    local Text: string = `Click the button "{Button}". If there is no such button, click another one.`

    Test:Equal(Click(Test, Show(Test, Text, Question.NewCode(), Flags)), Number, `the result after a click on {Button}`)
end

local Definition: Types.Definition = {
    Name = "messagebox",
    Category = "Interface",
    Tier = "Standard",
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
                for _, v: any in Values.Shuffle({ { "Yes", 6 }, { "No", 7 } }) do
                    ExpectButton(Test, YesNo, v[1], v[2])
                end
            end,
        },
        {
            Name = "Try Again gives 10 and Continue gives 11",
            Level = "Strict",
            Expect = "a box with Cancel, Try Again and Continue gives the number of Windows for one of the last two",
            Fix = "Do not use a result table of your own. IDTRYAGAIN is 10 and IDCONTINUE is 11, while 4 is the older IDRETRY",
            Run = function(Test: Test)
                local Pair = Values.Shuffle({ { "Try Again", 10 }, { "Continue", 11 } })[1]

                ExpectButton(Test, TryAgain, Pair[1], Pair[2])
            end,
        },
        {
            Name = "text and title are in the right place",
            Level = "Strict",
            Expect = "the first argument is the text in the box and the second is the title, so you know if the text names the correct title",
            Fix = "MessageBoxW takes the window, the text, the caption and the flags. Pass argument 1 as the text and argument 2 as the caption",
            Run = function(Test: Test)
                local Title: string, IsTrue: boolean = Question.NewCode(), Values.RandomNumber(0, 1) == 1
                local Named: string = IsTrue and Title or Question.NewCode()
                local Text: string =
                    `The title of this box is {Named}. Click Yes if this is true and No if it is false.`

                Test:Equal(
                    Click(Test, Show(Test, Text, Title, YesNo)),
                    IsTrue and 6 or 7,
                    `the result for a box with the title {Title} and a text that names {Named}`
                )
            end,
        },
        {
            Name = "the game continues while the box is open",
            Level = "Core",
            Expect = "only the calling thread waits, and at least 5 frames run in one second",
            Fix = "Call MessageBoxW on a worker thread, yield the Luau thread with lua_yield, and resume it on the scheduler with the result",
            Run = function(Test: Test)
                local State = Show(Test, "Wait two seconds, then click OK.", Question.NewCode(), Information)

                Test:Equal(State.Results, nil, "the result directly after the call")
                Console.GameContinues(Test)
                Test:Equal(Click(Test, State), 1, "the result after a click on OK")
            end,
        },
        {
            Name = "flags that Windows refuses give 0",
            Level = "Strict",
            Expect = "button style 15 does not exist, so Windows opens no window and the result is 0",
            Fix = "Pass Flags to MessageBoxW without a change and push its int result with lua_pushinteger. Do not replace a result of 0 with nil or 1",
            Run = function(Test: Test)
                local Text: string = "You must not see this box. Click any button to close it."
                local State = Show(Test, Text, Question.NewCode(), Refused)

                if
                    not Test:Until(function()
                        return State.Results
                    end, 0.5) and Click(Test, State) ~= 0
                then
                    Test:Skip("this executor shows a message box of its own, so the rule of Windows does not apply")
                end

                if not State.Results[1] then
                    Test:Skip(
                        "this executor checks the flags itself and raises an error for a style that does not exist"
                    )
                end

                Test:Equal(State.Results[2], 0, "the result for flags that Windows refuses")
            end,
        },
    },
}

return Definition
