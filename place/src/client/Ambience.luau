--!strict
local Types = require(script.Parent.Core.Types)

type Sound = {
    Player: AudioPlayer,
    Volume: number,
    Windy: boolean
}

local Rate: number = 10
local FadeTime: number = 4

local function Load(Folder: Instance): ({Sound}, {AudioPlayer})
    local Sounds: {Sound} = {}
    local Creaks: {AudioPlayer} = {}
    for _, v: Instance in Folder:GetChildren() do
        local Player: AudioPlayer = v:WaitForChild("Player") :: AudioPlayer
        if not Player.Looping then
            table.insert(Creaks, Player)
            continue
        end

        table.insert(Sounds, {Player = Player, Volume = Player.Volume, Windy = v.Name:find("Wind") ~= nil})
        Player.Volume = 0
        Player:Play()
    end

    return Sounds, Creaks
end

local function Start(Context: Types.Context): ()
    local Sounds: {Sound}, Creaks: {AudioPlayer} = Load(Context.Folder("Effects"):WaitForChild("Sound"))
    local NextCreak: number, Fade: number = 20, 0

    Context.Every("Ambience", Rate, function(DeltaTime: number)
        local Speed: number = workspace.GlobalWind.Magnitude
        Fade = math.min(Fade + DeltaTime / FadeTime, 1)

        for _, v: Sound in Sounds do
            local Target: number = v.Volume * Fade * (v.Windy and 0.45 + Speed * 0.12 or 1)
            v.Player.Volume += (Target - v.Player.Volume) * math.min(DeltaTime * 1.5, 1)
        end

        NextCreak -= DeltaTime * (1 + Speed * 0.12)
        if NextCreak > 0 then
            return
        end

        local Creak: AudioPlayer = Creaks[math.random(#Creaks)]
        Creak.PlaybackSpeed = 0.85 + math.random() * 0.25
        Creak:Play()
        NextCreak = 35 + math.random() * 60
    end)
end

return {Start = Start}