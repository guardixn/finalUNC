local Env = require("@finalUNC/Core/Env")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local InputSession = {
    Again = { "try this check again" },
}

InputSession.__index = InputSession

local NoCursor: string = "mousemoverel and mousemoveabs move no cursor. Put it over the window and run this again"
local StillFrames: number, CalmSeconds: number = 3, 0.1

local Earlier: { [string]: any } = {
    HadNoFocus = false,
    WasBusy = false,
    WasOutside = false,
    CalmUntil = -math.huge,
    LastUserClick = -math.huge,
}

local function ReadInput(Object: any): (string, boolean)
    if Values.TypeOf(Object) ~= "Instance" then
        return "an object that imitates an InputObject", false
    end

    local Type: string = Object.UserInputType.Name

    if Type == "Keyboard" then
        return Object.KeyCode.Name, true
    end

    return Type == "Touch" and "MouseButton1" or Type, false
end

function InputSession:IsActive(): boolean
    local Success: boolean, Result: any = pcall(self.ReadActive)

    return Success and Result == true and not self.Lost
end

function InputSession:Location(): any
    return self.Service:GetMouseLocation()
end

function InputSession:IsInside(Margin: number): boolean
    local Place: any, Size = self:Location(), workspace.CurrentCamera.ViewportSize

    return Place.X >= Margin and Place.Y >= Margin and Place.X <= Size.X - Margin and Place.Y <= Size.Y - Margin
end

function InputSession:IsReady(): boolean
    return self:IsActive() and (self.Mode ~= "Mouse" or self:IsInside(40))
end

function InputSession:IsDown(Name: string): boolean
    if string.sub(Name, 1, 11) ~= "MouseButton" then
        return self.Service:IsKeyDown(Enum.KeyCode[Name])
    end

    return self.Service:IsMouseButtonPressed(Enum.UserInputType[Name]) or Name == "MouseButton1" and self.Touches > 0
end

function InputSession:Count(State: string, Name: string): number
    local Total: number = 0

    for _, v: any in self.Events do
        if v.State == State and v.Name == Name then
            Total += 1
        end
    end

    return Total
end

function InputSession:Seen(): string
    local Names: { string } = {}

    for _, v: any in self.Events do
        local Text: string = `{v.State} {v.IsKey and not self.Own[v.Name] and "of another key" or v.Name}`

        if not table.find(Names, Text) then
            table.insert(Names, Text)
        end
    end

    return #Names > 0 and `only these events: {table.concat(Names, ", ")}` or "no input event"
end

function InputSession:WaitUntilStill(Seconds: number, Frames: number?): boolean
    return self.Test:Until(function()
        return self.Still >= (Frames or StillFrames)
    end, Seconds)
end

function InputSession:SawOnlyOwnInput(): boolean
    for _, v: any in self.Events do
        if not self.Own[v.Name] then
            return false
        end
    end

    return self.Mode == "Move" or self.Steps <= self.Allowed
end

function InputSession:RestoreCursor(Start: any): ()
    local Relative: any, Absolute: any = Env.Find("mousemoverel"), Env.Find("mousemoveabs")
    local Goal: any, AbsoluteTurns: number = Start, 4

    if self.Test.Definition.Name == "mousemoveabs" then
        AbsoluteTurns = 0
    end

    if not self:WaitUntilStill(0.3) then
        return
    end

    for Turn: number = 1, 25 do
        local Offset: any = Start - self:Location()

        if not self:IsActive() or math.abs(Offset.X) <= 3 and math.abs(Offset.Y) <= 3 then
            return
        end

        local Steps: number = self.Steps
        local IsNudge: boolean = Turn == 1 and Offset.Magnitude <= 10

        if Absolute and (Turn <= AbsoluteTurns and not IsNudge or not Relative) then
            pcall(Absolute, math.round(Goal.X), math.round(Goal.Y))
        elseif Relative then
            pcall(Relative, math.round(math.clamp(Offset.X, -100, 100)), math.round(math.clamp(Offset.Y, -100, 100)))
        end

        self.Test:Until(function()
            return self.Steps > Steps
        end, 0.1)
        Goal += Start - self:Location()
    end

    self.Test:Note("the cursor did not return to its first position")
end

