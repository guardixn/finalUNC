local Env = require("@finalUNC/Shared/Env")
local Question = require("@finalUNC/Support/Proof/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local InputSession = {
    Again = { "try this check again" },
    Busy = "the mouse or the keyboard is in use, so leave them alone and run this again",
}

InputSession.__index = InputSession

export type Mode = "Keys" | "Mouse" | "Move"

export type Event = {
    State: "Began" | "Ended" | "Interface" | "Turned",
    Name: string,
    IsKey: boolean,
    Amount: number,
    Distance: number,
}

export type Held = {
    Release: string,
    Click: string,
    Arguments: { number },
    Presses: number,
    IsHeld: boolean,
}

export type Finding = {
    Passed: boolean,
    What: string,
    Expected: string,
    Got: string,
    Sample: string?,
}

type Nudge = {
    Action: any,
    X: number,
    Y: number,
}

type Fields = {
    Test: Types.Test,
    Mode: Mode,
    Service: UserInputService,
    ReadActive: () -> unknown,
    Events: { Event },
    Own: { [string]: boolean },
    Used: { [string]: Held },
    Place: Vector2,
    Pointer: Vector3?,
    Touches: number,
    Moves: number,
    Steps: number,
    Allowed: number,
    Still: number,
    Strikes: number,
    Sample: string?,
    LastInput: number,
    LastMove: number,
    Lost: boolean,
    IsCalm: boolean,
}

export type Session = typeof(setmetatable({} :: Fields, InputSession))

local NoCursor: string = "mousemoverel and mousemoveabs move no cursor. Put it over the window and run this again"
local StillFrames: number, CalmSeconds: number = 3, 0.1
local MostTurns: number, AbsoluteTurns: number = 25, 4

local Earlier = {
    HadNoFocus = false,
    WasBusy = false,
    WasOutside = false,
    LostBy = nil :: unknown,
    LostUntil = 0,
    LostTries = 0,
    Nudge = 4,
    CalmUntil = -math.huge,
    LastUserClick = -math.huge,
}

local function ReadInput(Object: InputObject): (string, boolean)
    if Values.TypeOf(Object) ~= "Instance" then
        return "an object that imitates an InputObject", false
    end

    local Type: string = Object.UserInputType.Name

    if Type == "Keyboard" then
        return Object.KeyCode.Name, true
    end

    return Type == "Touch" and "MouseButton1" or Type, false
end

function InputSession.IsActive(self: Session): boolean
    local Success: boolean, Result: unknown = pcall(self.ReadActive)

    return Success and Result == true and not self.Lost
end

function InputSession.Location(self: Session): Vector2
    return self.Service:GetMouseLocation()
end

function InputSession.IsInside(self: Session, Margin: number): boolean
    local Place: Vector2, Size: Vector2 = self:Location(), workspace.CurrentCamera.ViewportSize

    return Place.X >= Margin and Place.Y >= Margin and Place.X <= Size.X - Margin and Place.Y <= Size.Y - Margin
end

function InputSession.IsReady(self: Session): boolean
    return self:IsActive() and (self.Mode ~= "Mouse" or self:IsInside(40))
end

function InputSession.IsDown(self: Session, Name: string): boolean
    local Button: Enum.UserInputType?, Key: Enum.KeyCode? =
        Enum.UserInputType:FromName(Name), Enum.KeyCode:FromName(Name)

    if Button then
        return self.Service:IsMouseButtonPressed(Button) or Name == "MouseButton1" and self.Touches > 0
    end

    return Key ~= nil and self.Service:IsKeyDown(Key)
end

function InputSession.Count(self: Session, State: string, Name: string): number
    local Total: number = 0

    for _, v: Event in self.Events do
        if v.State == State and v.Name == Name then
            Total += 1
        end
    end

    return Total
end

function InputSession.Seen(self: Session): string
    local Names: { string } = {}

    for _, v: Event in self.Events do
        local Text: string = `{v.State} {v.IsKey and not self.Own[v.Name] and "of another key" or v.Name}`

        if not table.find(Names, Text) then
            table.insert(Names, Text)
        end
    end

    return #Names > 0 and `only these events: {table.concat(Names, ", ")}` or "no input event"
end

function InputSession.WaitUntilStill(self: Session, Seconds: number, Frames: number?): boolean
    return self.Test:Until(function(): boolean
        return self.Still >= (Frames or StillFrames)
    end, Seconds)
end

function InputSession.SawOnlyOwnInput(self: Session): boolean
    for _, v: Event in self.Events do
        if not self.Own[v.Name] then
            return false
        end
    end

    return self.Mode == "Move" or self.Steps <= self.Allowed
