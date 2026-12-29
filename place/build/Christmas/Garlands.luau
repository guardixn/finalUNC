return function(Kit: any): string
    local function Drape(Parent: Folder, Points: {Vector3}, Sag: number, Step: number, Scale: number): ()
        local Slot: number = 0
        for Index: number = 1, #Points - 1 do
            local From: Vector3, To: Vector3 = Points[Index], Points[Index + 1]
            local Count: number = math.max(math.round((To - From).Magnitude / Step), 1)

            local function At(Ratio: number): Vector3
                return From:Lerp(To, Ratio) - Vector3.new(0, 4 * Sag * Ratio * (1 - Ratio), 0)
            end

            for Piece: number = 0, Count - 1 do
                local Start: Vector3 = At(Piece / Count)
                local Run: Vector3 = At((Piece + 1) / Count) - Start
                local Bend: Vector3 = Vector3.new(
                    Kit.Seed:NextNumber(-0.22, 0.22),
                    Kit.Seed:NextNumber(-0.15, 0.3),
                    Kit.Seed:NextNumber(-0.22, 0.22)
                )
                local Direction: Vector3 = (Run.Unit + Bend).Unit
                local Length: number = Step * Kit.Seed:NextNumber(1.35, 1.6)
                local Size: Vector3 = Vector3.new(0.95, 0, 0.8) * Scale * Kit.Seed:NextNumber(0.9, 1.15)
                    + Vector3.new(0, Length, 0)
                Kit.Stamp(
                    Parent,
                    "Sprig",
                    Kit.Along(Start - Direction * Length * 0.2, Direction, Vector3.yAxis, Length),
                    Size
                )

                Slot += 1
                local Side: number = Slot % 2 == 0 and 0.36 or -0.36
                local Spread: Vector3 = Run.Unit:Cross(Vector3.yAxis) * Side
                    + Vector3.new(0, Kit.Seed:NextNumber(-0.25, 0.1), 0)
                Kit.Bulb(Parent, Start + Run / 2 + Spread * Scale, Scale)
                if Slot % 4 == 0 then
                    local Spot: CFrame = CFrame.new(Start - Vector3.new(0, 0.38 * Scale, 0))
                    Kit.Stamp(
                        Parent,
                        "Bauble",
                        Spot,
                        Vector3.one * 0.36 * Scale,
                        Slot % 8 == 0 and Kit.Colors.Gold or Kit.Colors.Red
                    )
                end
            end
        end
    end

    local Garlands: Folder = Kit.Start("Garlands")

    local Mantel: {Vector3} = {Vector3.new(-32, 10.6, -10.1), Vector3.new(-31.9, 13.2, -9.9)}
    for Index: number = 1, 6 do
        table.insert(Mantel, Vector3.new(-31.9, 13.2, -9.9 + Index * 3.3))
    end
    table.insert(Mantel, Vector3.new(-32, 10.6, 10.1))
    Drape(Kit.Group("Mantel", Garlands), Mantel, 0.12, 1.3, 0.9)

    local Railing: Folder = Kit.Group("Railing", Garlands)
    for _, v: {From: number, To: number, Count: number} in
        {{From = -25.8, To = -0.7, Count = 6}, {From = 5.2, To = 25.8, Count = 5}}
    do
        local Points: {Vector3} = {}
        for Index: number = 0, v.Count do
            table.insert(Points, Vector3.new(23.7, 19.5, v.From + (v.To - v.From) * Index / v.Count))
        end
        Drape(Railing, Points, 0.75, 1.75, 0.95)
    end

    local Windows: {Vector3} = {}
    for X: number = -14, 34, 8 do
        table.insert(Windows, Vector3.new(X, 20.7, -26))
    end
    Drape(Kit.Group("Windows", Garlands), Windows, 1.3, 1.8, 1.05)

    local Trusses: Folder = Kit.Group("Trusses", Garlands)
    for X: number = -30, 10, 10 do
        local Points: {Vector3} = {}
        for Z: number = -25.5, 25.5, 8.5 do
            table.insert(Points, Vector3.new(X, 21.9, Z))
        end
        Drape(Trusses, Points, 1.2, 2.6, 1.3)
    end

    local Strings: Folder = Kit.Group("Strings", Garlands)
    for _, v: {Vector3} in
        {
            {Vector3.new(39.75, 23.4, 24.8), Vector3.new(39.75, 23.4, 16), Vector3.new(39.75, 23.4, 7)},
            {Vector3.new(38.8, 21.9, 25.75), Vector3.new(32, 21.9, 25.75), Vector3.new(25.4, 21.9, 25.75)},
            {Vector3.new(39.75, 23.4, -7.5), Vector3.new(39.75, 23.4, -14.4), Vector3.new(39.75, 23.4, -21.5)}
        }
    do
        for Index: number = 1, #v - 1 do
            local Last: Vector3 = v[Index]
            for Step: number = 1, 9 do
                local Ratio: number = Step / 9
                local Spot: Vector3 = v[Index]:Lerp(v[Index + 1], Ratio) - Vector3.new(0, 5 * Ratio * (1 - Ratio), 0)
                Kit.Shape(
                    Strings,
                    "Block",
                    "Wood",
                    Vector3.new(0.05, 0.05, (Spot - Last).Magnitude + 0.02),
                    CFrame.lookAt((Spot + Last) / 2, Spot)
                )
                Kit.Bulb(Strings, Spot - Vector3.new(0, 0.12, 0), 1.2)
                Last = Spot
            end
        end
    end

    return Kit.Finish(Garlands)
end