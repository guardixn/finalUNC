return function(Kit: any): string
    local function Wreath(Parent: Folder, Name: string, CF: CFrame, Radius: number): ()
        local Object: Folder = Kit.Group(Name, Parent)
        for Ring: number = 0, 1 do
            for Index: number = 0, 7 do
                local Turn: CFrame = CF * CFrame.Angles(0, 0, (Index + Ring / 2) * math.pi / 4)
                local Lean: number = (Ring == 0 and 0.42 or -0.38) + Kit.Seed:NextNumber(-0.12, 0.12)
                local Piece: CFrame = Turn
                    * CFrame.new(Radius * (Ring == 0 and 1.03 or 0.93), 0, 0)
                    * CFrame.Angles(0, 0, -Lean)
                Kit.Stamp(Object, "Sprig", Piece * CFrame.Angles(0, Index, 0), Vector3.new(0.56, 1.2, 0.42) * Radius)
            end
        end

        for Index: number = 0, 11 do
            local Spot: CFrame = CF
                * CFrame.Angles(0, 0, Index * math.pi / 6 + 0.2)
                * CFrame.new(Radius * (0.9 + Index % 3 * 0.1), 0, -Radius * 0.17)
            if Index % 3 == 0 then
                Kit.Stamp(
                    Object,
                    "Bauble",
                    Spot,
                    Vector3.one * Radius * 0.19,
                    Index % 2 == 0 and Kit.Colors.Red or Kit.Colors.Gold
                )
            else
                Kit.Bulb(Object, Spot.Position, Radius * 0.6)
            end
        end

        local Bow: BasePart =
            Kit.Stamp(Object, "WallBow", CF, Kit.Templates.WallBow.Size * Radius * 0.62, Kit.Colors.Red)
        Bow.CFrame = CF * CFrame.new(0, -Radius * 1.16, -Radius * 0.3) * CFrame.Angles(-math.pi / 2, 0, 0)
    end

    Kit.Merge("WallBow", "Satin", function(Parent: Folder)
        Kit.BowLoop(Parent, 0.12, 1, 0.42)
        Kit.BowLoop(Parent, math.pi - 0.12, 1, 0.41)
        Kit.Shape(Parent, "Block", "Satin", Vector3.new(0.24, 0.24, 0.36), CFrame.new(0, 0.14, 0))
        for _, Side: number in {-1, 1} do
            local Tail: CFrame = CFrame.Angles(0, Side * 0.32, 0) * CFrame.new(0, 0.06, -0.55)
            Kit.Shape(Parent, "Block", "Satin", Vector3.new(0.24, 0.03, 0.95), Tail * CFrame.Angles(Side * 0.03, 0, 0))
        end
    end)

    local Wreaths: Folder = Kit.Start("Wreaths")
    Wreath(Wreaths, "Chimney", CFrame.new(-34.6, 18, 0) * CFrame.Angles(0, -math.pi / 2, 0), 2.1)
    local Report: string = Kit.Finish(Wreaths)

    for _, Side: number in {-1, 1} do
        local Leaf: Folder = Kit.Start(`DoorWreath{Side == 1 and "Right" or "Left"}`)
        Leaf:SetAttribute("Door", "Cabin")
        Leaf:SetAttribute("Hinge", CFrame.new(-26 + Side * 4, 4, -27))
        Leaf:SetAttribute("Swing", math.rad(Side * -100))
        Leaf:AddTag("DoorLeaf")
        Wreath(Leaf, "Door", CFrame.new(-26 + Side * 2, 9.8, -26.3) * CFrame.Angles(0, math.pi, 0), 1.15)
        Report ..= `, {Kit.Finish(Leaf)}`
    end

    return Report
end