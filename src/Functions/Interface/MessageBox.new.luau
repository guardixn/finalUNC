local Proof = require("@finalUNC/Support/Proof")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestOf<"MessageBox.new">

local function Make(Test: Test, Options: { [string]: any }): any
    local Box = Test:Runs("MessageBox.new", Test.Target, Options)

    Test:OneOf(type(Box), { "table", "userdata" }, "the type of the message box object")
    Test:Defer(function()
        pcall(function()
            Box:Close()
        end)
    end)

    return Box
end

local function Record(): ({ any }, (any) -> ())
    local Choices: { any } = {}

    return Choices, function(Choice: any): ()
        table.insert(Choices, Choice)
    end
end

local Cases: { any } = Proof.AfterEach(
    Question.NeedUser("No script can see a message box, so only you can prove that this function works"),
    {
        {
            Name = "a click gives the text of the button",
            Level = "Core",
            OptIn = "Prompt",
            Timeout = 75,
            Expect = "a click on one of three buttons gives the choice with the text of this button",
            Fix = "Send the text from Buttons to the callback, not its number. Keep the list of texts with the box while it is open",
            Run = function(Test: Test)
                local Choices: { any }, Choose: (any) -> () = Record()
                local Wanted: string = Question.NewCode()
                local Box = Make(Test, {
                    Title = Question.NewCode(),
                    Text = `Click the button {Wanted}. If there is no such button, close this box.`,
                    Buttons = Values.Shuffle({ Wanted, Question.NewCode(), Question.NewCode() }),
                    Duration = 60,
                    Yield = false,
                    Callback = Choose,
                })

                Box:Show()
                Test:Until(function()
                    return #Choices > 0
                end, 65)

                if Choices[1] == "TimedOut" then
                    Test:Skip("nobody clicked a button of the message box within 60 seconds")
                end

                Test:Equal(Choices[1], Wanted, `the choice after a click on {Wanted}`)
                Question.Remember(Test.Target, true)
            end,
        },
        {
            Name = "makes a box and does not show it",
            Level = "Core",
            Expect = "the result is an object that accepts OnChoice, and no choice comes without Show, also not TimedOut after the Duration",
            Fix = "Return an object with Show, Close and OnChoice. Only save the options in new, and open the window and start the timer in Show",
            Run = function(Test: Test)
                local Choices: { any }, Choose: (any) -> () = Record()
                local Box = Make(Test, {
                    Title = Question.NewCode(),
                    Text = Values.RandomName(),
                    Buttons = { "Ok" },
                    Duration = 0.1,
                    Yield = false,
                    Callback = Choose,
                })

                Test:Runs("Box:OnChoice(Function)", function()
                    Box:OnChoice(Choose)
                end)
                Test:Until(function()
                    return #Choices > 0
                end, 0.2)

                Test:Equal(#Choices, 0, "the number of choices without Show, 0.2 seconds after a Duration of 0.1")
            end,
        },
        {
            Name = "each option can be left out",
            Level = "Strict",
            Expect = "MessageBox.new accepts a table that has only Duration",
            Fix = "Give each option a start value: one Ok button, Yield true, and an empty Title and Text. lua_getfield gives nil for a missing option",
            Run = function(Test: Test)
                Make(Test, {
                    Duration = 1,
                })
            end,
        },
        {
            Name = "Duration ends the box",
            Level = "Core",
            OptIn = "Prompt",
            Expect = "a box with Duration 1 gives the choice TimedOut, and Show with Yield returns after that",
            Fix = "Start a timer in Show. When it ends, close the window, send TimedOut to the callback, and resume the thread that called Show",
            Run = function(Test: Test)
                local Choices: { any }, Choose: (any) -> () = Record()
                local Returned: boolean, AtReturn: number = false, 0
                local Box = Make(Test, {
                    Title = Question.NewCode(),
                    Text = "Do not click. This box closes after one second.",
                    Duration = 1,
                    Yield = true,
                    Callback = Choose,
                })

                task.spawn(function()
                    Box:Show()
                    Returned, AtReturn = true, os.clock()
                end)

                Test:False(Returned, "Show returned directly after the call")
                Test:Equal(#Choices, 0, "the number of choices directly after Show")

                local Started: number = os.clock()

                Test:True(
                    Test:Until(function()
                        return Returned and #Choices > 0
                    end, 5),
                    "Show returned and a choice came within 5 seconds"
                )
                Test:Equal(Choices[1], "TimedOut", "the choice")
                Test:True(AtReturn - Started > 0.5, "Show waited for more than half a second")
            end,
        },
        {
            Name = "the game continues while the box is open",
            Level = "Core",
            OptIn = "Prompt",
            Expect = "at least 5 frames run while a box with Duration 2 is open",
            Fix = "Open the window on a worker thread. A message loop on the thread of the scheduler stops each script and each frame",
            Run = function(Test: Test)
                local Choices: { any }, Choose: (any) -> () = Record()
                local Frames: number = 0
                local Box = Make(Test, {
                    Title = Question.NewCode(),
                    Text = "Do not click. This box closes after two seconds.",
                    Duration = 2,
                    Yield = true,
                    Callback = Choose,
                })

                task.spawn(function()
                    Box:Show()
                end)
                Test:Until(function()
                    Frames += 1

                    return #Choices > 0
                end, 5)

                Test:True(Frames >= 5, "at least 5 frames before the choice")
            end,
        },
        {
            Name = "Close gives ForceClosed",
            Level = "Core",
            OptIn = "Prompt",
            Expect = "with Yield false, Show returns at once, and Close then sends ForceClosed to the function from OnChoice",
            Fix = "Return from Show directly when Yield is false. In Close, end the window and send ForceClosed through the same path as a button",
            Run = function(Test: Test)
                local Choices: { any }, Choose: (any) -> () = Record()
                local Returned: boolean = false
                local Box = Make(Test, {
                    Title = Question.NewCode(),
                    Text = "Do not click. This box closes by itself.",
                    Duration = 5,
                    Yield = false,
                })

                Box:OnChoice(Choose)
                task.spawn(function()
                    Box:Show()
                    Returned = true
                end)

                Test:True(
                    Test:Until(function()
                        return Returned
                    end, 0.5),
                    "Show returned within half a second"
                )
                Test:Equal(#Choices, 0, "the number of choices before Close")

                task.wait(0.2)
                Box:Close()

                Test:True(
                    Test:Until(function()
                        return #Choices > 0
                    end, 2),
                    "a choice came within 2 seconds after Close"
                )
                Test:Equal(Choices[1], "ForceClosed", "the choice")
            end,
        },
        {
            Name = "one box gives one choice",
            Level = "Strict",
            OptIn = "Prompt",
            Expect = "after Close, the end of the Duration does not send a second choice",
            Fix = "Stop the timer in Close, or set a flag that the first choice sets and each later choice checks",
            Run = function(Test: Test)
                local Choices: { any }, Choose: (any) -> () = Record()
                local Box = Make(Test, {
                    Title = Question.NewCode(),
                    Text = "Do not click. This box closes by itself.",
                    Duration = 1,
                    Yield = false,
                    Callback = Choose,
                })

                Box:Show()
                task.wait(0.2)
                Box:Close()

                Test:Until(function()
                    return #Choices > 1
                end, 2)
                Test:Same(Choices, { "ForceClosed" }, "all choices of one box")
            end,
        },
    }
)

table.insert(Cases, {
    Name = "has the four icons",
    Level = "Strict",
    Expect = "MessageBox.Icons has Error, Question, Warning and Information",
    Fix = "Add the table Icons next to new, with these four names. The values can be text or the MB_ICON numbers",
    Run = function(Test: Test)
        for _, v: string in { "Error", "Question", "Warning", "Information" } do
            Test:Differs(Test:Has(`MessageBox.Icons.{v}`), nil, `MessageBox.Icons.{v}`)
        end
    end,
})

local Definition: Types.Definition = {
    Name = "MessageBox.new",
    Category = "Interface",
    Tier = "Extended",
    Purpose = "Makes a message box with your own buttons, and tells the script which one was clicked",
    Signature = "MessageBox.new(Options: {[string]: any}): MessageBox",
    Lane = "Solo",
    Timeout = 15,
    Blind = "A script cannot see a message box, so this function has a result only with the Prompt setting. Then you click a button of the box",
    Ordered = true,
    Cases = Cases,
}

return Definition
