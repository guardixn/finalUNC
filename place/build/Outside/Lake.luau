local IceColor: Color3 = Color3.fromRGB(70, 104, 142)
local CrackColor: Color3 = Color3.fromRGB(168, 190, 222)
local CrackCount: number = 14
local GroupSize: number = 600

return function(Outside: any): string
    local Generator: Random = Random.new(Outside.Seed + 1)
    local Folder: Folder = Outside.Reset("Lake")
    local Center: Vector3 = Outside.Lake

    local function AddIce(): ()
        local Position: CFrame = CFrame.new(Center - Vector3.new(0, 0.3, 0)) * Outside.Upright
        local Size: Vector3 = Vector3.new(0.6, 236, 236)
        local Ice: Part = Outside.Add(Folder, "Ice", Enum.Material.Glass, IceColor, Size, Position)
        Ice.Shape = Enum.PartType.Cylinder
        Ice.Reflectance = 0.25
    end

    local Pieces: {Part} = {}

    local function AddCrack(Start: Vector3, Angle: number, Length: number, Width: number, Depth: number): ()
        local Point: Vector3 = Start
        while Length > 0 do
            local Step: number = math.min(Generator:NextNumber(5, 13), Length)
            local Next: Vector3 = Point + Vector3.new(math.cos(Angle), 0, math.sin(Angle)) * Step
            if Outside.GetShore(Next.X, Next.Z) > -4 then
                return
            end

            local Lift: Vector3 = Vector3.new(0, Generator:NextNumber(-0.02, 0.02), 0)
            local Piece: Part = Instance.new("Part")
            Piece.Size = Vector3.new(Width, 0.12, Step + Width * 0.6)
            Piece.CFrame = CFrame.lookAt((Point + Next) / 2, Next) + Lift
            table.insert(Pieces, Piece)

            if Depth > 0 and Generator:NextNumber() < 0.42 then
                local Side: number = Generator:NextInteger(0, 1) * 2 - 1
                local Turn: number = Angle + Side * Generator:NextNumber(0.5, 1.1)
                AddCrack(Next, Turn, Length * Generator:NextNumber(0.3, 0.6), Width * 0.6, Depth - 1)
            end

            Point = Next
            Length -= Step
            Width *= 0.96
            Angle += Generator:NextNumber(-0.45, 0.45)
        end
    end

    local function AddCracks(): ()
        for _ = 1, CrackCount do
            local Angle: number = Generator:NextNumber(0, math.pi * 2)
            local Reach: number = Generator:NextNumber(0.1, 0.75) * Outside.LakeRadius
            local Start: Vector3 = Center + Vector3.new(math.cos(Angle) * Reach, 0.01, math.sin(Angle) * Reach)
            local Turn: number = Generator:NextNumber(0, math.pi * 2)
            AddCrack(Start, Turn, Generator:NextNumber(60, 140), Generator:NextNumber(0.3, 0.6), 2)
        end

        for First = 1, #Pieces, GroupSize do
            local Last: number = math.min(First + GroupSize - 1, #Pieces)
            local Cracks: PartOperation = Outside.Join(table.move(Pieces, First, Last, 1, {}))
            Cracks.Name = "Cracks"
            Cracks.UsePartColor = true
            Cracks.Color = CrackColor
            Cracks.Parent = Folder
            task.wait()
        end
    end

    local function AddPier(): ()
        local Pier: Model = Outside.Group(Folder, "Pier")
        local Deck: CFrame = CFrame.lookAt(Vector3.new(6, 1.1, -86), Vector3.new(11, 1.1, -124))
        for Index = 0, 23 do
            local Turn: CFrame = CFrame.Angles(0, math.rad(Generator:NextNumber(-2, 2)), 0)
            local Board: CFrame = Deck * CFrame.new(Generator:NextNumber(-0.15, 0.15), 0, -Index * 1.45) * Turn
            local Color: Color3 = Outside.Colors.Wood:Lerp(Color3.new(0, 0, 0), Generator:NextNumber(0, 0.25))
            local Size: Vector3 = Vector3.new(Generator:NextNumber(5.7, 6.3), 0.35, 1.3)
            Outside.Add(Pier, "Board", Enum.Material.Wood, Color, Size, Board)
        end

        for Index = 0, 5 do
            for _, X: number in {-2.9, 2.9} do
                local TiltX: number, TiltZ: number =
                    Generator:NextNumber(-0.05, 0.05), Generator:NextNumber(-0.05, 0.05)
                local Spot: CFrame = Deck * CFrame.new(X, Generator:NextNumber(-0.3, 0.2), -Index * 6.4)
                local Post: CFrame = Spot * CFrame.Angles(TiltX, 0, TiltZ)
                Outside.AddPole(Pier, "Post", Outside.Colors.Wood, 5, 0.75, Post * Outside.Upright)
                Outside.AddMound(Pier, Vector3.new(1.05, 0.55, 1.05), Post * CFrame.new(0, 2.45, 0))
            end
        end
        Outside.AddLantern(Pier, Deck * CFrame.new(-2.2, 0.2, -32) * CFrame.Angles(0, math.rad(-20), 0))
    end

    AddIce()
    AddCracks()
    AddPier()
    Outside.Finish(Folder)

    return `{#Pieces} crack pieces, {#Folder:GetDescendants()} instances`
end