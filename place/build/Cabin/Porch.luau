local Deck: number = 3.6

return function(Cabin: any): string
    local Folder: Folder = Cabin.Start("Porch")
    local Rng: Random = Cabin.Random

    Cabin.Solid(Cabin.Box(Folder, "Mortar", Vector3.new(-41.7, -2, -27.7), Vector3.new(41.7, 3.3, 27.7)))
    Cabin.Solid(Cabin.Box(Folder, "Gap", Vector3.new(-35.8, 0, -39.8), Vector3.new(37.8, Deck - 0.05, -28)))
    Cabin.Timber(Folder, "Timber", Vector3.new(-36, Deck - 0.7, -39.9), Vector3.new(38, Deck - 0.7, -39.9), 0.5, 1)

    local Edge: number = -36

    while Edge < 37.9 do
        local Wide: number = math.min(Rng:NextNumber(1.7, 2.3), 38 - Edge)
        if 38 - Edge - Wide < 1 then
            Wide = 38 - Edge
        end

        Cabin.Box(
            Folder,
            "Board",
            Vector3.new(Edge + 0.04, Deck - 0.25, -40.2 - Rng:NextNumber(0, 0.12)),
            Vector3.new(Edge + Wide - 0.04, Deck + Rng:NextNumber(-0.02, 0.02), -28.1)
        ).CastShadow =
            false
        Edge += Wide
    end

    for Index: number = 1, 4 do
        local Top: number = Deck - Index * 0.72
        local Z: number = -40.2 - Index * 1.15

        Cabin.Solid(Cabin.Box(Folder, "Gap", Vector3.new(-30.3, -0.5, Z), Vector3.new(-21.7, Top - 0.25, Z + 1.15)))
        Cabin.Timber(
            Folder,
            "Board",
            Vector3.new(-30.6, Top - 0.13, Z + 0.5),
            Vector3.new(-21.4, Top - 0.13, Z + 0.5),
            1.35,
            0.26
        )
        Cabin.Box(
            Folder,
            "Snow",
            Vector3.new(-30.4, Top, Z + 0.55),
            Vector3.new(-29.1 + Index * 0.3, Top + 0.16, Z + 1.15)
        )
        Cabin.Box(
            Folder,
            "Snow",
            Vector3.new(-22.9 - Index * 0.2, Top, Z + 0.6),
            Vector3.new(-21.6, Top + 0.14, Z + 1.15)
        )
    end

    local Posts: {number} = {-35.2, -14.4, 10, 34.4}

    for Index: number, X: number in Posts do
        Cabin.Log(Folder, "Log", Vector3.new(X, Deck - 0.1, -32.4), Vector3.new(X, 17.8, -32.4), 1.15).CastShadow = true
        Cabin.Rod(Folder, "Slab", Vector3.new(X, Deck - 0.1, -32.4), Vector3.new(X, Deck + 0.45, -32.4), 1.8)
        Cabin.Solid(Cabin.Box(Folder, "Hidden", Vector3.new(X - 0.6, Deck, -33), Vector3.new(X + 0.6, 17.8, -31.8)))

        for _, Side: number in {-1, 1} do
            if (Index > 1 or Side == 1) and (Index < #Posts or Side == -1) then
                Cabin.Log(
                    Folder,
                    "Timber",
                    Vector3.new(X + Side * 0.4, 15, -32.4),
                    Vector3.new(X + Side * 2.9, 17.9, -32.4),
                    0.6
                )
            end
        end
    end

    local Joints: {number} = {-42, -14.4, 10, 42}

    for Index: number = 1, 3 do
        Cabin.Log(
            Folder,
            "Log",
            Vector3.new(Joints[Index], 18.1, -32.4),
            Vector3.new(Joints[Index + 1], 18.1, -32.4),
            1.2
        )
    end

    for _, v: {number} in {{-35.6, -30.8}, {-21.2, -14.8}} do
        for _, X: number in v do
            Cabin.Log(Folder, "Log", Vector3.new(X, Deck, -39.3), Vector3.new(X, Deck + 3.2, -39.3), 0.6)
            Cabin.Rod(Folder, "Snow", Vector3.new(X, Deck + 3.15, -39.3), Vector3.new(X, Deck + 3.4, -39.3), 0.66)
        end

        Cabin.Log(Folder, "Log", Vector3.new(v[1], Deck + 2.7, -39.3), Vector3.new(v[2], Deck + 2.7, -39.3), 0.42)
        Cabin.Rod(Folder, "Snow", Vector3.new(v[1], Deck + 2.86, -39.3), Vector3.new(v[2], Deck + 2.86, -39.3), 0.36)
        Cabin.Log(Folder, "Log", Vector3.new(v[1], Deck + 0.6, -39.3), Vector3.new(v[2], Deck + 0.6, -39.3), 0.36)

        for Index: number = 0, 3 do
            local X: number = v[1] + (Index + 0.5) * (v[2] - v[1]) / 4
            Cabin.Log(
                Folder,
                "Pine",
                Vector3.new(X - 0.5, Deck + 0.6, -39.3),
                Vector3.new(X + 0.5, Deck + 2.7, -39.3),
                0.24
            )
        end
    end

    return Cabin.Finish(Folder)
end