local Players: Players = game:GetService("Players")

type Context = {
    OnUpdate: (Function: (DeltaTime: number, Time: number) -> ()) -> (),
    Folder: (Name: string) -> Instance
}

local Width: number = 1000
local Height: number = 720
local Bright: Color3 = Color3.fromRGB(150, 255, 184)
local Plain: Color3 = Color3.fromRGB(94, 214, 132)
local Dim: Color3 = Color3.fromRGB(44, 112, 68)
local Dark: Color3 = Color3.fromRGB(5, 18, 11)
local RunLine: string = `loadstring(readfile("finalUNC.luau"))()`
local Statuses: {{Name: string, Meaning: string}} = {
    {Name = "Working", Meaning = "every check passed"},
    {Name = "Partial", Meaning = "works, an edge case failed"},
    {Name = "Broken", Meaning = "a core check failed"},
    {Name = "Missing", Meaning = "not in this executor"},
    {Name = "Skipped", Meaning = "this game cannot check it"}
}
local TypeSpeed: number = 26
local TipTime: number = 5
local WatchDistance: number = 60

local TestDesk = {}

local function Make(ClassName: string, Parent: Instance?, Properties: {[string]: any}): any
    local Object: any = Instance.new(ClassName)
    if Object:IsA("GuiObject") then
        Object.BorderSizePixel = 0
    end

    for Name: string, Value: any in Properties do
        Object[Name] = Value
    end

    Object.Parent = Parent

    return Object
end

local function Label(
    Parent: Instance,
    X: number,
    Y: number,
    Wide: number,
    Size: number,
    Color: Color3,
    Text: string
): TextLabel
    return Make("TextLabel", Parent, {
        Position = UDim2.fromOffset(X, Y),
        Size = UDim2.fromOffset(Wide, Size * 1.2),
        BackgroundTransparency = 1,
        FontFace = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Bold),
        TextSize = Size,
        TextColor3 = Color,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = Text
    })
end

local function Box(Parent: Instance, X: number, Y: number, Wide: number, Tall: number, Color: Color3): Frame
    return Make("Frame", Parent, {
        Position = UDim2.fromOffset(X, Y),
        Size = UDim2.fromOffset(Wide, Tall),
        BackgroundColor3 = Color
    })
end

local function GetNumber(Source: any, Name: string): number?
    local Value: any = Source[Name]
    if type(Value) ~= "number" or Value ~= Value then
        return
    end

    return math.clamp(Value, 0, 1e6)
end

local function ReadResults(): {Score: number, Counts: {number}}?
    local Success: boolean, Result: any = pcall(function()
        local Summary: any = shared.finalUNCResults.Summary
        local Score: number? = GetNumber(Summary, "Score")
        local Counts: {number} = {}
        for Index: number, v: {Name: string, Meaning: string} in Statuses do
            Counts[Index] = GetNumber(Summary.Counts, v.Name) or 0
        end

        return Score and {Score = math.min(Score, 100), Counts = Counts} or nil
    end)

    return Success and Result or nil
end

local function SetText(Target: TextLabel, Text: string): ()
    if Target.Text ~= Text then
        Target.Text = Text
    end
end

