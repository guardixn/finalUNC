local Top: number = 16
local Gate: {number} = {-0.6, 5.1}

return function(Cabin: any): string
    local Folder: Folder = Cabin.Start("Loft")
    local Hidden: Folder = Cabin.Start("LoftWalls")
    local Rng: Random = Cabin.Random

    Cabin.Solid(Cabin.Box(Folder, "Gap", Vector3.new(24.1, 15.3, -26.4), Vector3.new(40.4, 15.96, 26.4)))
    Cabin.Solid(Cabin.Box(Folder, "Gap", Vector3.new(18.1, 15.3, -0.4), Vector3.new(24.2, 15.96, 5)))

    local Edge: number = 24

    while Edge < 39.9 do
        local Wide: number = math.min(Rng:NextNumber(1.3, 1.9), 40 - Edge)
        if 40 - Edge - Wide < 0.8 then
            Wide = 40 - Edge
        end

        local Cursor: number = -26

        while Cursor < 25.9 do
            local Length: number = Rng:NextNumber(10, 18)
            if 26 - Cursor - Length < 6 then
                Length = 26 - Cursor
            end

            Cabin.Box(
                Folder,
                "Board",
                Vector3.new(Edge + 0.02, Top - 0.25, Cursor + 0.02),
                Vector3.new(Edge + Wide - 0.02, Top + Rng:NextNumber(-0.02, 0.02), Cursor + Length - 0.02)
            ).CastShadow =
                false
            Cursor += Length
        end

        Edge += Wide
    end

    for Index: number = 0, 3 do
        local Z: number = -0.5 + Index * 1.375
        Cabin.Box(
            Folder,
            "Board",
            Vector3.new(18, Top - 0.25, Z + 0.03),
            Vector3.new(23.97, Top + Rng:NextNumber(-0.02, 0.02), Z + 1.345)
        )
    end

    for Index: number = 0, 25 do
        local Z: number = -25 + Index * 2
        Cabin.Box(Folder, "Ceiling", Vector3.new(24.6, 15.1, Z - 0.97), Vector3.new(40.1, 15.32, Z + 0.97)).CastShadow =
            false
    end

    Cabin.Box(Folder, "Ceiling", Vector3.new(18.2, 15.1, -0.3), Vector3.new(24, 15.32, 4.9)).CastShadow = false

    for Index: number = 0, 10 do
        local Z: number = -25 + Index * 5
        Cabin.Log(Folder, "Timber", Vector3.new(24.8, 14.72, Z), Vector3.new(40.2, 14.72, Z), 0.85)
    end

    for _, v: {number} in {{-26.4, -13}, {-13, 6}, {6, 26.4}} do
        Cabin.Log(Folder, "Timber", Vector3.new(24.4, 14.9, v[1]), Vector3.new(24.4, 14.9, v[2]), 1.5)
    end

    Cabin.Log(Folder, "Timber", Vector3.new(18, 14.9, 0.1), Vector3.new(24.4, 14.9, 0.1), 0.95)
    Cabin.Log(Folder, "Timber", Vector3.new(18.5, 14.9, -0.5), Vector3.new(18.5, 14.9, 5.2), 0.95)

    for _, Z: number in {-13, 5.6} do
        Cabin.Log(Folder, "Log", Vector3.new(24.4, 3.9, Z), Vector3.new(24.4, 14.6, Z), 1.7)
        Cabin.Rod(Folder, "Iron", Vector3.new(24.4, 13.6, Z), Vector3.new(24.4, 13.9, Z), 1.78)
        Cabin.Rod(Folder, "Slab", Vector3.new(24.4, 3.9, Z), Vector3.new(24.4, 4.35, Z), 2.3)

        local Post: Part = Cabin.Rod(Hidden, "Hidden", Vector3.new(24.4, 4, Z), Vector3.new(24.4, 15.4, Z), 2.1)
        Cabin.Solid(Post)

        for _, Side: number in {-1, 1} do
            if Z < 0 or Side == -1 then
                Cabin.Log(
                    Folder,
                    "Timber",
                    Vector3.new(24.4, 11.2, Z + Side * 0.6),
                    Vector3.new(24.4, 14.5, Z + Side * 3.6),
                    0.7
                )
            end
        end

        Cabin.Log(Folder, "Timber", Vector3.new(25, 11.2, Z), Vector3.new(28, 14.5, Z), 0.7)
    end

    for _, Z: number in {-25.6, 25.6} do
        Cabin.Log(Folder, "Log", Vector3.new(24.4, 3.9, Z), Vector3.new(24.4, 14.6, Z), 1.3)
    end

    Cabin.Rod(Folder, "Iron", Vector3.new(20, 15.2, -0.3), Vector3.new(20, 30.4, -0.3), 0.14)
    Cabin.Rod(Folder, "Iron", Vector3.new(20, 14.3, -0.1), Vector3.new(20, 14.45, -0.1), 0.6)

    local function AddRail(From: Vector3, To: Vector3, Posts: number): ()
        local Line: Vector3 = To - From
        local Rise: Vector3 = Vector3.yAxis

        for Index: number = 0, Posts do
            local Foot: Vector3 = From + Line * (Index / Posts)
            Cabin.Log(Folder, "Log", Foot - Rise * 0.5, Foot + Rise * 3.9, 0.62)
            Cabin.Rod(Folder, "Iron", Foot + Rise * 3.86, Foot + Rise * 4, 0.5)
        end

        Cabin.Log(Folder, "Log", From + Rise * 3.4, To + Rise * 3.4, 0.6)
        Cabin.Log(Folder, "Log", From + Rise * 0.6, To + Rise * 0.6, 0.42)

        local Count: number = Posts * 3

        for Index: number = 0, Count - 1 do
            Cabin.Branch(
                Folder,
                From + Line * ((Index + 0.5 + Rng:NextNumber(-0.08, 0.08)) / Count) + Rise * 0.55,
                2.8,
                Line.Unit
            )
        end

        Cabin.Solid(
            Cabin.Part(
                Hidden,
                "Hidden",
                Vector3.new(0.5, 4.4, Line.Magnitude + 0.4),
                CFrame.lookAt((From + To) / 2, To) + Rise * 1.9
            )
        )
    end

    AddRail(Vector3.new(24.3, Top, -25.6), Vector3.new(24.3, Top, Gate[1]), 5)
    AddRail(Vector3.new(24.3, Top, Gate[2]), Vector3.new(24.3, Top, 25.6), 4)
    AddRail(Vector3.new(18.3, Top, Gate[1] + 0.3), Vector3.new(23.8, Top, Gate[1] + 0.3), 1)
    AddRail(Vector3.new(18.3, Top, Gate[1] + 0.3), Vector3.new(18.3, Top, 4.8), 1)

    return `{Cabin.Finish(Folder)}, hidden {Cabin.Finish(Hidden)}`
end