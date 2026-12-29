type Context = {
    OnUpdate: (Function: (DeltaTime: number, Time: number) -> ()) -> (),
    Folder: (Name: string) -> Instance
}

local FadeTime: number = 4

local function Start(Context: Context): ()
    local Loops: {[AudioPlayer]: number} = {}
    local Winds: {[AudioPlayer]: boolean} = {}
    local Creaks: {AudioPlayer} = {}

    for _, v: Instance in Context.Folder("Effects"):WaitForChild("Sound"):GetChildren() do
        local Player: AudioPlayer = v:WaitForChild("Player")
        if not Player.Looping then
            table.insert(Creaks, Player)
            continue
        end

        Loops[Player] = Player.Volume
        Winds[Player] = v.Name:find("Wind") ~= nil
        Player.Volume = 0
        Player:Play()
    end

    local NextCreak: number, Fade: number = 20, 0
    Context.OnUpdate(function(DeltaTime: number)
        local Speed: number = workspace.GlobalWind.Magnitude
        Fade = math.min(Fade + DeltaTime / FadeTime, 1)

        for Player: AudioPlayer, Volume: number in Loops do
            local Target: number = Volume * Fade * (Winds[Player] and 0.45 + Speed * 0.12 or 1)
            Player.Volume += (Target - Player.Volume) * math.min(DeltaTime * 1.5, 1)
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