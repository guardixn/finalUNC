local TrackRadius: number = 5.5

return function(Kit: any): string
    local function MakeTrain(): ()
        Kit.Merge("Axle", "Paint", function(Parent: Folder)
            Kit.Shape(Parent, "Block", "Paint", Vector3.new(0.8, 0.08, 0.08), CFrame.new(), Kit.Colors.Dark)
            for _, Side: number in {-1, 1} do
                Kit.Shape(
                    Parent,
                    "Cylinder",
                    "Paint",
                    Vector3.new(0.12, 0.54, 0.54),
                    CFrame.new(Side * 0.36, 0, 0),
                    Kit.Colors.Red
                )
                for Spoke: number = 0, 1 do
                    local Turn: CFrame = CFrame.new(Side * 0.36, 0, 0) * CFrame.Angles(Spoke * math.pi / 2, 0, 0)
                    Kit.Shape(Parent, "Block", "Paint", Vector3.new(0.16, 0.4, 0.09), Turn, Kit.Colors.Birch)
                end
                Kit.Shape(
                    Parent,
                    "Block",
                    "Paint",
                    Vector3.new(0.19, 0.13, 0.13),
                    CFrame.new(Side * 0.36, 0, 0),
                    Kit.Colors.Gold
                )
            end
        end)

        local Lying: CFrame = CFrame.Angles(0, math.pi / 2, 0)
        local Standing: CFrame = CFrame.Angles(0, 0, math.pi / 2)

        local function Frame(Parent: Folder, Color: Color3): ()
            Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.74, 0.14, 1.9), CFrame.new(0, 0.5, 0), Color)
            Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.12, 0.08, 2.2), CFrame.new(0, 0.42, 0.05), Kit.Colors.Dark)
        end

        Kit.Merge("Engine", "Wood", function(Parent: Folder)
            Frame(Parent, Kit.Colors.Red)
            Kit.Shape(
                Parent,
                "Cylinder",
                "Wood",
                Vector3.new(1.2, 0.66, 0.66),
                CFrame.new(0, 0.88, -0.32) * Lying,
                Kit.Colors.Green
            )
            Kit.Shape(
                Parent,
                "Cylinder",
                "Wood",
                Vector3.new(0.12, 0.72, 0.72),
                CFrame.new(0, 0.88, -0.9) * Lying,
                Kit.Colors.Dark
            )
            for _, Z: number in {-0.6, -0.1} do
                Kit.Shape(
                    Parent,
                    "Cylinder",
                    "Wood",
                    Vector3.new(0.05, 0.69, 0.69),
                    CFrame.new(0, 0.88, Z) * Lying,
                    Kit.Colors.Gold
                )
            end
            Kit.Shape(
                Parent,
                "Cylinder",
                "Wood",
                Vector3.new(0.34, 0.2, 0.2),
                CFrame.new(0, 1.3, -0.72) * Standing,
                Kit.Colors.Dark
            )
            Kit.Shape(
                Parent,
                "Cylinder",
                "Wood",
                Vector3.new(0.12, 0.34, 0.34),
                CFrame.new(0, 1.5, -0.72) * Standing,
                Kit.Colors.Gold
            )
            Kit.Shape(Parent, "Ball", "Wood", Vector3.one * 0.3, CFrame.new(0, 1.2, -0.3), Kit.Colors.Gold)
            Kit.Shape(Parent, "Ball", "Wood", Vector3.one * 0.2, CFrame.new(0, 0.95, -0.98), Kit.Colors.Cream)
            Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.72, 0.5, 0.62), CFrame.new(0, 0.8, 0.58), Kit.Colors.Red)
            for _, X: number in {-0.32, 0.32} do
                for _, Z: number in {0.31, 0.85} do
                    Kit.Shape(
                        Parent,
                        "Block",
                        "Wood",
                        Vector3.new(0.08, 0.5, 0.08),
                        CFrame.new(X, 1.25, Z),
                        Kit.Colors.Red
                    )
                end
            end
            Kit.Shape(
                Parent,
                "Block",
                "Wood",
                Vector3.new(0.88, 0.08, 0.84),
                CFrame.new(0, 1.52, 0.58),
                Kit.Colors.Cream
            )
            Kit.Shape(
                Parent,
                "Block",
                "Wood",
                Vector3.new(0.7, 0.16, 0.08),
                CFrame.new(0, 0.46, -0.98),
                Kit.Colors.Gold
            )
            Kit.Shape(Parent, "Wedge", "Wood", Vector3.new(0.6, 0.24, 0.24), CFrame.new(0, 0.3, -1.1), Kit.Colors.Red)
        end)

        Kit.Merge("Tender", "Wood", function(Parent: Folder)
            Frame(Parent, Kit.Colors.Red)
            Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.76, 0.46, 1.6), CFrame.new(0, 0.78, 0), Kit.Colors.Green)
            Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.8, 0.06, 1.64), CFrame.new(0, 0.98, 0), Kit.Colors.Gold)
            for Index: number = 0, 6 do
                local Spot: CFrame = CFrame.new((Index % 2 - 0.5) * 0.32, 1.04, -0.6 + Index * 0.2)
                    * CFrame.Angles(Index, Index * 2, 0)
                Kit.Shape(Parent, "Block", "Wood", Vector3.one * 0.3, Spot, Kit.Colors.Dark)
            end
        end)

        Kit.Merge("GiftWagon", "Wood", function(Parent: Folder)
            Frame(Parent, Kit.Colors.Dark)
            for _, Side: number in {-1, 1} do
                Kit.Shape(
                    Parent,
                    "Block",
                    "Wood",
                    Vector3.new(0.06, 0.34, 1.8),
                    CFrame.new(Side * 0.36, 0.74, 0),
                    Kit.Colors.Birch
                )
                Kit.Shape(
                    Parent,
                    "Block",
                    "Wood",
                    Vector3.new(0.7, 0.34, 0.06),
                    CFrame.new(0, 0.74, Side * 0.88),
                    Kit.Colors.Birch
                )
            end
            for Index: number, Color: Color3 in {Kit.Colors.Red, Kit.Colors.Cream, Kit.Colors.Green} do
                local Tall: number = 0.5 + (Index % 2) * 0.12
                local Spot: CFrame = CFrame.new(0, 0.57 + Tall / 2, -1.12 + Index * 0.56)
                    * CFrame.Angles(0, (Index - 2) * 0.12, 0)
                Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.5, Tall, 0.48), Spot, Color)
                Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.1, Tall + 0.02, 0.5), Spot, Kit.Colors.Gold)
                Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.52, Tall + 0.02, 0.1), Spot, Kit.Colors.Gold)
            end
        end)

        Kit.Merge("LogWagon", "Wood", function(Parent: Folder)
            Frame(Parent, Kit.Colors.Green)
            for _, Side: number in {-1, 1} do
                for _, Z: number in {-0.6, 0.6} do
                    Kit.Shape(
                        Parent,
                        "Block",
                        "Wood",
                        Vector3.new(0.07, 0.56, 0.07),
                        CFrame.new(Side * 0.35, 0.84, Z),
                        Kit.Colors.Dark
                    )
                end
            end
            local Logs: {Vector3} =
                {Vector3.new(-0.16, 0.73, 0), Vector3.new(0.16, 0.73, 0.04), Vector3.new(0, 1, -0.03)}
            for _, Spot: Vector3 in Logs do
                Kit.Shape(
                    Parent,
                    "Cylinder",
                    "Wood",
                    Vector3.new(1.7, 0.32, 0.32),
                    CFrame.new(Spot) * Lying,
                    Kit.Colors.Kraft
                )
                Kit.Shape(
                    Parent,
                    "Cylinder",
                    "Wood",
                    Vector3.new(1.72, 0.24, 0.24),
                    CFrame.new(Spot) * Lying,
                    Kit.Colors.Birch
                )
            end
        end)

        Kit.Merge("Caboose", "Wood", function(Parent: Folder)
            Frame(Parent, Kit.Colors.Dark)
            Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.72, 0.7, 1.4), CFrame.new(0, 0.92, 0), Kit.Colors.Red)
            Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.86, 0.08, 1.86), CFrame.new(0, 1.3, 0), Kit.Colors.Cream)
            Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.5, 0.18, 0.6), CFrame.new(0, 1.42, 0), Kit.Colors.Green)
            Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.6, 0.06, 0.7), CFrame.new(0, 1.53, 0), Kit.Colors.Cream)
            for _, Z: number in {-0.4, 0, 0.4} do
                Kit.Shape(
                    Parent,
                    "Block",
                    "Wood",
                    Vector3.new(0.76, 0.26, 0.24),
                    CFrame.new(0, 0.98, Z),
                    Kit.Colors.Gold
                )
            end
        end)

        Kit.Merge("Rails", "Metal", function(Parent: Folder)
            for Index: number = 0, 47 do
                local Turn: CFrame = CFrame.Angles(0, Index * math.pi / 24, 0)
                for _, Offset: number in {-0.36, 0.36} do
                    local Radius: number = TrackRadius + Offset
                    Kit.Shape(
                        Parent,
                        "Block",
                        "Metal",
                        Vector3.new(0.09, 0.1, Radius * math.pi / 24 + 0.02),
                        Turn * CFrame.new(Radius, 0.13, 0),
                        Kit.Colors.Gold
                    )
                end
            end
        end)

        Kit.Merge("Sleepers", "Wood", function(Parent: Folder)
            for Index: number = 0, 43 do
                local Turn: CFrame = CFrame.Angles(0, Index * math.pi / 22, 0)
                Kit.Shape(
                    Parent,
                    "Block",
                    "Wood",
                    Vector3.new(1.16, 0.09, 0.26),
                    Turn * CFrame.new(TrackRadius, 0.045, 0),
                    Kit.Colors.Kraft
                )
            end
        end)
    end

    local function Noise(Parent: BasePart, Name: string, Id: string, Volume: number, Looped: boolean): ()
        local Object: Sound = Instance.new("Sound")
        Object.Name = Name
        Object.SoundId = Id
        Object.Volume = Volume
        Object.Looped = Looped
        Object.RollOffMode = Enum.RollOffMode.InverseTapered
        Object.RollOffMinDistance = 4
        Object.RollOffMaxDistance = 22
        Object.Parent = Parent
    end

    MakeTrain()

    local Track: Folder = Kit.Start("Track")
    Kit.Stamp(Track, "Sleepers", CFrame.new(Kit.TreeBase) * CFrame.new(Kit.Templates.Sleepers.Position))
    Kit.Stamp(Track, "Rails", CFrame.new(Kit.TreeBase) * CFrame.new(Kit.Templates.Rails.Position))

    local Train: Folder = Kit.Start("Train")
    Train:SetAttribute("Center", Kit.TreeBase + Vector3.new(0, 0.18, 0))
    Train:SetAttribute("Radius", TrackRadius)

    for Index: number, Name: string in {"Engine", "Tender", "GiftWagon", "LogWagon", "Caboose"} do
        local Car: Model = Instance.new("Model")
        Car.Name = `{Index}{Name}`

        local Angle: number = 1.2 - (Index - 1) * 2.3 / TrackRadius
        local Rail: CFrame = CFrame.new(Kit.TreeBase + Vector3.new(0, 0.18, 0))
            * CFrame.Angles(0, Angle, 0)
            * CFrame.new(TrackRadius, 0, 0)
        local Body: BasePart = Kit.Stamp(Car, Name, Rail * CFrame.new(Kit.Templates[Name].Position))
        Body.Name = "Body"
        Body:SetAttribute("Offset", CFrame.new(Kit.Templates[Name].Position))

        for _, Z: number in {-0.58, 0.58} do
            Kit.Stamp(Car, "Axle", Rail * CFrame.new(0, 0.27, Z)):SetAttribute("Offset", CFrame.new(0, 0.27, Z))
        end
        Car.Parent = Train

        if Name == "Engine" then
            local Stack: Attachment = Instance.new("Attachment")
            Stack.Name = "Chimney"
            Stack.Position = Vector3.new(0, 1.6, -0.72) - Kit.Templates[Name].Position
            Stack.Parent = Body

            local Smoke: ParticleEmitter = Instance.new("ParticleEmitter")
            Smoke.Name = "Smoke"
            Smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
            Smoke.Color = ColorSequence.new(Kit.Colors.Cream)
            Smoke.Rate = 9
            Smoke.Lifetime = NumberRange.new(1.2, 1.8)
            Smoke.Speed = NumberRange.new(0.7, 1.1)
            Smoke.Drag = 0.6
            Smoke.SpreadAngle = Vector2.new(12, 12)
            Smoke.Rotation = NumberRange.new(0, 360)
            Smoke.RotSpeed = NumberRange.new(-20, 20)
            Smoke.LightInfluence = 0.5
            Smoke.Size = NumberSequence.new(0.3, 1.1)
            Smoke.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.15),
                NumberSequenceKeypoint.new(1, 1)
            })
            Smoke.Parent = Stack

            Noise(Body, "Rolling", "rbxassetid://9120228355", 0.16, true)
            Noise(Body, "Whistle", "rbxassetid://9120223578", 0.1, false)
        end
    end

    return `track {Kit.Finish(Track)}, train {Kit.Finish(Train)}`
end