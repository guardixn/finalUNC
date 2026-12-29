return function(Kit: any): string
    Kit.Merge("Candle", "Paint", function(Parent: Folder)
        local Upright: CFrame = CFrame.Angles(0, 0, math.pi / 2)
        Kit.Shape(
            Parent,
            "Cylinder",
            "Paint",
            Vector3.new(0.08, 0.5, 0.5),
            CFrame.new(0, 0.04, 0) * Upright,
            Kit.Colors.Gold
        )
        Kit.Shape(
            Parent,
            "Cylinder",
            "Paint",
            Vector3.new(0.16, 0.3, 0.3),
            CFrame.new(0, 0.12, 0) * Upright,
            Kit.Colors.Gold
        )
        Kit.Shape(
            Parent,
            "Cylinder",
            "Paint",
            Vector3.new(0.9, 0.2, 0.2),
            CFrame.new(0, 0.6, 0) * Upright,
            Kit.Colors.Cream
        )
        Kit.Shape(
            Parent,
            "Cylinder",
            "Paint",
            Vector3.new(0.1, 0.03, 0.03),
            CFrame.new(0, 1.09, 0) * Upright,
            Kit.Colors.Dark
        )
    end)

    local Candles: Folder = Kit.Start("Candles")
    for _, Middle: Vector3 in
        {
            Vector3.new(14, 6, -26.45),
            Vector3.new(22, 6, -26.45),
            Vector3.new(30, 6, -26.45),
            Vector3.new(-30, 8, 26.45),
            Vector3.new(32, 8, 26.45)
        }
    do
        for Index: number = -1, 1 do
            local Foot: Vector3 = Middle + Vector3.new(Index * 0.75, 0, 0)
            local Size: Vector3 = Kit.Templates.Candle.Size * Vector3.new(1, 1.2 - math.abs(Index) * 0.35, 1)
            Kit.Stamp(Candles, "Candle", CFrame.new(Foot + Vector3.new(0, Size.Y / 2, 0)), Size)

            local Flame: Part = Kit.Shape(
                Candles,
                "Block",
                "Glow",
                Vector3.new(0.13, 0.34, 0.13),
                CFrame.new(Foot + Vector3.new(0, Size.Y + 0.1, 0))
            )
            Flame.Name = "Flame"
            local Round: SpecialMesh = Instance.new("SpecialMesh")
            Round.MeshType = Enum.MeshType.Sphere
            Round.Parent = Flame
        end
    end

    return Kit.Finish(Candles)
end