local Types = require("@finalUNC/Types")

local FileDialogs = {}

local function NeedSystem(Test: Types.Test, Names: { string }): ()
    local Success: boolean, Platform: any = pcall(function()
        return game:GetService("UserInputService"):GetPlatform()
    end)

    if Success and not table.find(Names, Platform.Name) then
        Test:Skip(`this check needs the file window of {table.concat(Names, " or ")}`)
    end
end

local function Open(Test: Types.Test, Title: string): any
    NeedSystem(Test, { "Windows", "Android" })

    local State: { [string]: any } = {}

    Test:Connect(game:GetService("UserInputService").WindowFocusReleased, function(): ()
        State.HasWindow = true
    end)

    local Thread: thread = task.spawn(function()
        local Started: number = os.clock()
        local Results = table.pack(pcall(Test.Target, {
            title = Title,
        }, Title))

        if not Results[1] and os.clock() - Started < 0.2 then
            Results = table.pack(pcall(Test.Target, Title))
        end

        State.Seconds, State.Results = os.clock() - Started, Results
    end)

    Test:Defer(function()
        pcall(task.cancel, Thread)
    end)

    return State
end

local function ReadResult(Test: Types.Test, State: any): any
    if not Test:Until(function()
        return State.Results
    end, 60) then
        Test:Skip("nobody used the window within 60 seconds")
    end

    if not State.Results[1] then
        Test:Fail(Test.TargetName, "no error", `the error {tostring(State.Results[2])}`)
    end

    return State.Results[2]
end

local function NeedWindow(Test: Types.Test, State: any): ()
    if not Test:Until(function(): any
        return State.HasWindow
    end, 0.5) then
        Test:Skip(
            "Roblox did not lose the focus, so nothing proves that there was a window. Click into the game before you start this check"
        )
    end
end

local function IsNothing(Value: any): boolean
    return Value == nil or type(Value) == "table" and next(Value) == nil
end

function FileDialogs.CheckCancel(Test: Types.Test): ()
    local State = Open(Test, "finalUNC: click Cancel")
    local Result = ReadResult(Test, State)

    Test:True(State.Seconds >= 0.2, "the call waited until the user closed the window")
    Test:True(IsNothing(Result), "the result after Cancel is nil or an empty table")
    NeedWindow(Test, State)
end

function FileDialogs.Choose(Test: Types.Test, Title: string): any
    local State = Open(Test, Title)
    local Result = ReadResult(Test, State)

    Test:False(IsNothing(Result), "the result after a choice is nil or an empty table")
    NeedWindow(Test, State)

    return Result
end

function FileDialogs.CheckFrames(Test: Types.Test): ()
    NeedSystem(Test, { "Windows" })

    local State = Open(Test, "finalUNC: wait two seconds, then click Cancel")
    local Started: number, Frames: number = os.clock(), 0

    Test:Equal(State.Results, nil, "the result directly after the call, while the window is open")
    Test:Until(function()
        Frames += 1

        return os.clock() - Started >= 1
    end, 1)
    Test:True(Frames >= 5, "at least 5 frames in one second while the window is open")
    Test:True(os.clock() - Started < 3, "one second of waiting takes less than 3 seconds")
    ReadResult(Test, State)
    NeedWindow(Test, State)
end

return FileDialogs
