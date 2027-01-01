--!strict
local CollectionService: CollectionService = game:GetService("CollectionService")
local Players: Players = game:GetService("Players")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService: UserInputService = game:GetService("UserInputService")

local Hint = require(script.Parent.Core.Hint)
local Types = require(script.Parent.Core.Types)

local Rate: number = 30
local BeatsPerSecond: number = 2.4
local StrumWidth: number, SlideWidth: number = 0.34, 0.3

local Homes: {[Attachment]: Vector3} = setmetatable({}, {__mode = "k"}) :: any

local function GetHeld(): BasePart?
    for _, v: Instance in CollectionService:GetTagged("HeldGuitar") do
        if v:IsA("BasePart") and v:GetAttribute("Holder") == Players.LocalPlayer.UserId then
            return v
        end
    end

    return nil
end

local function IsAtChess(): boolean
    local Character: Model? = Players.LocalPlayer.Character
    local Humanoid: Humanoid? = Character and Character:FindFirstChildOfClass("Humanoid")
    local Seat: BasePart? = Humanoid and Humanoid.SeatPart

    return Seat ~= nil and Seat.Parent ~= nil and Seat.Parent:HasTag("ChessTable")
end

local function Move(Held: Instance, Name: string, Offset: Vector3): ()
    local Point: Instance? = Held:FindFirstChild(Name)
    if Point and Point:IsA("Attachment") then
        Homes[Point] = Homes[Point] or Point.Position
        Point.Position = Homes[Point] + Offset
    end
end

local function Strum(Time: number): ()
    for _, v: Instance in CollectionService:GetTagged("HeldGuitar") do
        local Power: number = v:GetAttribute("Playing") and 1 or 0
        local Beat: number = Time * BeatsPerSecond * math.pi
        Move(v, "Strings", Vector3.new(math.sin(Beat) * StrumWidth * Power, 0, 0))
        Move(v, "Neck", Vector3.new(0, math.sin(Beat / 4) * SlideWidth * Power, 0))
    end
end

local function Start(Context: Types.Context): ()
    local Remote: RemoteEvent = ReplicatedStorage:WaitForChild("Lobby"):WaitForChild("Guitar") :: RemoteEvent
    local Bar: Hint.Hint = Hint.New("Guitar", "Put it back", function()
        Remote:FireServer("Drop")
    end)

    local function Refresh(): ()
        local Held: BasePart? = GetHeld()
        Hint.Show(Bar, Held and "Click to play" or nil)
        for _, v: Instance in CollectionService:GetTagged("Guitar") do
            local Prompt: Instance?, Holder: unknown = v:FindFirstChild("GuitarPrompt"), v:GetAttribute("Holder")
            if Prompt and Prompt:IsA("ProximityPrompt") then
                Prompt.Enabled = Holder == Players.LocalPlayer.UserId or Holder == nil and Held == nil
            end
        end
    end

    local function Play(): ()
        if GetHeld() and not IsAtChess() then
            Remote:FireServer("Play")
        end
    end

    UserInputService.InputBegan:Connect(function(Input: InputObject, IsUsed: boolean)
        if not IsUsed and Input.UserInputType == Enum.UserInputType.MouseButton1 then
            Play()
        end
    end)
    UserInputService.TouchTapInWorld:Connect(function(_: Vector2, IsUsed: boolean)
        if not IsUsed then
            Play()
        end
    end)

    for _, v: Instance in CollectionService:GetTagged("Guitar") do
        v:GetAttributeChangedSignal("Holder"):Connect(Refresh)
        v.ChildAdded:Connect(Refresh)
    end

    CollectionService:GetInstanceAddedSignal("HeldGuitar"):Connect(Refresh)
    CollectionService:GetInstanceRemovedSignal("HeldGuitar"):Connect(function()
        task.defer(Refresh)
    end)
    Refresh()

    Context.Every("Guitars", Rate, function(_: number, Time: number)
        Strum(Time)
    end, function()
        return #CollectionService:GetTagged("HeldGuitar") > 0
    end)
end

return {Start = Start}