function TestDesk.Build(Gui: Instance): any
    local Tube: Frame = Box(Gui, 0, 0, Width, Height, Dark)
    Make("UIGradient", Tube, {
        Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 150, 130)),
        Rotation = 90
    })

    Box(Tube, 28, 28, Width - 56, 116, Plain)
    Label(Tube, 50, 26, 640, 100, Dark, "finalUNC")
    local State: TextLabel = Label(Tube, 620, 54, 334, 54, Dark, "READY")
    State.TextXAlignment = Enum.TextXAlignment.Right

    local Guide: Frame = Make("Frame", Tube, {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1})
    Label(Guide, 32, 164, 940, 50, Bright, "TEST YOUR EXECUTOR")
    Label(Guide, 32, 228, 940, 40, Plain, "1  put the file in workspace")
    Label(Guide, 32, 280, 940, 40, Plain, "2  run this line:")
    local Code: Frame = Box(Guide, 28, 340, Width - 56, 68, Dim)
    Label(Code, 12, 9, 930, 39, Bright, RunLine)

    local Report: Frame =
        Make("Frame", Tube, {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false})
    Label(Report, 32, 160, 300, 50, Plain, "SCORE")
    local Score: TextLabel = Label(Report, 968, 136, 600, 100, Bright, "")
    Score.AnchorPoint = Vector2.new(1, 0)
    Score.TextXAlignment = Enum.TextXAlignment.Right
    Make("UIScale", Score, {Scale = 1.15})
    local Meter: Frame = Box(Report, 32, 274, Width - 64, 26, Dim)
    local Level: Frame = Box(Meter, 0, 0, 0, 26, Bright)
    local Counts: {TextLabel} = {}
    for Index: number, v: {Name: string, Meaning: string} in Statuses do
        local X: number = 32 + (Index - 1) * 190
        Label(Report, X, 316, 190, 34, Plain, string.upper(v.Name))
        Counts[Index] = Label(Report, X, 354, 190, 60, Bright, "")
    end

    local Values: {[string]: TextLabel} = {}
    for Index: number, Name: string in {"UPTIME", "PLAYERS", "FPS"} do
        local X: number = ({32, 440, 740})[Index]
        Box(Tube, X, 438, ({380, 270, 228})[Index], 4, Dim)
        Label(Tube, X, 450, 300, 36, Plain, Name)
        Values[Name] = Label(Tube, X, 490, 400, 76, Bright, "")
    end

    Box(Tube, 28, 602, Width - 56, 4, Dim)
    local Tip: TextLabel = Label(Tube, 32, 628, 940, 40, Plain, "")

    for Y = 0, Height, 9 do
        Box(Tube, 0, Y, Width, 3, Color3.new(0, 0, 0)).BackgroundTransparency = 0.78
    end

    local Band: Frame = Box(Tube, 0, 0, Width, 150, Bright)
    Make("UIGradient", Band, {
        Rotation = 90,
        Transparency = NumberSequence.new(1, 0.93)
    })

    return function(Time: number, Uptime: number, Rate: number, Results: any): ()
        local Seconds: number = math.max(math.floor(Uptime), 0)
        SetText(Values.UPTIME, string.format("%02d:%02d:%02d", Seconds // 3600, Seconds // 60 % 60, Seconds % 60))
        SetText(Values.PLAYERS, `{#Players:GetPlayers()}/{Players.MaxPlayers}`)
        SetText(Values.FPS, tostring(math.round(Rate)))

        Guide.Visible, Report.Visible = Results == nil, Results ~= nil
        SetText(State, Results and "DONE" or Time % 1.6 < 1 and "READY" or "")
        if Results then
            SetText(Score, string.format("%.1f%%", Results.Score))
            Level.Size = UDim2.new(Results.Score / 100, 0, 1, 0)
            for Index: number, v: TextLabel in Counts do
                SetText(v, tostring(math.round(Results.Counts[Index])))
            end
        end

        local Status = Statuses[math.floor(Time / TipTime) % #Statuses + 1]
        local Line: string = `> {Status.Name}: {Status.Meaning}`
        local Typed: number = math.floor(Time % TipTime * TypeSpeed)
        SetText(Tip, string.sub(Line, 1, Typed) .. (Time % 0.8 < 0.45 and "_" or ""))
        Band.Position = UDim2.fromOffset(0, Time * 120 % (Height + 400) - 200)
    end
end

function TestDesk.Start(Context: Context): ()
    local Screen: BasePart =
        Context.Folder("Furniture"):WaitForChild("Desk"):WaitForChild("Monitor"):WaitForChild("Screen")
    local Gui: SurfaceGui = Make("SurfaceGui", nil, {
        Name = "TestDesk",
        Adornee = Screen,
        Face = Enum.NormalId.Front,
        SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
        CanvasSize = Vector2.new(Width, Height),
        LightInfluence = 0,
        Brightness = 1.5,
        ClipsDescendants = true,
        MaxDistance = 90,
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })
    local Draw: any = TestDesk.Build(Gui)
    Draw(0, 0, 60, nil)
    Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

    local Frames: number, Counted: number, Rate: number = 0, 0, 60
    local Pending: number, Asked: number, Results: any = 1, 10, nil

    Context.OnUpdate(function(DeltaTime: number, Time: number)
        Frames += 1
        Counted += DeltaTime
        Pending += DeltaTime
        Asked += DeltaTime
        if Counted > 0.5 then
            Rate, Frames, Counted = Frames / Counted, 0, 0
        end

        if Pending < 0.05 then
            return
        end

        Pending = 0
        local Camera: Camera = workspace.CurrentCamera
        local Offset: Vector3 = Camera.CFrame.Position - Screen.Position
        local _, Visible: boolean = Camera:WorldToViewportPoint(Screen.Position)
        if not Visible or Offset.Magnitude > WatchDistance or Offset:Dot(Screen.CFrame.LookVector) < 0 then
            return
        end

        if Asked > 1 then
            Asked, Results = 0, ReadResults()
        end

        Draw(
            Time,
            workspace:GetServerTimeNow() - (workspace:GetAttribute("StartedAt") or workspace:GetServerTimeNow()),
            Rate,
            Results
        )
    end)
end

return TestDesk