end

function InputSession.GoTowards(self: Session, Start: Vector2, Goal: Vector2, Turn: number): ()
    local Relative, Absolute = Env.Find("mousemoverel"), Env.Find("mousemoveabs")
    local Offset: Vector2 = Start - self:Location()
    local MayJump: boolean = self.Test.Definition.Name ~= "mousemoveabs" and Turn <= AbsoluteTurns
    local IsNudge: boolean = Turn == 1 and Offset.Magnitude <= 10

    if Absolute and (MayJump and not IsNudge or not Relative) then
        pcall(Absolute, math.round(Goal.X), math.round(Goal.Y))
    elseif Relative then
        pcall(Relative, math.round(math.clamp(Offset.X, -100, 100)), math.round(math.clamp(Offset.Y, -100, 100)))
    end
end

function InputSession.RestoreCursor(self: Session, Start: Vector2): ()
    local Goal: Vector2 = Start

    if self.Mode == "Mouse" and (Start - self:Location()).Magnitude <= 10 then
        return
    end

    if not self:WaitUntilStill(0.3) then
        return
    end

    for Turn: number = 1, MostTurns do
        local Offset: Vector2, Steps: number = Start - self:Location(), self.Steps

        if not self:IsActive() or math.abs(Offset.X) <= 3 and math.abs(Offset.Y) <= 3 then
            return
        end

        self:GoTowards(Start, Goal, Turn)
        self.Test:Until(function(): boolean
            return self.Steps > Steps
        end, 0.1)
        Goal += Start - self:Location()
    end

    self.Test:Note("the cursor did not return to its first position")
end

function InputSession.ProveCursor(self: Session): boolean
    local Relative, Absolute = Env.Find("mousemoverel"), Env.Find("mousemoveabs")
    local Center: Vector2 = workspace.CurrentCamera.ViewportSize / 2
    local Step: number = self.Mode == "Mouse" and Earlier.Nudge or 4

    local Tries: { Nudge } = {
        { Action = Relative, X = Step, Y = 0 },
        { Action = Absolute, X = math.round(Center.X), Y = math.round(Center.Y) },
        { Action = Relative, X = -Step, Y = 0 },
    }

    for _, v: Nudge in Tries do
        if not v.Action or not self:IsActive() then
            continue
        end

        self.Moves = 0
        pcall(v.Action, v.X, v.Y)

        local IsOver: boolean = self.Test:Until(function(): boolean
            return self.Moves > 0 and self:IsInside(40)
        end, Earlier.LostTries > 2 and 0.15 or Earlier.WasOutside and 0.3 or 0.5)

        if IsOver then
            Earlier.WasOutside, Earlier.LostTries = false, 0
            Earlier.Nudge = self.Mode == "Mouse" and -Step or Earlier.Nudge
            return true
        end
    end

    Earlier.WasOutside = true
    Earlier.LostTries += 1
    Earlier.LostBy, Earlier.LostUntil = self.Test.Target, os.clock() + 2

    return false
end

function InputSession.GetsInput(self: Session): boolean
    if not Env.Find("mousemoverel") and not Env.Find("mousemoveabs") then
        return true
    end

    local Start: Vector2 = self:Location()
    local Result: boolean = self:ProveCursor()

    if Result then
        self:RestoreCursor(Start)
    end

    return Result
end

function InputSession.IsUserQuiet(self: Session): boolean
    local Steps: number, Events: number = self.Steps, #self.Events

    if self.Mode ~= "Keys" and Steps > self.Allowed then
        return false
    end

    return not self.Test:Until(function(): boolean
        return #self.Events ~= Events or self.Mode ~= "Keys" and self.Steps ~= Steps
    end, self.Strikes > 0 and 0.6 or 0.25)
end

function InputSession.Check(self: Session, Finding: Finding): ()
    if Finding.Passed then
        self.Test:True(true, Finding.What)
        return
    end

    local IsSilent: boolean = #self.Events == 0 and self.Moves == 0 and self.Steps == 0
    local IsQuiet: boolean = self:IsUserQuiet()

    if not self:IsActive() then
        self.Test:Skip("Roblox lost the focus during this check, so click the Roblox window and run it again")
    end

    if not IsQuiet then
        error(InputSession.Again)
    end

    self.Strikes = Finding.Sample == self.Sample and self.Strikes + 1 or 1
    self.Sample = Finding.Sample

    if self.Strikes < 3 and not IsSilent then
        error(InputSession.Again)
    end

    if self.Mode == "Keys" and #self.Events == 0 and not self:GetsInput() then
        self.Test:Skip("Roblox gets no mouse input either, so it probably does not have the focus")
    end

    if self.Mode == "Move" and IsSilent and not self:ProveCursor() then
        self.Test:Skip(NoCursor)
    end

    self.Test:Fail(Finding.What, Finding.Expected, Finding.Got)
