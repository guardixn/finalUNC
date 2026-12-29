local Console = require("@finalUNC/Support/Console")
local Proof = require("@finalUNC/Support/Proof")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isrbxactive">

local CannotLeave: string = "I cannot do that"

local function WatchFocus(Test: Test): any
    local Service = Test:Type(game:GetService("UserInputService"), "Instance", "the UserInputService of game")
    local Focus: { [string]: any } = {
        Losses = 0,
        Returns = 0,
        Moves = 0,
        WasTrue = false,
    }

    local Connections: { RBXScriptConnection } = {
        Service.WindowFocusReleased:Connect(function()
            Focus.Losses += 1
        end),
        Service.WindowFocused:Connect(function()
            Focus.Returns += 1
        end),
        Service.InputChanged:Connect(function(Object: any)
            if Object.UserInputType == Enum.UserInputType.MouseMovement then
                local Success: boolean, Result: any = pcall(Test.Target)

                Focus.Moves += 1
                Focus.WasTrue = Focus.WasTrue or Success and Result == true
            end
        end),
    }

    Test:Defer(function()
        for _, v: RBXScriptConnection in Connections do
            v:Disconnect()
        end
    end)

    return Focus
end

local function ExpectFalse(Test: Test, Focus: any): ()
    local BecameFalse: boolean = Test:Until(function()
        return Test.Target() == false or Focus.Returns > 0
    end, 2)

    if Focus.Returns > 0 then
        Test:Skip("Roblox got the focus back during this check, so leave the windows alone and run it again")
    end

    Test:True(BecameFalse, "a false result while another window has the focus")
    Question.Remember(Test.Target, true)
end

local Definition: Types.Definition = {
    Name = "isrbxactive",
    Category = "Input",
    Tier = "Standard",
    Aliases = { "isgameactive", "iswindowactive" },
    Lane = "Solo",
    Timeout = 15,
    Ordered = true,
    Purpose = "Tells you if the Roblox window has the focus",
    Signature = "isrbxactive(): boolean",
    Cases = Proof.AfterEach(
        Question.NeedUser(
            "This check saw only one state of the focus, and a function that always gives true looks the same"
        ),
        {
            {
                Name = "is false after the focus goes away",
                Level = "Core",
                Expect = "the result is true while Roblox has the focus, and false when the engine reports that another window took it",
                Fix = "Read GetForegroundWindow at each call and compare it with the Roblox window. Do not return a fixed value, and do not keep the result from the time of the injection",
                Run = function(Test: Test)
                    local Before = Test:Type(Test.Target(), "boolean", "the return value")
                    local Open = Test:Need("rconsolecreate")
                    local Close = Console.NeedClose(Test)
                    local Focus = WatchFocus(Test)

                    Test:Defer(function()
                        Close()
                    end)
                    Test:Runs("rconsolecreate", Open)

                    if
                        not Test:Until(function()
                            return Focus.Losses > 0
                        end, 2)
                    then
                        Test:Skip(
                            `the console window did not take the focus, so this check saw no change. {Question.HowTo}`
                        )
                    end

                    Test:True(Before, "the result before the console window took the focus from Roblox")
                    ExpectFalse(Test, Focus)
                end,
            },
            {
                Name = "is false while you use another window",
                Level = "Core",
                OptIn = "Prompt",
                Timeout = 80,
                Expect = "you click another window, and the result changes from true to false",
                Fix = "Compare GetForegroundWindow with the window of Roblox in each call. Another window of the same process, such as your own interface or the console, is not the Roblox window",
                Run = function(Test: Test)
                    local Focus = WatchFocus(Test)
                    local Text: string =
                        "Click the desktop or another window now. Wait two seconds, then come back to Roblox."
                    local Asked = Question.Open(Test, Text, { CannotLeave })

                    local Answer: string? = Question.Wait(Test, Asked, function(): any
                        return Focus.Losses > 0
                    end)

                    if Answer then
                        Test:Skip("you could not use another window")
                    end

                    ExpectFalse(Test, Focus)
                    Test:Until(function()
                        return Focus.Returns > 0
                    end, 15)
                    Test:True(Focus.Returns == 0 or Test:Until(Test.Target, 1), "a true result after you came back")
                end,
            },
            {
                Name = "is true while Roblox gets mouse input",
                Level = "Core",
                Expect = "the result is true at the moment when Roblox reports a mouse movement",
                Fix = "Compare GetForegroundWindow with the visible top level window of the current process. A console window or the window of the launcher is not the Roblox window",
                Run = function(Test: Test)
                    local MoveCursor = Test:Need("mousemoverel")

                    Test:Until(function()
                        return Test.Target() == true
                    end, 1)

                    local Focus = WatchFocus(Test)

                    for _, v: number in { 4, -4 } do
                        Test:Runs("mousemoverel", MoveCursor, v, 0)
                        Test:Until(function()
                            return Focus.WasTrue
                        end, 1)
                    end

                    if Focus.Moves == 0 then
                        Test:Skip("Roblox reported no mouse movement. Click the Roblox window and run this again")
                    elseif not Focus.WasTrue and Focus.Returns == 0 then
                        Test:Skip("Roblox probably does not have the focus. Click the Roblox window and run this again")
                    end

                    Test:True(Focus.WasTrue, "a true result during mouse input")
                end,
            },
            {
                Name = "is fast and does not wait",
                Level = "Strict",
                Expect = "100 calls finish in one frame, and each one returns a boolean",
                Fix = "Read the foreground window directly in the call. Do not yield the thread and do not list all windows on each call. Find the window handle one time and keep it",
                Run = function(Test: Test)
                    local Frames: number, Wrong: number = 0, 0

                    local Heartbeat: RBXScriptConnection = game:GetService("RunService").Heartbeat:Connect(function()
                        Frames += 1
                    end)

                    Test:Defer(function()
                        Heartbeat:Disconnect()
                    end)

                    local Started: number = os.clock()

                    for _ = 1, 100 do
                        if type(Test.Target()) ~= "boolean" then
                            Wrong += 1
                        end
                    end

                    Test:Equal(Frames, 0, "the frames that passed during 100 calls")
                    Test:True(os.clock() - Started < 1, "100 calls in less than 1 second")
                    Test:Equal(Wrong, 0, "the results that are not a boolean")
                end,
            },
        }
    ),
}

return Definition
