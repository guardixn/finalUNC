local Frame: CFrame = CFrame.new(4, 13.5, 25)

return function(Screens: any): ()
    local Set: Model = Instance.new("Model")
    Set.Name = "Television"

    local Screen: Part = Screens.Block(Set, "Screen", "Black", Vector3.new(18, 10, 0.1), Frame)
    Screen.Reflectance = 0.04
    local Glow: SurfaceLight = Instance.new("SurfaceLight")
    Glow.Name = "Glow"
    Glow.Face = Enum.NormalId.Front
    Glow.Range = 24
    Glow.Angle = 110
    Glow.Brightness = 0.9
    Glow.Color = Color3.fromRGB(150, 164, 235)
    Glow.Shadows = false
    Glow.Parent = Screen

    Screens.Block(Set, "Case", "Black", Vector3.new(18.5, 10.5, 0.5), Frame * CFrame.new(0, 0, 0.32))
    Screens.Block(Set, "Mount", "Black", Vector3.new(8, 5, 0.5), Frame * CFrame.new(0, 0, 0.8))
    for _, Side: number in {-1, 1} do
        Screens.Block(Set, "Rail", "Walnut", Vector3.new(18.2, 0.8, 0.7), Frame * CFrame.new(0, Side * 5.45, 0.1))
        Screens.Block(Set, "Rail", "Walnut", Vector3.new(0.8, 10.1, 0.7), Frame * CFrame.new(Side * 9.45, 0, 0.1))
        Screens.Block(Set, "Lip", "DarkWood", Vector3.new(19.4, 0.22, 0.92), Frame * CFrame.new(0, Side * 5.86, 0.1))
        Screens.Block(Set, "Lip", "DarkWood", Vector3.new(0.22, 11.5, 0.92), Frame * CFrame.new(Side * 9.86, 0, 0.1))
        Screens.Block(Set, "Bead", "Brass", Vector3.new(18.1, 0.09, 0.12), Frame * CFrame.new(0, Side * 5.03, -0.24))
        Screens.Block(Set, "Bead", "Brass", Vector3.new(0.09, 10.1, 0.12), Frame * CFrame.new(Side * 9.03, 0, -0.24))
        for _, Height: number in {-1, 1} do
            local Corner: CFrame = Frame * CFrame.new(Side * 9.46, Height * 5.46, 0.06)
            Screens.Block(Set, "Corner", "DarkWood", Vector3.new(1, 1, 0.84), Corner)
            Screens.Block(
                Set,
                "Rosette",
                "Brass",
                Vector3.new(0.34, 0.34, 0.1),
                Corner * CFrame.new(0, 0, -0.44) * CFrame.Angles(0, 0, math.pi / 4)
            )
        end
    end

    Screens.Block(Set, "Power", "Light", Vector3.new(0.1, 0.1, 0.06), Frame * CFrame.new(-8.6, -5.45, -0.27))
    Set.PrimaryPart = Screen
    Set.Parent = Screens.Reset("Television")
end