local Looks: {[string]: {Color: Color3, Material: Enum.Material}} = {
    Walnut = {Color = Color3.fromRGB(98, 60, 38), Material = Enum.Material.Wood},
    DarkWood = {Color = Color3.fromRGB(62, 38, 25), Material = Enum.Material.Wood},
    Black = {Color = Color3.fromRGB(16, 16, 18), Material = Enum.Material.SmoothPlastic},
    Cork = {Color = Color3.fromRGB(176, 126, 80), Material = Enum.Material.Cardboard},
    Paper = {Color = Color3.fromRGB(244, 236, 214), Material = Enum.Material.SmoothPlastic},
    Iron = {Color = Color3.fromRGB(38, 36, 36), Material = Enum.Material.Metal},
    Pin = {Color = Color3.fromRGB(196, 44, 38), Material = Enum.Material.SmoothPlastic},
    Brass = {Color = Color3.fromRGB(180, 136, 70), Material = Enum.Material.Metal},
    Light = {Color = Color3.fromRGB(255, 70, 54), Material = Enum.Material.Neon}
}

local Screens = {}

function Screens.Block(Parent: Instance, Name: string, Look: string, Size: Vector3, CF: CFrame): Part
    local Object: Part = Instance.new("Part")
    Object.Name = Name
    Object.Anchored = true
    Object.CanCollide = false
    Object.CanTouch = false
    Object.CanQuery = false
    Object.CastShadow = math.max(Size.X, Size.Y, Size.Z) > 4
    Object.TopSurface = Enum.SurfaceType.Smooth
    Object.BottomSurface = Enum.SurfaceType.Smooth
    Object.Color = Looks[Look].Color
    Object.Material = Looks[Look].Material
    Object.Size = Size
    Object.CFrame = CF
    Object.Parent = Parent

    return Object
end

function Screens.Reset(Name: string): Instance
    local Root: Instance = workspace:FindFirstChild("Screens") or Instance.new("Folder")
    Root.Name = "Screens"
    Root.Parent = workspace

    local Old: Instance? = Root:FindFirstChild(Name)
    if Old then
        Old:Destroy()
    end

    return Root
end

return Screens