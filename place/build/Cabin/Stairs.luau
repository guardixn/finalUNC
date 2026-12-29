local Steps: number = 15
local Run: number = 17 / 15
local Rise: number = 0.75

return function(Cabin: any): string
    local Folder: Folder = Cabin.Start("Stairs")
    local Hidden: Folder = Cabin.Start("StairWalls")

    local function At(X: number, Z: number, Lift: number): Vector3
        return Vector3.new(X, 4 + (22 + Run - Z) * Rise / Run + Lift, Z)
    end

    for Step: number = 1, Steps do
        local Z: number = 22 - (Step - 1) * Run
        local Y: number = 4 + Step * Rise

        Cabin.Timber(
            Folder,
            "Board",
            Vector3.new(18.2, Y - 0.14, Z - 0.62),
            Vector3.new(22.8, Y - 0.14, Z - 0.62),
            1.5,
            0.28
        )
        Cabin.Box(Folder, "Trim", Vector3.new(18.3, Y - Rise, Z - 0.22), Vector3.new(22.7, Y - 0.26, Z - 0.1))
    end

    for _, X: number in {18.15, 22.85} do
        Cabin.Timber(Folder, "Timber", At(X, 22.6, -0.35), At(X, 5.1, -0.35), 0.5, 1.5)

        for _, Z: number in {21.7, 16.46, 10.94, 5.42} do
            local Foot: Vector3 = At(X, Z, -0.2)
            local Newel: boolean = Z > 21

            Cabin.Log(
                Folder,
                "Log",
                Foot - Vector3.new(0, Newel and 0.9 or 0, 0),
                Foot + Vector3.new(0, Newel and 4.4 or 3.7, 0),
                Newel and 0.9 or 0.6
            )

            if Newel then
                Cabin.Rod(Folder, "Iron", Foot + Vector3.new(0, 4.4, 0), Foot + Vector3.new(0, 4.62, 0), 0.8)
            end
        end

        Cabin.Log(Folder, "Log", At(X, 21.7, 3.2), At(X, 5.4, 3.2), 0.55)

        for Index: number = 0, 11 do
            if Index % 4 ~= 3 then
                Cabin.Branch(Folder, At(X, 20.6 - Index * 1.38, 0.2), 2.9, Vector3.zAxis)
            end
        end

        local Slope: CFrame = CFrame.lookAt(At(X, 12.96, 1.7), At(X, 5, 1.7))
        Cabin.Solid(Cabin.Part(Hidden, "Hidden", Vector3.new(0.5, 5, 19.1), Slope))
        Cabin.Solid(Cabin.Box(Hidden, "Hidden", Vector3.new(X - 0.25, 4, 19.4), Vector3.new(X + 0.25, 8.8, 22.2)))
    end

    local Low: Vector3, High: Vector3 = Vector3.new(20.5, 4, 22.45), Vector3.new(20.5, 16, 4.95)
    local Turn: CFrame = CFrame.lookAt((Low + High) / 2, High)
    Cabin.Solid(
        Cabin.Part(Hidden, "Hidden", Vector3.new(4.8, 0.8, (High - Low).Magnitude), Turn * CFrame.new(0, -0.4, 0))
    )

    for _, X: number in {18.2, 22.8} do
        for Index: number = 0, 4 do
            local Z: number = 21.4 - Index * 1.25
            local High: number = At(X, Z - 0.6, -1.2).Y

            if High > 4.4 then
                Cabin.Box(
                    Folder,
                    "Board",
                    Vector3.new(X - 0.1, 4, Z - 1.22),
                    Vector3.new(X + 0.1, High + 0.5, Z - 0.02)
                )
            end
        end
    end

    local Height: number = At(20.5, 15.1, -1).Y
    Cabin.Solid(Cabin.Box(Folder, "Timber", Vector3.new(18.2, 4, 14.95), Vector3.new(22.8, Height, 15.15)))

    for Index: number = 0, 3 do
        local X: number = 18.4 + Index * 1.075
        Cabin.Timber(
            Folder,
            "Board",
            Vector3.new(X + 0.52, 4, 14.88),
            Vector3.new(X + 0.52, Height - 0.1, 14.88),
            1.04,
            0.16,
            Vector3.zAxis
        )
    end

    local Elf: Vector3 = Vector3.new(18.1, 4, 16.9)
    Cabin.Rod(Folder, "Trim", Elf + Vector3.new(-0.12, 1.5, 0), Elf + Vector3.new(0.1, 1.5, 0), 1.9)
    Cabin.Box(Folder, "Trim", Elf + Vector3.new(-0.12, 0, -0.95), Elf + Vector3.new(0.1, 1.5, 0.95))
    Cabin.Rod(Folder, "Door", Elf + Vector3.new(-0.2, 1.5, 0), Elf + Vector3.new(0, 1.5, 0), 1.5)
    Cabin.Box(Folder, "Door", Elf + Vector3.new(-0.2, 0.06, -0.75), Elf + Vector3.new(0, 1.5, 0.75))
    Cabin.Rod(Folder, "Glow", Elf + Vector3.new(-0.24, 1.55, 0), Elf + Vector3.new(-0.1, 1.55, 0), 0.62)
    Cabin.Box(Folder, "Trim", Elf + Vector3.new(-0.27, 1.22, -0.03), Elf + Vector3.new(-0.1, 1.88, 0.03))
    Cabin.Box(Folder, "Trim", Elf + Vector3.new(-0.27, 1.52, -0.33), Elf + Vector3.new(-0.1, 1.58, 0.33))
    Cabin.Rod(Folder, "Brass", Elf + Vector3.new(-0.34, 0.85, 0.5), Elf + Vector3.new(-0.18, 0.85, 0.5), 0.16)
    Cabin.Box(Folder, "Slab", Elf + Vector3.new(-0.62, 0, -0.95), Elf + Vector3.new(-0.1, 0.12, 0.95))

    for _, Y: number in {0.4, 1.2} do
        Cabin.Box(Folder, "Iron", Elf + Vector3.new(-0.23, Y - 0.05, -0.76), Elf + Vector3.new(-0.1, Y + 0.05, -0.3))
    end

    Cabin.Solid(Cabin.Box(Hidden, "Hidden", Vector3.new(18, 4, 15), Vector3.new(23, 5.5, 20)))

    return `{Cabin.Finish(Folder)}, hidden {Cabin.Finish(Hidden)}`
end