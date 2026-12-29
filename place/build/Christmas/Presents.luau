return function(Kit: any): string
    local function MakePaper(): ()
        local Papers: {{Name: string, Kind: string, Back: Color3, Front: Color3}} = {
            {Name = "PaperRedStripe", Kind = "Stripe", Back = Kit.Colors.Red, Front = Kit.Colors.Paper},
            {Name = "PaperGreenDiamond", Kind = "Diamond", Back = Kit.Colors.Green, Front = Kit.Colors.Gold},
            {Name = "PaperKraftStar", Kind = "Star", Back = Kit.Colors.Kraft, Front = Kit.Colors.Cream},
            {Name = "PaperCreamDiamond", Kind = "Diamond", Back = Kit.Colors.Paper, Front = Kit.Colors.Red},
            {Name = "PaperGreenTartan", Kind = "Tartan", Back = Kit.Colors.Green, Front = Kit.Colors.Red},
            {Name = "PaperRedStar", Kind = "Star", Back = Kit.Colors.Red, Front = Kit.Colors.Gold},
            {Name = "PaperCreamStripe", Kind = "Stripe", Back = Kit.Colors.Paper, Front = Kit.Colors.Green}
        }

        for _, v: {Name: string, Kind: string, Back: Color3, Front: Color3} in Papers do
            Kit.Merge(v.Name, "Paint", function(Parent: Folder)
                local Turns: {CFrame} =
                    {CFrame.new(), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(math.pi / 2, 0, 0)}

                if v.Kind == "Stripe" then
                    for Index: number = 0, 8 do
                        local Color: Color3 = Index % 2 == 0 and v.Back or v.Front
                        Kit.Shape(
                            Parent,
                            "Block",
                            "Paint",
                            Vector3.new(2 / 9, 2, 2),
                            CFrame.new((Index - 4) * 2 / 9, 0, 0),
                            Color
                        )
                    end
                    return
                end

                Kit.Shape(Parent, "Block", "Paint", Vector3.one * 2, CFrame.new(), v.Back)
                for Index: number, Turn: CFrame in Turns do
                    if v.Kind == "Tartan" then
                        for _, Offset: number in {-0.6, 0, 0.6} do
                            local Poke: number = 2 + Index * 0.008
                            Kit.Shape(
                                Parent,
                                "Block",
                                "Paint",
                                Vector3.new(0.2, Poke, Poke),
                                Turn * CFrame.new(Offset, 0, 0),
                                v.Front
                            )
                            Kit.Shape(
                                Parent,
                                "Block",
                                "Paint",
                                Vector3.new(0.05, Poke + 0.03, Poke + 0.03),
                                Turn * CFrame.new(Offset + 0.24, 0, 0),
                                Kit.Colors.Gold
                            )
                        end
                        continue
                    end

                    if v.Kind == "Star" and Index == 3 then
                        continue
                    end

                    for Slot: number = 0, v.Kind == "Star" and 4 or 7 do
                        local Row: number = Slot // 3 + (Slot % 3 == 2 and 0.5 or 0)
                        local Spot: CFrame = Turn
                            * CFrame.new(Slot % 3 == 2 and 0 or (Slot % 3 - 0.5) * 1.05, (Row - 1) * 0.68, 0)
                        if v.Kind == "Star" then
                            Kit.StarPrism(Parent, Spot * CFrame.new(0, 0.34, 0), 0.24, 2.02, "Paint", v.Front)
                        else
                            Kit.Shape(
                                Parent,
                                "Block",
                                "Paint",
                                Vector3.new(0.2, 0.2, 2.02),
                                Spot * CFrame.Angles(0, 0, math.pi / 4),
                                v.Front
                            )
                        end
                    end
                end
            end)
        end
    end

    local function Gift(Parent: Folder, Paper: string, Size: Vector3, CF: CFrame, Ribbon: Color3, Open: boolean): ()
        local Center: CFrame = CF * CFrame.new(0, Size.Y / 2, 0)
        local Band: number = math.min(Size.X, Size.Z) * 0.13
        local Bow: number = math.clamp(math.min(Size.X, Size.Z) * 0.75, 0.5, 1.5)

        Kit.Stamp(Parent, Paper, Center, Size)
        local Core: Part = Kit.Shape(Parent, "Block", "Paint", Size * 0.98, Center)
        Core.Name = "Core"
        Core.CastShadow = true
        Core.CanCollide = true
        Kit.Shape(Parent, "Block", "Satin", Vector3.new(Band, Size.Y + 0.05, Size.Z + 0.05), Center, Ribbon)
        Kit.Shape(Parent, "Block", "Satin", Vector3.new(Size.X + 0.04, Size.Y + 0.04, Band), Center, Ribbon)

        if not Open then
            return
        end

        local Knot: BasePart = Kit.Stamp(Parent, "Bow", CF, Kit.Templates.Bow.Size * Bow / 1.4, Ribbon)
        Knot.CFrame = CF
            * CFrame.new(0, Size.Y + Knot.Size.Y / 2 + 0.02, 0)
            * CFrame.Angles(0, Kit.Seed:NextNumber(0, 1.5), 0)
    end

    MakePaper()
    Kit.Merge("Bow", "Satin", function(Parent: Folder)
        for Index: number = 0, 3 do
            Kit.BowLoop(Parent, Index * math.pi / 2, Index % 2 == 0 and 1 or 0.75, 0.3 - Index * 0.012)
        end
        Kit.Shape(Parent, "Block", "Satin", Vector3.new(0.26, 0.2, 0.34), CFrame.new(0, 0.12, 0))
        for _, Side: number in {-1, 1} do
            local Tail: CFrame = CFrame.Angles(0, Side * 0.5 + math.pi / 4, 0) * CFrame.new(Side * 0.5, 0.05, 0)
            Kit.Shape(Parent, "Block", "Satin", Vector3.new(0.8, 0.03, 0.22), Tail * CFrame.Angles(0, 0, -Side * 0.12))
        end
    end)

    local Presents: Folder = Kit.Start("Presents")
    local Papers: {string} = {
        "PaperRedStripe",
        "PaperGreenDiamond",
        "PaperKraftStar",
        "PaperCreamDiamond",
        "PaperGreenTartan",
        "PaperRedStar",
        "PaperCreamStripe"
    }
    local Ribbons: {Color3} = {
        Kit.Colors.Gold,
        Kit.Colors.Paper,
        Kit.Colors.Red,
        Kit.Colors.Green,
        Kit.Colors.Gold,
        Kit.Colors.Paper,
        Kit.Colors.Red
    }
    local Gifts: {{Angle: number, Radius: number, Size: Vector3, Top: Vector3?}} = {
        {Angle = -6, Radius = 7.5, Size = Vector3.new(1.5, 1, 1.9)},
        {Angle = 14, Radius = 7.7, Size = Vector3.new(2.4, 1.6, 2), Top = Vector3.new(1.3, 0.9, 1.1)},
        {Angle = 35, Radius = 7.5, Size = Vector3.new(1.5, 2.3, 1.5)},
        {Angle = 83, Radius = 7.8, Size = Vector3.new(2.6, 1.3, 1.9), Top = Vector3.new(1.5, 1, 1.2)},
        {Angle = 103, Radius = 7.4, Size = Vector3.new(1.4, 1.2, 1.4)},
        {Angle = 140, Radius = 7.8, Size = Vector3.new(2.2, 1.5, 2.2), Top = Vector3.new(1.2, 0.7, 1.4)},
        {Angle = 160, Radius = 7.4, Size = Vector3.new(1.2, 1.9, 1.2)},
        {Angle = 176, Radius = 7.6, Size = Vector3.new(1.7, 1, 1.3), Top = Vector3.new(1, 0.7, 0.8)},
        {Angle = 198, Radius = 7.7, Size = Vector3.new(1.6, 2, 1.6)},
        {Angle = 30, Radius = 3.2, Size = Vector3.new(1.6, 1.2, 1.4)},
        {Angle = 70, Radius = 3.3, Size = Vector3.new(1.9, 1.2, 1.5), Top = Vector3.new(1, 0.8, 0.9)},
        {Angle = 105, Radius = 3.1, Size = Vector3.new(1.3, 1.7, 1.3)},
        {Angle = 145, Radius = 3.3, Size = Vector3.new(1.8, 1, 1.5), Top = Vector3.new(0.9, 0.6, 0.9)},
        {Angle = 190, Radius = 3.2, Size = Vector3.new(1.5, 1.4, 1.5)},
        {Angle = 235, Radius = 3.2, Size = Vector3.new(1.9, 1.2, 1.4), Top = Vector3.new(0.9, 0.7, 0.9)},
        {Angle = 280, Radius = 3.2, Size = Vector3.new(1.5, 1.6, 1.5)},
        {Angle = 330, Radius = 3.2, Size = Vector3.new(1.7, 1.1, 1.7), Top = Vector3.new(0.9, 0.8, 0.9)}
    }

    local Count: number = 0
    for Index: number, v: {Angle: number, Radius: number, Size: Vector3, Top: Vector3?} in Gifts do
        local Turn: CFrame = CFrame.new(Kit.TreeBase)
            * CFrame.Angles(0, -math.rad(v.Angle), 0)
            * CFrame.new(v.Radius, v.Radius < 5 and 0.12 or 0, 0)
        local Spot: CFrame = Turn * CFrame.Angles(0, Kit.Seed:NextNumber(-0.35, 0.35), 0)
        Gift(Presents, Papers[Index % 7 + 1], v.Size, Spot, Ribbons[Index % 7 + 1], v.Top == nil)
        Count += 1

        if v.Top then
            local Upper: CFrame = Spot
                * CFrame.new(0, v.Size.Y + 0.03, 0)
                * CFrame.Angles(0, Kit.Seed:NextNumber(0.2, 0.7), 0)
            Gift(Presents, Papers[(Index + 3) % 7 + 1], v.Top, Upper, Ribbons[(Index + 3) % 7 + 1], true)
            Count += 1
        end
    end
    Presents:SetAttribute("Count", Count)
    Kit.Solids.Fuse(Presents)

    return Kit.Finish(Presents)
end