function InputSession:ProveCursor(): boolean
    local Relative: any, Absolute: any = Env.Find("mousemoverel"), Env.Find("mousemoveabs")
    local Center = workspace.CurrentCamera.ViewportSize / 2

    for _, v: any in
        { { Relative, 4, 0 }, { Absolute, math.round(Center.X), math.round(Center.Y) }, { Relative, -4, 0 } }
    do
        if not v[1] or not self:IsActive() then
            continue
        end

        self.Moves = 0
        pcall(v[1], v[2], v[3])

        local IsOver: boolean = self.Test:Until(function()
            return self.Moves > 0 and self:IsInside(40)
        end, Earlier.WasOutside and 0.3 or 0.5)

        if IsOver then
            Earlier.WasOutside = false
            return true
        end
    end

    Earlier.WasOutside = true

    return false
end

function InputSession:GetsInput(): boolean
    if not Env.Find("mousemoverel") and not Env.Find("mousemoveabs") then
        return true
    end

    local Start: any = self:Location()
    local Result: boolean = self:ProveCursor()

    if Result then
        self:RestoreCursor(Start)
    end

    return Result
end

function InputSession:IsUserQuiet(): boolean
    local Steps: number, Events: number = self.Steps, #self.Events

    if self.Mode ~= "Keys" and Steps > self.Allowed then
        return false
    end

    return not self.Test:Until(function()
        return #self.Events ~= Events or self.Mode ~= "Keys" and self.Steps ~= Steps
    end, self.Strikes > 0 and 0.6 or 0.25)
end

function InputSession:Check(Passed: boolean, What: string, Expected: string, Got: string, Sample: string?): ()
    if Passed then
        self.Test:True(true, What)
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

    self.Strikes = Sample == self.Sample and self.Strikes + 1 or 1
    self.Sample = Sample

    if self.Strikes < 3 and not IsSilent then
        error(InputSession.Again)
    end

    if self.Mode == "Keys" and #self.Events == 0 and not self:GetsInput() then
        self.Test:Skip("Roblox gets no mouse input either, so it probably does not have the focus")
    end

    if self.Mode == "Move" and IsSilent and not self:ProveCursor() then
        self.Test:Skip(NoCursor)
    end

    self.Test:Fail(What, Expected, Got)
end

function InputSession:SkipAfterRetry(Reason: string): ()
    if self:IsUserQuiet() then
        self.Strikes += 1
    end

    if self.Strikes >= 2 then
        self.Test:Skip(Reason)
    end

    error(InputSession.Again)
end

function InputSession:Send(What: string, Action: any, ...: any): ()
    if not self:IsActive() then
        self.Test:Skip("Roblox lost the focus during this check, so click the Roblox window and run it again")
    end

    if not self:IsReady() then
        error(InputSession.Again)
    end

    self.Test:Runs(What, Action, ...)
end

function InputSession:Move(What: string, Action: any, X: number, Y: number): any
    local Steps: number = self.Steps

    self.Allowed += 1
    self:Send(What, Action, X, Y)
    self.Test:Until(function()
        return self.Steps > Steps
    end, X == 0 and Y == 0 and 0.15 or 0.5)

    if not self:WaitUntilStill(1) then
        error(InputSession.Again)
    end

    return self:Location()
end

function InputSession:LetGo(): ()
    for Name: string, Button: any in self.Used do
        if
            not Button.IsHeld
            and self.Test:Until(function()
                return not self:IsDown(Name)
            end, 0.3)
        then
            continue
        end

        Button.IsHeld = false
        pcall(Env.Find(Button.Release), table.unpack(self.Arguments))

        local IsUp: boolean = self.Test:Until(function()
            return not self:IsDown(Name)
        end, 0.5)

        if not IsUp and self:IsReady() then
            pcall(Env.Find(Button.Click), table.unpack(self.Arguments))
        end
    end
end

function InputSession:Save(Event: any): ()
    self.LastInput = os.clock()

    if not self.Own[Event.Name] and not Event.IsKey then
        Earlier.LastUserClick = self.LastInput
    end

    table.insert(self.Events, Event)
end

