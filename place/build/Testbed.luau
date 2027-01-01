local CollectionService: CollectionService = game:GetService("CollectionService")
local Players: Players = game:GetService("Players")
local ProximityPromptService: ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService: SoundService = game:GetService("SoundService")
local StarterPlayer: StarterPlayer = game:GetService("StarterPlayer")

local Origin: Vector3 = Vector3.new(0, -60, 0)
local Spacing: number = 8
local NearDistance: number = 1000

local Placed: number = 0

local function New(ClassName: string, Name: string, Parent: Instance, Properties: {[string]: any}?): any
    local Object: any = Instance.new(ClassName)
    Object.Name = Name
    for Key: string, Value: any in (Properties or {}) do
        Object[Key] = Value
    end

    Object.Parent = Parent

    return Object
end

local function NewPart(Name: string, Parent: Instance, Properties: {[string]: any}?): any
    local Part: any = Instance.new("Part")
    Part.Name = Name
    Part.Anchored = true
    Part.CanCollide = false
    Part.CanQuery = false
    Part.CanTouch = false
    Part.CastShadow = false
    Part.Transparency = 1
    Part.Size = Vector3.one
    Part.Position = Origin + Vector3.new(Placed * Spacing, 0, 0)
    for Key: string, Value: any in (Properties or {}) do
        Part[Key] = Value
    end

    Part.Parent = Parent
    Placed += 1

    return Part
end

local function GetFolder(Parent: Instance, Name: string, ClassName: string?): any
    local Old: Instance? = Parent:FindFirstChild(Name)
    if Old and Old.ClassName == (ClassName or "Folder") then
        return Old
    end

    local Object: any = New(ClassName or "Folder", Name, Parent)
    for _, v: Instance in (Old and Old:GetChildren() or {}) do
        v.Parent = Object
    end

    if Old then
        Old.Parent = nil
    end

    return Object
end

local function GetEmpty(Parent: Instance, Name: string): any
    local Folder: any = GetFolder(Parent, Name)
    Folder:ClearAllChildren()

    return Folder
end

local function BuildWorld(): ()
    local Objects: any = GetEmpty(workspace.Testbed, "Objects")
    local Anchored: any = NewPart("Anchored", Objects, {
        Size = Vector3.new(4, 1, 2),
        Color = Color3.fromRGB(205, 84, 75),
        Material = Enum.Material.Wood
    })

    New("Fire", "Fire", Anchored, {
        Enabled = false,
        Size = 5,
        Heat = 9
    })
    New("Smoke", "Smoke", Anchored, {
        Enabled = false,
        Opacity = 0.25,
        RiseVelocity = 3,
        Size = 2
    })
    NewPart("Ball", Objects, {
        Shape = Enum.PartType.Ball,
        Size = Vector3.new(2, 2, 2)
    })
    NewPart("TouchPad", Objects, {
        CanTouch = true
    })

    New("ClickDetector", "Detector", NewPart("ClickNear", Objects), {
        MaxActivationDistance = NearDistance
    })
    New("ClickDetector", "Detector", NewPart("ClickFar", Objects), {
        MaxActivationDistance = 10
    })

    for Name: string, v: {[string]: any} in {
        PromptInstant = {HoldDuration = 0, MaxActivationDistance = NearDistance},
        PromptHold = {HoldDuration = 3.5, MaxActivationDistance = NearDistance},
        PromptDisabled = {HoldDuration = 0, MaxActivationDistance = NearDistance, Enabled = false},
        PromptFar = {HoldDuration = 0, MaxActivationDistance = 1, RequiresLineOfSight = true}
    } do
        local Prompt: any = New("ProximityPrompt", "Prompt", NewPart(Name, Objects), {
            Style = Enum.ProximityPromptStyle.Custom,
            Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow,
            KeyboardKeyCode = Enum.KeyCode.F15,
            GamepadKeyCode = Enum.KeyCode.Unknown,
            ClickablePrompt = false,
            RequiresLineOfSight = false
        })

        for Key: string, Value: any in v do
            Prompt[Key] = Value
        end
    end

    New("Seat", "Seat", Objects, {
        Anchored = true,
        CanCollide = false,
        CanQuery = false,
        CanTouch = false,
        Disabled = true,
        Transparency = 1,
        Size = Vector3.new(2, 1, 2),
        Position = Origin + Vector3.new(0, 0, 20)
    })

    local Model: any = New("Model", "Model", Objects)
    Model.PrimaryPart = NewPart("Root", Model, {
        Size = Vector3.new(2, 4, 2)
    })
    NewPart("Side", Model)

    local Spinner: any = New("Model", "Spinner", Objects)
    local Base: any = NewPart("Base", Spinner)
    local Rotor: any = NewPart("Rotor", Spinner, {
        Anchored = false,
        Size = Vector3.new(4, 1, 1),
        Position = Base.Position
    })

    New("HingeConstraint", "Motor", Spinner, {
        Attachment0 = New("Attachment", "Pivot", Base),
        Attachment1 = New("Attachment", "Pivot", Rotor),
        ActuatorType = Enum.ActuatorType.Motor,
        AngularVelocity = 2,
        MotorMaxTorque = 1000000
    })
end

