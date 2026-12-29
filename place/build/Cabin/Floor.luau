return function(Cabin: any): string
    local Folder: Folder = Cabin.Start("Floor")
    local Rng: Random = Cabin.Random

    Cabin.Solid(Cabin.Box(Folder, "Gap", Vector3.new(-41, 2, -27), Vector3.new(41, 3.97, 27)))

    local Nails: BasePart = Cabin.Shape("Nails", function(Parent: Folder)
        local Heads: {BasePart} = {}

        for _, X: number in {-0.24, 0.24} do
            for _, Z: number in {-0.5, 0.5} do
                local Turn: CFrame = CFrame.Angles(0, #Heads * 0.4, 0)
                table.insert(
                    Heads,
                    Cabin.Part(Parent, "Nail", Vector3.new(0.075, 0.04, 0.075), CFrame.new(X, 0, Z) * Turn)
                )
            end
        end

        return Cabin.Join(Heads)
    end)

    local Widths: {number} = {}
    local Total: number = 0

    for Index: number = 1, 31 do
        Widths[Index] = Rng:NextNumber(1.35, 2.05)
        Total += Widths[Index]
    end

    local Edge: number = -26

    for _, v: number in Widths do
        local Wide: number = v * 52 / Total
        local Center: number = Edge + Wide / 2
        local Stop: number = math.abs(Center) < 9 and -33.3 or -40
        local Cursor: number = 40

        while Cursor > Stop + 0.1 do
            local Length: number = Rng:NextNumber(9, 19)
            if Cursor - Length - Stop < 6 then
                Length = Cursor - Stop
            end

            local Top: number = 4 + Rng:NextNumber(-0.022, 0.022)
            Cabin.Box(
                Folder,
                "Board",
                Vector3.new(Cursor - Length + 0.025, Top - 0.3, Edge + 0.03),
                Vector3.new(Cursor - 0.025, Top, Edge + Wide - 0.03)
            ).CastShadow =
                false

            if Cursor < 39 then
                Cabin.Stamp(Folder, "Nail", Nails, CFrame.new(Cursor, Top - 0.01, Center))
            end

            Cursor -= Length
        end

        Edge += Wide
    end

    return Cabin.Finish(Folder)
end