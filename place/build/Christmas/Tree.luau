type Tip = {
    Position: Vector3,
    Out: Vector3,
    Height: number,
    Tier: number
}

local WindowSide: number = -0.6
local Tips: {Tip} = {}

return function(Kit: any): string
    local function MakeStar(): ()
        Kit.Merge("Topper", "Metal", function(Parent: Folder)
            for Index: number = 0, 4 do
                local Turn: CFrame = CFrame.Angles(0, 0, Index * math.pi * 2 / 5)
                for Corner: number = 0, 3 do
                    local Spin: CFrame = Turn
                        * CFrame.new(0, 0.6, 0)
                        * CFrame.Angles(0, math.pi / 4 + Corner * math.pi / 2, 0)
                    Kit.Shape(
                        Parent,
                        "CornerWedge",
                        "Metal",
                        Vector3.new(0.5, 1.2, 0.5),
                        Spin * CFrame.new(-0.25, 0, 0.25)
                    )
                end
            end
        end)
    end

    local function MakeOrnaments(): ()
        Kit.Merge("WoodStar", "Wood", function(Parent: Folder)
            Kit.StarPrism(Parent, CFrame.new(), 0.42, 0.08, "Wood", Kit.Colors.Birch)
            Kit.Shape(Parent, "Ball", "Wood", Vector3.one * 0.16, CFrame.new(), Kit.Colors.Red)
        end)

        Kit.Merge("WoodFlake", "Wood", function(Parent: Folder)
            for Index: number = 0, 2 do
                local Turn: CFrame = CFrame.Angles(0, 0, Index * math.pi / 3)
                Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.07, 0.9, 0.07), Turn, Kit.Colors.Birch)
                for _, Side: number in {-1, 1} do
                    for _, Lean: number in {-1, 1} do
                        local Arm: CFrame = Turn
                            * CFrame.new(Lean * 0.08, Side * 0.32, 0)
                            * CFrame.Angles(0, 0, -Lean * Side * 0.9)
                        Kit.Shape(Parent, "Block", "Wood", Vector3.new(0.06, 0.24, 0.06), Arm, Kit.Colors.Birch)
                    end
                end
            end
        end)

        Kit.Merge("CandyCane", "Paint", function(Parent: Folder)
            for Index: number = 0, 6 do
                local Turn: CFrame = CFrame.new(0, -0.42 + Index * 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2)
                Kit.Shape(
                    Parent,
                    "Block",
                    "Paint",
                    Vector3.new(0.12, 0.12, 0.12),
                    Turn,
                    Index % 2 == 0 and Kit.Colors.Cream or Kit.Colors.Red
                )
            end
            for Index: number = 0, 5 do
                local Turn: CFrame = CFrame.new(0.17, 0.36, 0)
                    * CFrame.Angles(0, 0, -(Index + 0.5) * math.pi / 5.4)
                    * CFrame.new(-0.17, 0, 0)
                Kit.Shape(
                    Parent,
                    "Block",
                    "Paint",
                    Vector3.new(0.12, 0.12, 0.12),
                    Turn * CFrame.Angles(0, 0, math.pi / 2),
                    Index % 2 == 1 and Kit.Colors.Cream or Kit.Colors.Red
                )
            end
        end)
    end

    local function GetGreen(): Color3
        local Light: number = Kit.Seed:NextNumber(0.75, 1.3)

        return Color3.fromRGB(30 * Light, 60 * Light, 42 * Light)
    end

    local function PlantBoughs(Parent: Folder): ()
        for Tier: number = 0, 13 do
            local Ratio: number = Tier / 13
            local Height: number = 3.3 + Ratio * 11
            local Reach: number = 5.6 * (1 - Ratio) ^ 0.82 + 0.75
            local Count: number = math.round(13 - Ratio * 8)
            local Pitch: number = -0.14 + Ratio * 0.9

            for Index: number = 1, Count do
                local Angle: number = (Index + (Tier % 2) / 2 + Kit.Seed:NextNumber(-0.14, 0.14)) * math.pi * 2 / Count
                local Out: Vector3 = Vector3.new(math.cos(Angle), 0, math.sin(Angle))
                local Lean: number = Pitch + Kit.Seed:NextNumber(-0.1, 0.1)
                local Direction: Vector3 = Out * math.cos(Lean) + Vector3.yAxis * math.sin(Lean)
                local Length: number = Reach * Kit.Seed:NextNumber(0.9, 1.08)
                local Width: number = math.clamp(Reach * math.pi * 2 / Count * 1.05, 1.1, 3.4)
                local Start: Vector3 = Kit.TreeBase + Vector3.new(0, Height + Kit.Seed:NextNumber(-0.2, 0.2), 0)
                local Normal: Vector3 = Vector3.yAxis * math.cos(Lean) - Out * math.sin(Lean)
                local Hidden: boolean = Out.Z < WindowSide

                Kit.Stamp(
                    Parent,
                    Hidden and "Sprig" or "Fan",
                    Kit.Along(Start, Direction, Normal, Length),
                    Vector3.new(Width, Length, Hidden and 0.9 or 0.45),
                    GetGreen()
                )
                if (Index + Tier) % 3 == 0 and not Hidden then
                    local Inner: Vector3 = Start + Direction * Length * 0.3 + Vector3.new(0, 0.12, 0)
                    Kit.Stamp(
                        Parent,
                        "Sprig",
                        Kit.Along(Inner, Direction, Normal, Length * 0.68),
                        Vector3.new(Width * 0.8, Length * 0.68, 0.9)
                    )
                end
                table.insert(
                    Tips,
                    {Position = Start + Direction * Length * 0.93, Out = Out, Height = Height, Tier = Tier}
                )
            end
        end

        for Index: number = 0, 8 do
            local Spot: CFrame = CFrame.new(Kit.TreeBase + Vector3.new(0, 4.4 + Index * 1.05, 0))
                * CFrame.Angles(0, Index * 2.4, 0)
            Kit.Stamp(
                Parent,
                "Tuft",
                Spot * CFrame.new(0.7, 0, 0) * CFrame.Angles(0, 0, -0.35),
                Vector3.new(3.9 - Index * 0.27, 2.6, 3.9 - Index * 0.27)
            ).CastShadow = Index
                    % 2
                == 0
        end
        Kit.Stamp(Parent, "Tuft", CFrame.new(Kit.TreeBase + Vector3.new(0, 14.9, 0)), Vector3.new(1.5, 3, 1.5))
    end

    local function HangOrnaments(Parent: Folder): ()
        local Colors: {Color3} =
            {Kit.Colors.Red, Kit.Colors.Gold, Kit.Colors.Cream, Kit.Colors.Red, Kit.Colors.Green, Kit.Colors.Gold}
        local Woods: {string} = {"WoodStar", "Gingerbread", "WoodFlake", "CandyCane"}

        for Index: number, v: Tip in Tips do
            if v.Tier == 0 or v.Out.Z < WindowSide then
                continue
            end

            local Face: CFrame = CFrame.lookAlong(v.Position, v.Out)
            local Scale: number = 1.15 - v.Height / 30

            if Index % 2 == 0 then
                local Size: number = Scale * Kit.Seed:NextNumber(0.55, 0.8)
                local Center: Vector3 = v.Position - Vector3.new(0, Size / 2 + 0.16, 0)
                local Color: Color3 = Colors[Index // 2 % #Colors + 1]
                Kit.Stamp(Parent, "Bauble", CFrame.new(Center), Vector3.one * Size, Color)
                Kit.Shape(
                    Parent,
                    "Block",
                    "Metal",
                    Vector3.new(0.13, 0.1, 0.13),
                    CFrame.new(Center + Vector3.new(0, Size / 2 + 0.02, 0))
                )
            elseif Index % 4 == 1 then
                local Name: string = Woods[Index // 4 % #Woods + 1]
                local Size: Vector3 = Kit.Templates[Name].Size
                local Grow: number = Scale * 0.95 / Size.Y
                Kit.Stamp(
                    Parent,
                    Name,
                    Face * CFrame.new(0, -0.5 * Scale, -0.12) * CFrame.Angles(0, 0, Kit.Seed:NextNumber(-0.15, 0.15)),
                    Size * Grow
                )
            end
        end
    end

    local function LightTree(Parent: Folder): ()
        for Index: number = 0, 119 do
            local v: Tip = Tips[Index % #Tips + 1]
            local Side: Vector3 = v.Out:Cross(Vector3.yAxis)
            local Inward: number = Kit.Seed:NextNumber(0.15, 1.1)
            Kit.Bulb(
                Parent,
                v.Position - v.Out * Inward + Side * Kit.Seed:NextNumber(-0.7, 0.7) + Vector3.new(0, 0.2, 0)
            )
        end
    end

    local function WrapRibbon(Parent: Folder): ()
        for Index: number, v: Tip in Tips do
            if v.Tier % 3 ~= 1 or v.Tier > 11 or v.Out.Z < WindowSide then
                continue
            end

            local Next: Tip = Tips[Index + 1]
            if not Next or Next.Tier ~= v.Tier then
                for Back = Index, 1, -1 do
                    if Tips[Back].Tier ~= v.Tier then
                        break
                    end
                    Next = Tips[Back]
                end
            end

            local Across: Vector3 = Next.Position - v.Position
            local Out: Vector3 = (v.Out + Next.Out).Unit
            local Size: Vector3 = Vector3.new(Across.Magnitude, 0.95 - v.Height * 0.02, 0.2 + Across.Magnitude * 0.14)
            local Middle: Vector3 = (v.Position + Next.Position) / 2
                + Out * Size.Z * 0.4
                - Vector3.new(0, Size.Y * 0.34, 0)
            Kit.Stamp(Parent, "Swag", CFrame.fromMatrix(Middle, -Across.Unit, Across:Cross(Out).Unit), Size)
        end
    end

    MakeStar()
    MakeOrnaments()
    Kit.Merge("Swag", "Satin", function(Parent: Folder)
        local function Point(Step: number): Vector3
            local X: number = Step / 4 - 1
            return Vector3.new(X, X * X * 0.5, (1 - X * X) * 0.4)
        end

        for Step: number = 0, 7 do
            local From: Vector3, To: Vector3 = Point(Step), Point(Step + 1)
            local Turn: CFrame = CFrame.lookAt((From + To) / 2, To)
            Kit.Shape(Parent, "Block", "Satin", Vector3.new(0.03, 0.2, (To - From).Magnitude + 0.02), Turn)
        end
    end)

    local Tree: Folder = Kit.Start("Tree")
    PlantBoughs(Kit.Group("Boughs", Tree))
    HangOrnaments(Kit.Group("Ornaments", Tree))
    LightTree(Kit.Group("Bulbs", Tree))
    WrapRibbon(Kit.Group("Ribbons", Tree))

    local Upright: CFrame = CFrame.new(Kit.TreeBase) * CFrame.Angles(0, 0, math.pi / 2)
    Kit.Shape(Tree, "Cylinder", "Wood", Vector3.new(13, 0.8, 0.8), Upright * CFrame.new(7, 0, 0))
    Kit.Shape(
        Tree,
        "Cylinder",
        "Paint",
        Vector3.new(0.08, 9.6, 9.6),
        Upright * CFrame.new(0.04, 0, 0),
        Kit.Colors.Cream
    )
    Kit.Shape(
        Tree,
        "Cylinder",
        "Cloth",
        Vector3.new(0.12, 8.9, 8.9),
        Upright * CFrame.new(0.06, 0, 0),
        Color3.fromRGB(196, 44, 44)
    )
    Kit.Shape(Tree, "Cylinder", "Wood", Vector3.new(1.3, 2, 2), Upright * CFrame.new(0.65, 0, 0), Kit.Colors.Kraft)
    for _, Height: number in {0.35, 1.05} do
        Kit.Shape(Tree, "Cylinder", "Metal", Vector3.new(0.14, 2.06, 2.06), Upright * CFrame.new(Height, 0, 0))
    end

    local Top: CFrame = CFrame.new(Kit.TreeBase + Vector3.new(0, 16.1, 0)) * CFrame.Angles(0, math.rad(200), 0)
    Kit.Stamp(Tree, "Topper", Top, Vector3.new(2.5, 2.38, 0.5))
    local Star: BasePart = Kit.Stamp(Tree, "Topper", Top, Vector3.new(1.9, 1.81, 0.74), Color3.fromRGB(206, 130, 84))
    Star.Name = "StarGlow"
    Star.Material = Enum.Material.Neon

    local Blocker: Part =
        Kit.Shape(Tree, "Cylinder", "Paint", Vector3.new(14, 12.2, 12.2), Upright * CFrame.new(7, 0, 0))
    Blocker.Name = "Blocker"
    Blocker.Transparency = 1
    Blocker.CanCollide = true

    local Heart: Part =
        Kit.Shape(Tree, "Block", "Paint", Vector3.one * 0.1, CFrame.new(Kit.TreeBase + Vector3.new(0, 6, 5.5)))
    Heart.Name = "TreeGlow"
    Heart.Transparency = 1
    Kit.Glow(Heart, 17, 1.1)

    return Kit.Finish(Tree)
end