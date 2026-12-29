return function(Kit: any): string
    Kit.Merge("Cuff", "Paint", function(Parent: Folder)
        Kit.Shape(
            Parent,
            "Cylinder",
            "Paint",
            Vector3.new(0.5, 0.94, 0.94),
            CFrame.Angles(0, 0, math.pi / 2),
            Kit.Colors.Cream
        )
        Kit.Shape(
            Parent,
            "Cylinder",
            "Paint",
            Vector3.new(0.36, 1, 1),
            CFrame.Angles(0, 0, math.pi / 2),
            Kit.Colors.Cream
        )
    end)

    local Stockings: Folder = Kit.Start("Stockings")
    for Index: number = 0, 6 do
        local Z: number = -7.5 + Index * 2.5
        local Size: Vector3 = Vector3.new(1.05, 2.4, 1.85) * Kit.Seed:NextNumber(0.94, 1.04)
        local Turn: CFrame = CFrame.new(-31.55, 11.6, Z)
            * CFrame.Angles(Kit.Seed:NextNumber(-0.05, 0.05), Kit.Seed:NextNumber(-0.12, 0.12), 0)
        local Sock: MeshPart = Kit.Stamp(Stockings, "Stocking", Turn, Size)
        Kit.Shape(Stockings, "Cylinder", "Metal", Vector3.new(0.5, 0.09, 0.09), CFrame.new(-31.85, 12.85, Z))

        if Index % 2 == 1 then
            Sock.TextureID = ""
            Sock.Color = Kit.Colors.Green
            Kit.Stamp(
                Stockings,
                "Cuff",
                Turn * CFrame.new(0, Size.Y * 0.33, Size.Z * 0.075),
                Vector3.new(Size.X * 1.1, Size.Y * 0.27, Size.Z * 0.88)
            )
        end
    end

    return Kit.Finish(Stockings)
end