--!strict
local Lighting: Lighting = game:GetService("Lighting")

local Kit = require(script.Parent.Kit)
local Lamps = require(script.Parent.Lamps)
local Sky = require(script.Parent.Parent.Weather:WaitForChild("Aurora"))
local Types = require(script.Parent.Types)

type Curtain = {
    Beam: Beam,
    Foot: Attachment,
    Head: Attachment,
    Side: number,
    Phase: number
}

local Count: number = 16
local Reach: number = 440
local Snow: Color3 = Color3.fromRGB(62, 124, 124)
local Glow: Color3 = Color3.fromRGB(110, 255, 190)
local Colors: {ColorSequence} = {
    ColorSequence.new(Color3.fromRGB(60, 255, 130), Color3.fromRGB(120, 90, 255)),
    ColorSequence.new(Color3.fromRGB(70, 255, 190), Color3.fromRGB(255, 90, 200)),
    ColorSequence.new(Color3.fromRGB(110, 255, 110), Color3.fromRGB(90, 140, 255))
}

local Aurora = {}

local function NewCurtains(Stage: Types.Stage): {Curtain}
    local Home: Part, Curtains: {Curtain} = Kit.Dot(Stage.Folder), {}
    Home.CFrame = CFrame.identity
    for Index = 1, Count do
        local Beam: Beam, Foot: Attachment, Head: Attachment = Kit.Beam(Home, {
            Texture = Kit.Ray,
            Color = Colors[Index % #Colors + 1],
            Width0 = 74,
            Width1 = 150,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.2, 0.3),
                NumberSequenceKeypoint.new(1, 1)
            }),
            Brightness = 0,
            Segments = 10,
            ZOffset = Index * 0.5
        })
        Curtains[Index] = {
            Beam = Beam,
            Foot = Foot,
            Head = Head,
            Side = -1.15 + (Index - 0.5) / Count * 2.9,
            Phase = Stage.Dice:NextNumber(0, 6)
        }
    end

    return Curtains
end

local function Move(Curtain: Curtain, Elapsed: number, Power: number): ()
    local Side: number = Curtain.Side + math.sin(Elapsed * 0.16 + Curtain.Phase) * 0.09
    local Low: number = 0.2 + math.sin(Elapsed * 0.23 + Curtain.Side * 4) * 0.05
    local Tall: number = 0.34 + math.sin(Elapsed * 0.4 + Curtain.Phase * 2) * 0.07
    Curtain.Foot.Position = Kit.GetSky(Side, Low, Reach)
    Curtain.Head.Position = Kit.GetSky(Side + math.sin(Elapsed * 0.3 + Curtain.Phase) * 0.06, Low + Tall * Power, Reach)
    Curtain.Beam.Brightness = Power * (2.2 + math.sin(Elapsed * 0.9 + Curtain.Phase * 3) * 0.8)
end

function Aurora.New(Stage: Types.Stage): Types.Act
    local Curtains: {Curtain}, Ambient: Color3, Turn: number = NewCurtains(Stage), Lighting.OutdoorAmbient, 0
    Lamps.Load()

    return {
        Draw = function(Elapsed: number)
            local Power: number = Kit.Swell(Elapsed, 0, Stage.Length - 0.5, 9)
            Turn = Turn % 2 + 1
            for Index = Turn, Count, 2 do
                Move(Curtains[Index], Elapsed, Power)
            end

            if Turn == 1 then
                Sky.SetPower(Power)
                Lighting.OutdoorAmbient = Ambient:Lerp(Snow, Power * 0.5)
                Lamps.Shine(Glow, Power * 0.7, 0.9)
            end
        end,
        Stop = function()
            Sky.SetPower(0)
            Lighting.OutdoorAmbient = Ambient
            Lamps.Restore()
        end
    }
end

return Aurora