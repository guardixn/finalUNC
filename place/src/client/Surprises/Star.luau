--!strict
local Types = require(script.Parent.Parent.Core.Types)

local Gap: number = 40
local Length: number = 1.3
local Reach: number = 860
local TailLength: number = 0.45

local Star = {}

local function AddStar(Parent: Instance): (Beam, Attachment, Attachment)
    local Home: Part = Instance.new("Part")
    Home.Name = "ShootingStar"
    Home.Anchored = true
    Home.CanCollide = false
    Home.CanTouch = false
    Home.CanQuery = false
    Home.Transparency = 1
    Home.Position = Vector3.zero

    local Head: Attachment = Instance.new("Attachment")
    Head.Parent = Home
    local Tail: Attachment = Instance.new("Attachment")
    Tail.Parent = Home

    local Trail: Beam = Instance.new("Beam")
    Trail.Attachment0 = Head
    Trail.Attachment1 = Tail
    Trail.Color = ColorSequence.new(Color3.fromRGB(255, 252, 240), Color3.fromRGB(150, 190, 255))
    Trail.Transparency = NumberSequence.new(0, 1)
    Trail.Width0 = 6
    Trail.Width1 = 1
    Trail.FaceCamera = true
    Trail.LightEmission = 1
    Trail.LightInfluence = 0
    Trail.Brightness = 4
    Trail.Enabled = false
    Trail.Parent = Home
    Home.Parent = Parent

    return Trail, Head, Tail
end

local function GetSky(Angle: number, Height: number): Vector3
    return Vector3.new(math.sin(Angle) * math.cos(Height), math.sin(Height), -math.cos(Angle) * math.cos(Height))
        * Reach
end

function Star.Start(Context: Types.Context, Parent: Instance): ()
    local Trail: Beam, Head: Attachment, Tail: Attachment = AddStar(Parent)
    local Number: number, Now: number = -1, 0
    local From: Vector3, To: Vector3 = Vector3.zero, Vector3.zero

    Context.Every("Star clock", 20, function(_: number, Time: number)
        Now = Time
        local Falls: boolean = Time % Gap < Length
        if Trail.Enabled ~= Falls then
            Trail.Enabled = Falls
        end

        if not Falls or Number == Time // Gap then
            return
        end

        Number = Time // Gap
        local Dice: Random = Random.new(Number)
        local Angle: number, Height: number = Dice:NextNumber(-0.8, 0.05), Dice:NextNumber(0.5, 0.62)
        From = GetSky(Angle, Height)
        To = GetSky(Angle + (Dice:NextNumber() < 0.5 and 0.45 or -0.45), Height - 0.16)
    end)
    Context.Every("Star", 0, function(_: number, Time: number)
        local Age: number = Time % Gap / Length

        Head.Position = From:Lerp(To, math.min(Age, 1))
        Tail.Position = From:Lerp(To, math.clamp(Age - TailLength, 0, 1))
    end, function()
        return Now % Gap < Length
    end)
end

return Star