function InputSession:Watch(): ()
    local Connections: { any } = {}

    self.Test:Defer(function()
        for _, v: any in Connections do
            v:Disconnect()
        end

        Earlier.CalmUntil = self.IsCalm and os.clock() or -math.huge
    end)

    table.insert(
        Connections,
        self.Service.WindowFocusReleased:Connect(function()
            self.Lost = true
        end)
    )

    table.insert(
        Connections,
        game:GetService("RunService").Heartbeat:Connect(function()
            local Place: any = self:Location()

            self.Still += 1

            if (Place - self.Place).Magnitude <= 1.5 then
                return
            end

            self.Place, self.Still = Place, 0
            self.LastMove = os.clock()
            self.Steps += 1
        end)
    )

    for State: string, Signal: any in
        {
            Began = self.Service.InputBegan,
            Ended = self.Service.InputEnded,
        }
    do
        table.insert(
            Connections,
            Signal:Connect(function(Object: any)
                local Name: string, IsKey: boolean = ReadInput(Object)

                if Name == "MouseButton1" and Object.UserInputType == Enum.UserInputType.Touch then
                    self.Touches += State == "Began" and 1 or -1
                end

                self:Save({
                    State = State,
                    Name = Name,
                    IsKey = IsKey,
                })
            end)
        )
    end

    table.insert(
        Connections,
        self.Service.InputChanged:Connect(function(Object: any)
            if Values.TypeOf(Object) ~= "Instance" then
                return
            end

            if Object.UserInputType == Enum.UserInputType.MouseMovement then
                self.Moves += 1
            elseif Object.UserInputType == Enum.UserInputType.MouseWheel then
                self:Save({
                    State = "Turned",
                    Name = "MouseWheel",
                    Amount = Object.Position.Z,
                })
            end
        end)
    )
end

function InputSession:WaitForQuiet(): ()
    local IsClicking: boolean = self.Mode ~= "Keys" and os.clock() - Earlier.LastUserClick < 5
    local Calm: number = IsClicking and 1 or self.Strikes > 0 and 0.6 or CalmSeconds

    local IsQuiet: boolean = self.Test:Until(function()
        local Now: number = os.clock()

        if Now - self.LastInput < Calm then
            return false
        end

        if self.Mode == "Keys" and self.Service:GetFocusedTextBox() then
            return false
        end

        if self.Mode ~= "Keys" and (self.Still < StillFrames or Now - self.LastMove < Calm) then
            return false
        end

        return not self:IsDown("MouseButton1") and not self:IsDown("MouseButton2") and not self:IsDown("MouseButton3")
    end, Earlier.WasBusy and 0.5 or 3)

    Earlier.WasBusy = not IsQuiet

    if not IsQuiet then
        self.Test:Skip("the mouse or the keyboard is in use, so leave them alone and run this again")
    end
end

function InputSession:Prepare(): ()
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

function InputSession:AddShield(): ()
    local Gui: any = self.Test:Make("ScreenGui", {
        Name = self.Test:Random(),
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 2147483647,
    })

    local Shield: any = self.Test:Make("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        Active = true,
        Modal = true,
        Parent = Gui,
    })

    Shield.MouseMoved:Connect(function()
        self.Moves += 1
    end)
    Shield.MouseButton1Down:Connect(function()
        table.insert(self.Events, {
            State = "Interface",
            Name = "MouseButton1",
        })
    end)
    Shield.MouseButton2Down:Connect(function()
        table.insert(self.Events, {
            State = "Interface",
            Name = "MouseButton2",
        })
    end)

    if not Question.Show(Gui) then
        self.Test:Skip("finalUNC cannot make its safety button, so a click could hit the game")
    end

    local IsFree: boolean = self.Test:Until(function()
        return self.Service.MouseBehavior == Enum.MouseBehavior.Default
    end, 1)

    if not IsFree then
        self.Test:Skip("the game locks the mouse")
    end
end

function InputSession.New(Test: Types.Test, Mode: string, Arguments: { any }): any
    local Service = Test:Type(game:GetService("UserInputService"), "Instance", "the UserInputService of game")
    local IsKeys: boolean = Mode == "Keys"

    if IsKeys and not Service.KeyboardEnabled or not IsKeys and not Service.MouseEnabled then
        Test:Skip(`this device has no {IsKeys and "keyboard" or "mouse"}`)
    end

    local ReadActive: any = Env.Find("isrbxactive")

    if not ReadActive then
        Test:Skip("this executor does not have isrbxactive, so finalUNC cannot prove that Roblox has the focus")
    end

    local WasCalm: boolean = os.clock() - Earlier.CalmUntil < CalmSeconds
    local self: any = setmetatable({
        Test = Test,
        Mode = Mode,
        Arguments = Arguments,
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
    }, InputSession)

    self:Watch()

    local IsFocused: boolean = Test:Until(function()
        return self:IsActive()
    end, Earlier.HadNoFocus and 0 or 3)

    Earlier.HadNoFocus = not IsFocused

    if not IsFocused then
        Test:Skip("Roblox does not have the focus, so click the Roblox window and run this again")
    end

    if not IsKeys then
        self:AddShield()
    end

    return self
end

return InputSession