end

function InputSession.SkipAfterRetry(self: Session, Reason: string): ()
    if self:IsUserQuiet() then
        self.Strikes += 1
    end

    if self.Strikes >= 2 then
        self.Test:Skip(Reason)
    end

    error(InputSession.Again)
end

function InputSession.Send(self: Session, What: string, Action: (...any) -> ...any, ...: number): ()
    if not self:IsActive() then
        self.Test:Skip("Roblox lost the focus during this check, so click the Roblox window and run it again")
    end

    if not self:IsReady() then
        error(InputSession.Again)
    end

    self.Test:Runs(What, Action, ...)
end

function InputSession.Move(
    self: Session,
    What: string,
    Action: (X: number, Y: number) -> (),
    X: number,
    Y: number
): Vector2
    local Steps: number = self.Steps

    self.Allowed += 1
    self:Send(What, Action, X, Y)
    self.Test:Until(function(): boolean
        return self.Steps > Steps
    end, X == 0 and Y == 0 and 0.15 or 0.5)

    if not self:WaitUntilStill(1) then
        error(InputSession.Again)
    end

    return self:Location()
end

function InputSession.GoesUp(self: Session, Name: string, Seconds: number): boolean
    return self.Test:Until(function(): boolean
        return not self:IsDown(Name)
    end, Seconds)
end

function InputSession.LetGo(self: Session): ()
    for Name: string, Button: Held in self.Used do
        if not Button.IsHeld and self:GoesUp(Name, 0.3) then
            continue
        end

        Button.IsHeld = false
        pcall(Env.Find(Button.Release), table.unpack(Button.Arguments))

        if not self:GoesUp(Name, 0.5) and self:IsReady() then
            pcall(Env.Find(Button.Click), table.unpack(Button.Arguments))
        end
    end
end

function InputSession.Save(self: Session, State: "Began" | "Ended" | "Turned", Object: InputObject): ()
    local Name: string, IsKey: boolean = ReadInput(Object)
    local Pointer: Vector3? = self.Pointer
    local Offset: Vector3 = Pointer and not IsKey and Object.Position - Pointer or Vector3.zero

    self.LastInput = os.clock()

    if not self.Own[Name] and not IsKey then
        Earlier.LastUserClick = self.LastInput
    end

    if Name == "MouseButton1" and Object.UserInputType == Enum.UserInputType.Touch then
        self.Touches += State == "Began" and 1 or -1
    end

    table.insert(self.Events, {
        State = State,
        Name = Name,
        IsKey = IsKey,
        Amount = State == "Turned" and Object.Position.Z or 0,
        Distance = Vector2.new(Offset.X, Offset.Y).Magnitude,
    })
end

function InputSession.FollowCursor(self: Session): ()
    local Place: Vector2 = self:Location()

    self.Still += 1

    if (Place - self.Place).Magnitude <= 1.5 then
        return
    end

    self.Place, self.Still = Place, 0
    self.LastMove = os.clock()
    self.Steps += 1
end

function InputSession.Watch(self: Session): ()
    self.Test:Defer(function(): ()
        Earlier.CalmUntil = self.IsCalm and os.clock() or -math.huge
    end)
    self.Test:Connect(self.Service.WindowFocusReleased, function(): ()
        self.Lost = true
    end)
    self.Test:Connect(game:GetService("RunService").Heartbeat, function(): ()
        self:FollowCursor()
    end)
    self.Test:Connect(self.Service.InputBegan, function(Object: InputObject): ()
        self:Save("Began", Object)
    end)
    self.Test:Connect(self.Service.InputEnded, function(Object: InputObject): ()
        self:Save("Ended", Object)
    end)
    self.Test:Connect(self.Service.InputChanged, function(Object: InputObject): ()
        if Values.TypeOf(Object) ~= "Instance" then
            return
        elseif Object.UserInputType == Enum.UserInputType.MouseMovement then
            self.Moves += 1
            self.Pointer = Object.Position
        elseif Object.UserInputType == Enum.UserInputType.MouseWheel then
            self:Save("Turned", Object)
        end
    end)
end

function InputSession.IsQuietFor(self: Session, Calm: number): boolean
    local Now: number = os.clock()

    if Now - self.LastInput < Calm then
        return false
    elseif self.Mode == "Keys" and self.Service:GetFocusedTextBox() then
        return false
    elseif self.Mode ~= "Keys" and (self.Still < StillFrames or Now - self.LastMove < Calm) then
        return false
    end

    return not self:IsDown("MouseButton1") and not self:IsDown("MouseButton2") and not self:IsDown("MouseButton3")
