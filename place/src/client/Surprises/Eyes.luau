--!strict
local Players: Players = game:GetService("Players")

local Types = require(script.Parent.Parent.Core.Types)

local Rate: number = 4
local ShyDistance: number = 9
local PeekDelay: number = 1.5
local DarkWindow: Color3 = Color3.fromRGB(34, 20, 12)

local Eyes = {}

local function AddEye(Window: BasePart, Side: number): BasePart
    local Eye: Part = Instance.new("Part")
    Eye.Name = "Eye"
    Eye.Shape = Enum.PartType.Ball
    Eye.Anchored = true
    Eye.CanCollide = false
    Eye.CanTouch = false
    Eye.CanQuery = false
    Eye.CastShadow = false
    Eye.Material = Enum.Material.Neon
    Eye.Color = Color3.fromRGB(230, 220, 190)
    Eye.Size = Vector3.one * 0.09
    Eye.Position = Window.Position + Vector3.new(-0.09, -0.12, Side)
    Eye.Transparency = 1
    Eye.Parent = Window

    return Eye
end

function Eyes.Start(Context: Types.Context, Window: BasePart): ()
    local Bright: Color3 = Window.Color
    local Pair: {BasePart} = {AddEye(Window, -0.11), AddEye(Window, 0.11)}
    local Near: number, WasShy: boolean, WereOpen: boolean = 0, false, false

    Context.Every("Eyes", Rate, function(DeltaTime: number)
        local Character: Model? = Players.LocalPlayer.Character
        local Shy: boolean = Character ~= nil
            and (Character:GetPivot().Position - Window.Position).Magnitude < ShyDistance
        if Shy ~= WasShy then
            WasShy = Shy
            Window.Color = Shy and DarkWindow or Bright
        end

        Near = Shy and Near + DeltaTime or 0

        local Open: boolean = Near > PeekDelay and Near % 3 > 1 / Rate
        if Open ~= WereOpen then
            WereOpen = Open
            for _, v: BasePart in Pair do
                v.Transparency = Open and 0 or 1
            end
        end
    end)
end

return Eyes