return function(Kit: any): ()
    local Root: Folder = Kit.Area("Pictures", false)
    local Ink: number = 0.7

    local function Peak(Shapes: {any}, X: number, Y: number, Width: number, Height: number, Z: number): ()
        table.insert(Shapes, {
            Size = Vector3.new(0.05, Height, Width / 2),
            Frame = CFrame.new(X - Width / 4, Y + Height / 2, Z) * CFrame.Angles(0, math.pi / 2, 0),
            Kind = Enum.PartType.Wedge
        })
        table.insert(Shapes, {
            Size = Vector3.new(0.05, Height, Width / 2),
            Frame = CFrame.new(X + Width / 4, Y + Height / 2, Z) * CFrame.Angles(0, -math.pi / 2, 0),
            Kind = Enum.PartType.Wedge
        })
    end

    local function Picture(
        Name: string,
        CF: CFrame,
        Width: number,
        Height: number,
        Sky: {Color3},
        Far: Color3,
        Near: Color3,
        Ground: Color3,
        Seed: number
    ): Model
        local Group: Model = Kit.Group(Root, Name)
        local Shuffle: Random = Random.new(Seed)
        local Wood: string = Seed % 2 == 0 and "Walnut" or "Oak"
        for _, Side: number in {-1, 1} do
            Kit.Block(
                Group,
                "Frame",
                Wood,
                Vector3.new(Width + 0.7, 0.36, 0.26),
                CF * CFrame.new(0, Side * (Height / 2 + 0.17), 0)
            )
            Kit.Block(
                Group,
                "Frame",
                Wood,
                Vector3.new(0.36, Height - 0.02, 0.26),
                CF * CFrame.new(Side * (Width / 2 + 0.17), 0, 0)
            )
        end

        for Index: number, Color: Color3 in Sky do
            Kit.Block(
                Group,
                "Sky",
                "Paper",
                Vector3.new(Width, Height / #Sky, 0.06),
                CF * CFrame.new(0, Height / 2 - (Index - 0.5) * Height / #Sky, 0.08),
                Color3.new():Lerp(Color, Ink)
            )
        end

        Kit.Block(
            Group,
            "Ground",
            "Paper",
            Vector3.new(Width, Height * 0.26, 0.08),
            CF * CFrame.new(0, -Height * 0.37, 0.02),
            Color3.new():Lerp(Ground, Ink)
        )

        local Back: {any}, Caps: {any}, Front: {any}, Pines: {any} = {}, {}, {}, {}
        for Index = 0, 3 do
            local X: number = (Index - 1.5) * Width * 0.25 + Shuffle:NextNumber(-0.05, 0.05) * Width
            local Tall: number = Height * Shuffle:NextNumber(0.34, 0.58)
            local Wide: number = math.min(Width * 0.46, (Width / 2 - math.abs(X)) * 2)
            Peak(Back, X, -Height * 0.26, Wide, Tall, 0.03)
            Peak(Caps, X, -Height * 0.26 + Tall * 0.68, Wide * 0.32, Tall * 0.32, 0.015)
        end

        for Index = 0, 2 do
            local X: number = (Index - 1) * Width * 0.3
            Peak(
                Front,
                X,
                -Height * 0.3,
                math.min(Width * 0.5, (Width / 2 - math.abs(X)) * 2),
                Height * Shuffle:NextNumber(0.16, 0.26),
                -0.005
            )
        end

        for Index = 0, 8 do
            local X: number = (Index - 4) * Width * 0.105 + Shuffle:NextNumber(-0.03, 0.03) * Width
            local Tall: number = Height * Shuffle:NextNumber(0.12, 0.27)
            local Base: number = -Height * Shuffle:NextNumber(0.34, 0.44)
            if math.abs(Index - 4) < 2 then
                continue
            end

            for Level = 0, 2 do
                Peak(Pines, X, Base + Level * Tall * 0.26, Tall * (0.5 - Level * 0.11), Tall * 0.46, -0.03)
            end
        end

        Kit.Merge(Group, "Far", "Paper", Back, CF, `Far {Width} {Seed}`, Far)
        Kit.Merge(Group, "Caps", "Paper", Caps, CF, `Caps {Width} {Seed}`, Color3.fromRGB(165, 168, 172))
        Kit.Merge(Group, "Near", "Paper", Front, CF, `Near {Width} {Seed}`, Near)
        Kit.Merge(
            Group,
            "Pines",
            "Paper",
            Pines,
            CF,
            `Pines {Width} {Seed}`,
            Near:Lerp(Color3.new(0.02, 0.06, 0.05), 0.55)
        )

        return Group
    end

    local function Disc(Parent: Model, CF: CFrame, X: number, Y: number, Size: number, Color: Color3): ()
        Kit.Tube(
            Parent,
            "Moon",
            "Paper",
            0.05,
            Size,
            CF * CFrame.new(X, Y, 0.045) * CFrame.Angles(math.pi / 2, 0, 0),
            Color3.new():Lerp(Color, Ink)
        )
    end

    local function Wall(X: number, Y: number, Z: number, Yaw: number): CFrame
        return CFrame.new(X, Y, Z) * CFrame.Angles(0, math.rad(Yaw), 0)
    end

    local Dusk: {Color3} = {
        Color3.fromRGB(44, 48, 92),
        Color3.fromRGB(92, 70, 120),
        Color3.fromRGB(178, 98, 108),
        Color3.fromRGB(236, 158, 98),
        Color3.fromRGB(248, 204, 134)
    }
    local Night: {Color3} = {
        Color3.fromRGB(14, 22, 46),
        Color3.fromRGB(20, 40, 66),
        Color3.fromRGB(30, 78, 88),
        Color3.fromRGB(60, 138, 112),
        Color3.fromRGB(120, 190, 140)
    }
    local Morning: {Color3} = {
        Color3.fromRGB(122, 164, 190),
        Color3.fromRGB(160, 192, 204),
        Color3.fromRGB(204, 214, 208),
        Color3.fromRGB(240, 222, 190)
    }
    local Snow: Color3, Ice: Color3 = Color3.fromRGB(214, 222, 236), Color3.fromRGB(120, 150, 176)

    local First: CFrame = Wall(-23.3, 18.5, 25.5, 0)
    Disc(
        Picture(
            "DuskPeaks",
            First,
            5.4,
            3.4,
            Dusk,
            Color3.fromRGB(96, 78, 122),
            Color3.fromRGB(58, 56, 88),
            Color3.fromRGB(206, 160, 150),
            3
        ),
        First,
        1.1,
        -0.1,
        0.8,
        Color3.fromRGB(255, 226, 160)
    )

    local Second: CFrame = Wall(-15.6, 18.5, 25.5, 0)
    Disc(
        Picture(
            "NorthernLights",
            Second,
            5.4,
            3.4,
            Night,
            Color3.fromRGB(40, 60, 84),
            Color3.fromRGB(24, 40, 58),
            Snow,
            8
        ),
        Second,
        -1.4,
        1.1,
        0.5,
        Color3.fromRGB(240, 240, 220)
    )

    local Third: CFrame = Wall(-18, 12.4, -25.5, 180)
    Disc(
        Picture(
            "WinterMorning",
            Third,
            3,
            4,
            Morning,
            Color3.fromRGB(132, 152, 172),
            Color3.fromRGB(84, 108, 120),
            Snow,
            5
        ),
        Third,
        0.6,
        0.9,
        0.6,
        Color3.fromRGB(255, 240, 206)
    )

    Picture(
        "FrozenLake",
        Wall(26.9, 11, 25.5, 0),
        2.2,
        3,
        Morning,
        Color3.fromRGB(110, 132, 156),
        Color3.fromRGB(66, 92, 104),
        Ice,
        12
    )

    local Fifth: CFrame = Wall(-39.5, 12, 14.4, -90)
    Disc(
        Picture("DuskLake", Fifth, 4, 5, Dusk, Color3.fromRGB(110, 82, 120), Color3.fromRGB(62, 58, 86), Ice, 7),
        Fifth,
        -0.7,
        -0.1,
        0.8,
        Color3.fromRGB(255, 226, 160)
    )

    local Sixth: CFrame = Wall(39.5, 21.6, 15.5, 90)
    Disc(
        Picture("MoonPines", Sixth, 4.6, 3, Night, Color3.fromRGB(44, 66, 88), Color3.fromRGB(24, 40, 58), Snow, 10),
        Sixth,
        1.2,
        0.8,
        0.6,
        Color3.fromRGB(240, 240, 220)
    )

    local Clock: CFrame = Wall(-28.4, 15.2, 25.2, 0)
    Kit.Mesh(Root, "CuckooClock", "CuckooClock", 1.2, Clock)

    local Pendulum: Model = Kit.Group(Root, "Pendulum")
    Kit.Rod(
        Pendulum,
        "Rod",
        "Brass",
        (Clock * CFrame.new(0, 0.5, -0.1)).Position,
        (Clock * CFrame.new(0, -0.9, -0.1)).Position,
        0.06
    )
    Kit.Tube(Pendulum, "Weight", "Brass", 0.08, 0.5, Clock * CFrame.new(0, -1, -0.1) * CFrame.Angles(math.pi / 2, 0, 0))
    Pendulum.WorldPivot = Clock * CFrame.new(0, 0.5, -0.1)

    Kit.Finish(Root)
end