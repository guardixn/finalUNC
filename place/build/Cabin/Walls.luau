type Opening = {number}

local Width: number = 2.06
local Step: number = 1.8

local FrontOpenings: {Opening} = {{-30.7, -21.3, 4, 16.4}, {-14.6, 34.6, 5.9, 21.9}}
local BackOpenings: {Opening} = {{-33.4, -26.6, 7.7, 14.7}, {28.6, 35.4, 7.7, 14.7}}

local function GetSpans(Y: number, Min: number, Max: number, Openings: {Opening}): {{number}}
    local Spans: {{number}} = {}
    local Cursor: number = Min

    for _, v: Opening in Openings do
        if Y + 0.85 > v[3] and Y - 0.85 < v[4] then
            table.insert(Spans, {Cursor, v[1]})
            Cursor = v[2]
        end
    end

    table.insert(Spans, {Cursor, Max})

    return Spans
end

return function(Cabin: any): string
    local Folder: Folder = Cabin.Start("Walls")
    local Rng: Random = Cabin.Random

    local function AddRow(Along: Vector3, Origin: Vector3, Min: number, Max: number): ()
        local Cursor: number = Min

        while Cursor < Max - 0.1 do
            local Length: number = Rng:NextNumber(14, 21)
            if Max - Cursor - Length < 8 then
                Length = Max - Cursor
            end

            local From: Vector3 = Origin + Along * Cursor
            Cabin.Log(Folder, "Log", From, From + Along * Length, Width)
            Cursor += Length
        end
    end

    local function AddCore(Min: Vector3, Max: Vector3): ()
        Cabin.Solid(Cabin.Box(Folder, "Chink", Min, Max))
    end

    local function AddFrontCore(Min: number, Max: number, Bottom: number, Top: number): ()
        AddCore(Vector3.new(Min, Bottom, -27.5), Vector3.new(Max, Top, -26.5))
    end

    local function AddBackCore(Min: number, Max: number, Bottom: number, Top: number): ()
        AddCore(Vector3.new(Min, Bottom, 26.5), Vector3.new(Max, Top, 27.5))
    end

    AddFrontCore(-41.5, -30.5, 3, 24.2)
    AddFrontCore(-30.5, -21.5, 16.2, 24.2)
    AddFrontCore(-21.5, -14.4, 3, 24.2)
    AddFrontCore(-14.4, 34.4, 3, 5.8)
    AddFrontCore(-14.4, 34.4, 21.6, 24.2)
    AddFrontCore(34.4, 41.5, 3, 24.2)

    AddBackCore(-41.5, -33.2, 3, 24.2)
    AddBackCore(-26.8, 28.8, 3, 24.2)
    AddBackCore(35.2, 41.5, 3, 24.2)

    for _, X: number in {-30, 32} do
        AddBackCore(X - 3.2, X + 3.2, 3, 7.8)
        AddBackCore(X - 3.2, X + 3.2, 14.2, 24.2)
    end

    for _, Side: number in {-1, 1} do
        local X: number = Side * 41

        AddCore(Vector3.new(X - 0.5, 3, -27.4), Vector3.new(X + 0.5, 24.9, 27.4))

        for _, Half: number in {-1, 1} do
            Cabin.Solid(
                Cabin.Part(Folder, "Chink", Vector3.new(1 + Half * 0.01, 3.4, 34), Cabin.GetRoof(Half, X, 17, -1.6))
            )
        end
    end

    AddCore(Vector3.new(-41.5, 24.8, -5.8), Vector3.new(-40.5, 39, 5.8))

    for Row: number = 0, 10 do
        local Y: number = 4.9 + Row * Step

        for _, v: {number} in GetSpans(Y, -43.6, 43.6, FrontOpenings) do
            AddRow(Vector3.xAxis, Vector3.new(0, Y, -27), v[1], v[2])
        end

        for _, v: {number} in GetSpans(Y, -43.6, 43.6, BackOpenings) do
            AddRow(Vector3.xAxis, Vector3.new(0, Y, 27), v[1], v[2])
        end
    end

    for Row: number = 0, 11 do
        local Y: number = 4 + Row * Step
        local Reach: number = math.min(29.6, (Cabin.Ridge - Y - 0.6) * 1.4)

        for _, Side: number in {-1, 1} do
            AddRow(Vector3.zAxis, Vector3.new(Side * 41, Y, 0), -Reach, Reach)
        end
    end

    for _, Side: number in {-1, 1} do
        for _, Face: number in {-1, 1} do
            Cabin.Log(
                Folder,
                "Timber",
                Vector3.new(Side * 39.75, 4, Face * 25.75),
                Vector3.new(Side * 39.75, 23.2, Face * 25.75),
                1.5
            )
        end
    end

    local function AddSkirt(From: Vector3, To: Vector3): ()
        Cabin.Part(
            Folder,
            "Trim",
            Vector3.new(0.4, 0.8, (To - From).Magnitude),
            CFrame.lookAt((From + To) / 2, To) + Vector3.new(0, 0.4, 0)
        )
        Cabin.Rod(Folder, "Trim", From + Vector3.new(0, 0.8, 0), To + Vector3.new(0, 0.8, 0), 0.4)
    end

    AddSkirt(Vector3.new(-39.1, 4, -26), Vector3.new(-30.9, 4, -26))
    AddSkirt(Vector3.new(-21.1, 4, -26), Vector3.new(39.1, 4, -26))
    AddSkirt(Vector3.new(-39.1, 4, 26), Vector3.new(39.1, 4, 26))
    AddSkirt(Vector3.new(40, 4, -25.1), Vector3.new(40, 4, 25.1))
    AddSkirt(Vector3.new(-40, 4, -25.1), Vector3.new(-40, 4, -9.4))
    AddSkirt(Vector3.new(-40, 4, 9.4), Vector3.new(-40, 4, 25.1))
    AddSkirt(Vector3.new(40, 15.9, -25.1), Vector3.new(40, 15.9, 25.1))
    AddSkirt(Vector3.new(25.2, 15.9, 26), Vector3.new(39.1, 15.9, 26))
    AddSkirt(Vector3.new(25.2, 15.9, -26.1), Vector3.new(39.1, 15.9, -26.1))

    for _, Side: number in {-1, 1} do
        for Index: number = 0, 33 do
            local Z: number = -26.35 + Index * 1.55
            local Near: number = math.abs(Z) < 0.78 and 0 or math.abs(Z) - 0.775
            local Top: number = Cabin.GetRoofHeight(Near) + 0.1
            local Bottom: number = 24.7

            if Near < 18.2 and (Side == 1 or Near > 5.2) then
                Bottom = math.max(Bottom, 37.9 - Near * 20 / 28)
            end

            if Top - Bottom > 0.3 then
                Cabin.Box(
                    Folder,
                    "Pine",
                    Vector3.new(Side * 40.3 - 0.2, Bottom, Z - 0.755),
                    Vector3.new(Side * 40.3 + 0.2, Top, Z + 0.755)
                )
            end
        end

        Cabin.Timber(
            Folder,
            "Timber",
            Vector3.new(Side * 40.2, 24.7, -23.4),
            Vector3.new(Side * 40.2, 24.7, 23.4),
            1,
            0.9
        )
    end

    return Cabin.Finish(Folder)
end