end

function InputSession.WaitForQuiet(self: Session): ()
    local IsClicking: boolean = self.Mode ~= "Keys" and os.clock() - Earlier.LastUserClick < 5
    local Calm: number = IsClicking and 1 or self.Strikes > 0 and 0.6 or CalmSeconds

    local IsQuiet: boolean = self.Test:Until(function(): boolean
        return self:IsQuietFor(Calm)
    end, Earlier.WasBusy and 0.5 or 3)

    Earlier.WasBusy = not IsQuiet

    if not IsQuiet then
        self.Test:Skip(InputSession.Busy)
    end
end

function InputSession.Prepare(self: Session): ()
    self:LetGo()
    self:WaitForQuiet()

    if self.Mode ~= "Keys" then
        if not self:ProveCursor() then
            self.Test:Skip(NoCursor)
        end

        self.Still = 0
        self:WaitUntilStill(0.3, self.Mode == "Mouse" and 1 or StillFrames)
    end

    table.clear(self.Events)
    self.Steps, self.Moves, self.Allowed = 0, 0, self.Mode == "Mouse" and 1 or 0
end

function InputSession.AddShield(self: Session): ()
    local Gui = self.Test:Make("ScreenGui", {
        Name = self.Test:Random(),
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 2147483647,
    })

    local Shield = self.Test:Make("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        Active = true,
        Modal = true,
        Parent = Gui,
    })

    local function SaveClick(Name: string): ()
        local Click: Event = {
            State = "Interface",
            Name = Name,
            IsKey = false,
            Amount = 0,
            Distance = 0,
        }

        table.insert(self.Events, Click)
    end

    Shield.MouseMoved:Connect(function(): ()
        self.Moves += 1
    end)
    Shield.MouseButton1Down:Connect(function(): ()
        SaveClick("MouseButton1")
    end)
    Shield.MouseButton2Down:Connect(function(): ()
        SaveClick("MouseButton2")
    end)

    if not Question.Show(Gui) then
        self.Test:Skip("finalUNC cannot make its safety button, so a click could hit the game")
    end

    local IsFree: boolean = self.Test:Until(function(): boolean
        return self.Service.MouseBehavior == Enum.MouseBehavior.Default
    end, 1)

    if not IsFree then
        self.Test:Skip("the game locks the mouse")
    end
end

local function NeedDevice(Test: Types.Test, Service: UserInputService, Mode: Mode): ()
    Test:Type(Service, "Instance", "the UserInputService of game")

    if Mode == "Keys" and not Service.KeyboardEnabled then
        Test:Skip("this device has no keyboard")
    elseif Mode ~= "Keys" and not Service.MouseEnabled then
        Test:Skip("this device has no mouse")
    end
end

local function NeedFocus(self: Session): ()
    local IsFocused: boolean = self.Test:Until(function(): boolean
        return self:IsActive()
    end, Earlier.HadNoFocus and 0 or 3)

    Earlier.HadNoFocus = not IsFocused

    if not IsFocused then
        self.Test:Skip("Roblox does not have the focus, so click the Roblox window and run this again")
    end
end

function InputSession.New(Test: Types.Test, Mode: Mode): Session
    local Service, ReadActive = game:GetService("UserInputService"), Test:Find("isrbxactive")

    NeedDevice(Test, Service, Mode)

    if Mode ~= "Keys" and Earlier.LostBy == Test.Target and os.clock() < Earlier.LostUntil then
        Test:Skip(NoCursor)
    end

    if not ReadActive then
        return Test:Skip("this executor does not have isrbxactive, so finalUNC cannot prove that Roblox has the focus")
    end

    local WasCalm: boolean = os.clock() - Earlier.CalmUntil < CalmSeconds
    local self: Session = setmetatable({
        Test = Test,
        Mode = Mode,
        Service = Service,
        ReadActive = ReadActive,
        Events = {},
        Own = {},
        Used = {},
        Place = Service:GetMouseLocation(),
        Touches = 0,
        Moves = 0,
        Steps = 0,
        Allowed = 0,
        Still = WasCalm and StillFrames or 0,
        Strikes = 0,
        LastInput = WasCalm and 0 or os.clock(),
        LastMove = 0,
        Lost = false,
        IsCalm = false,
    }, InputSession)

    self:Watch()
    NeedFocus(self)

    if Mode ~= "Keys" then
        self:AddShield()
    end

    return self
end

return InputSession
