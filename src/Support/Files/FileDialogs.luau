local Platform = require("@finalUNC/Support/Client/Platform")
local Types = require("@finalUNC/Types")

type Try = {
    HasWindow: boolean,
    Seconds: number,
    Results: { n: number, [number]: unknown }?,
}

local FileDialogs = {}

local ShortestCall: number = 0.2

local function Open(Test: Types.Test, Title: string): Try
    Platform.Need(
        Test,
        { "Windows", "OSX", "Android", "IOS" },
        "this check needs the file window of Windows, macOS, Android or iOS"
    )

    local Try: Try = {
        HasWindow = false,
        Seconds = 0,
        Results = nil,
    }

    Test:Connect(game:GetService("UserInputService").WindowFocusReleased, function(): ()
        Try.HasWindow = true
    end)

    local Thread: thread = task.spawn(function(): ()
        local Started: number = os.clock()
        local Results: { n: number, [number]: unknown } = table.pack(pcall(Test.Target, {
            title = Title,
        }, Title))

        if not Results[1] and os.clock() - Started < ShortestCall then
            Results = table.pack(pcall(Test.Target, Title))
        end

        Try.Seconds, Try.Results = os.clock() - Started, Results
    end)

    Test:Defer(function(): ()
        pcall(task.cancel, Thread)
    end)

    return Try
end

local function ReadResult(Test: Types.TestBase, Try: Try): unknown
    Test:Until(function(): boolean
        return Try.Results ~= nil
    end, 60)

    local Results = Try.Results or Test:Skip("nobody used the window within 60 seconds")

    if not Results[1] then
        Test:Fail(Test.TargetName, "no error", `the error {tostring(Results[2])}`)
    end

    return Results[2]
end

local function NeedWindow(Test: Types.TestBase, Try: Try): ()
    if not Test:Until(function(): boolean
        return Try.HasWindow
    end, 0.5) then
        Test:Skip(
            "Roblox did not lose the focus, so nothing proves that there was a window. Click into the game before you start this check"
        )
    end
end

local function IsNothing(Value: unknown): boolean
    return Value == nil or type(Value) == "table" and next(Value) == nil
end

function FileDialogs.CheckCancel(Test: Types.Test): ()
    local Try: Try = Open(Test, "finalUNC: click Cancel")
    local Result: unknown = ReadResult(Test, Try)

    Test:True(Try.Seconds >= ShortestCall, "the call waited until the user closed the window")
    Test:True(IsNothing(Result), "the result after Cancel is nil or an empty table")
    NeedWindow(Test, Try)
end

function FileDialogs.Choose(Test: Types.Test, Title: string): unknown
    local Try: Try = Open(Test, Title)
    local Result: unknown = ReadResult(Test, Try)

    Test:False(IsNothing(Result), "the result after a choice is nil or an empty table")
    NeedWindow(Test, Try)

    return Result
end

-- How a user chooses more than one file. On a phone he only taps them
function FileDialogs.SelectKey(): string
    return Platform.IsPhone() and "" or Platform.IsMac() and " with Command" or " with Ctrl"
end

function FileDialogs.CheckFrames(Test: Types.Test): ()
    Platform.Need(
        Test,
        { "Windows", "OSX", "IOS" },
        "on Android the file window covers the whole game, so the game stops by itself"
    )

    local Try: Try = Open(Test, "finalUNC: wait two seconds, then click Cancel")
    local Started: number, Frames: number = os.clock(), 0

    Test:Equal(Try.Results, nil, "the result directly after the call, while the window is open")
    Test:Until(function(): boolean
        Frames += 1

        return os.clock() - Started >= 1
    end, 1)
    Test:True(Frames >= 5, "at least 5 frames in one second while the window is open")
    Test:True(os.clock() - Started < 3, "one second of waiting takes less than 3 seconds")
    ReadResult(Test, Try)
    NeedWindow(Test, Try)
end

return FileDialogs