local function BuildStorage(): ()
    local Testbed: any = GetFolder(ReplicatedStorage, "Testbed")
    local Objects: any, Remotes: any = GetEmpty(Testbed, "Objects"), GetEmpty(Testbed, "Remotes")
    local Values: any, Signals: any = New("Folder", "Values", Objects), New("Folder", "Signals", Objects)

    New("IntValue", "Probe", Objects):SetAttribute("Text", "snow")
    New("BindableFunction", "Caller", Objects)
    New("BindableFunction", "Unset", Objects)
    New("BindableFunction", "Witness", Objects)
    New("BindableFunction", "Sealed", Objects)
    New("TextBox", "Silent", Objects)
    New("Animation", "Animation", Objects, {
        AnimationId = "rbxassetid://507766388"
    })
    New("Part", "Handle", New("Tool", "Tool", Objects, {
        CanBeDropped = false,
        ToolTip = "Lantern"
    }), {
        CanCollide = false,
        Massless = true
    })

    for ClassName: string, Value: any in {
        BoolValue = true,
        BrickColorValue = BrickColor.new("Bright red"),
        CFrameValue = CFrame.new(1, 2, 3),
        Color3Value = Color3.fromRGB(255, 128, 0),
        IntValue = 4217,
        NumberValue = 12.5,
        ObjectValue = workspace.Testbed.Objects.Anchored,
        RayValue = Ray.new(Vector3.new(1, 2, 3), Vector3.new(0, 1, 0)),
        StringValue = "snow",
        Vector3Value = Vector3.new(1, 2, 3)
    } do
        New(ClassName, ClassName, Values, {
            Value = Value
        })
    end

    local Attributes: any = New("Configuration", "Attributes", Objects)
    for Name: string, Value: any in {
        Boolean = true,
        BrickColor = BrickColor.new("Bright red"),
        CFrame = CFrame.new(1, 2, 3),
        Color3 = Color3.fromRGB(255, 128, 0),
        ColorSequence = ColorSequence.new(Color3.new(1, 0, 0), Color3.new(0, 0, 1)),
        EnumItem = Enum.Material.Wood,
        Font = Font.new("rbxasset://fonts/families/Arial.json"),
        Number = 12.5,
        NumberRange = NumberRange.new(2, 5),
        NumberSequence = NumberSequence.new(0, 1),
        Rect = Rect.new(1, 2, 3, 4),
        String = "snow",
        UDim = UDim.new(0.5, 10),
        UDim2 = UDim2.new(0.5, 10, 0.25, 20),
        Vector2 = Vector2.new(1, 2),
        Vector3 = Vector3.new(1, 2, 3)
    } do
        Attributes:SetAttribute(Name, Value)
    end

    for _, v: string in {"Three", "Once", "Waiting", "Disconnected", "None", "Pair", "Sealed"} do
        New("BindableEvent", v, Signals)
    end

    for Name: string, ClassName: string in {
        Echo = "RemoteEvent",
        Pulse = "RemoteEvent",
        Unreliable = "UnreliableRemoteEvent",
        Ask = "RemoteFunction",
        Judge = "RemoteFunction",
        Session = "RemoteFunction"
    } do
        New(ClassName, Name, Remotes)
    end

    local Actors: any = GetFolder(Testbed, "Actors")
    for _, v: string in {"Parallel", "Messages", "Idle"} do
        GetFolder(Actors, v, "Actor")
    end

    Testbed.Scripts.ClientContext.RunContext = Enum.RunContext.Client
    StarterPlayer.StarterPlayerScripts.Testbed.Disabled.Enabled = false
end

local function ApplySettings(): ()
    Players.CharacterAutoLoads = true
    Players.RespawnTime = 3
    ProximityPromptService.Enabled = true
    SoundService.RespectFilteringEnabled = true
    StarterPlayer.CharacterBreakJointsOnDeath = false
end

local Roots: {[string]: string} = {
    ["PlayerScripts.Testbed.Actors"] = "ReplicatedStorage.Testbed.Actors",
    ["PlayerScripts.Testbed"] = "StarterPlayer.StarterPlayerScripts.Testbed"
}

local function Find(Path: string): Instance?
    for _, v: string in {"PlayerScripts.Testbed.Actors", "PlayerScripts.Testbed"} do
        if string.sub(Path, 1, #v) == v then
            Path = `{Roots[v]}{string.sub(Path, #v + 1)}`
            break
        end
    end

    local Current: any = game
    for _, v: string in string.split(Path, ".") do
        Current = Current and Current:FindFirstChild(v)
    end

    return Current
end

local function AddTags(): string
    local Missing: {string}, Count: number = {}, 0
    for _, v: any in require(ReplicatedStorage.Testbed.Manifest:Clone()).Fixtures do
        local Object: Instance? = Find(v.Path)
        if Object then
            CollectionService:AddTag(Object, "Testbed")
            CollectionService:AddTag(Object, `Testbed.{v.Id}`)
            Count += 1
        elseif not v.Runtime then
            table.insert(Missing, v.Path)
        end
    end

    return `{Count} fixtures have a tag, missing: {#Missing == 0 and "none" or table.concat(Missing, ", ")}`
end

BuildWorld()
BuildStorage()
ApplySettings()

return AddTags()