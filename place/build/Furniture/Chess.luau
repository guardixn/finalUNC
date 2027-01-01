local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Solids: any = nil
local Scale: number = 1.75
local Profiles: {[string]: {{number}}} = {
    P = {{0.17, 0}, {0.17, 0.03}, {0.07, 0.06}, {0.06, 0.14}, {0.11, 0.15}, {0.05, 0.17}, {0.1, 0.2}, {0.1, 0.23}, {0.05, 0.26}},
    R = {{0.19, 0}, {0.19, 0.04}, {0.11, 0.08}, {0.1, 0.22}, {0.16, 0.24}, {0.16, 0.31}},
    B = {{0.18, 0}, {0.18, 0.04}, {0.08, 0.08}, {0.06, 0.22}, {0.13, 0.23}, {0.06, 0.25}, {0.12, 0.3}, {0.03, 0.4}},
    Q = {{0.2, 0}, {0.2, 0.04}, {0.09, 0.09}, {0.07, 0.3}, {0.14, 0.31}, {0.08, 0.33}, {0.17, 0.43}, {0.04, 0.46}},
    K = {
        {0.2, 0}, {0.2, 0.04}, {0.1, 0.09}, {0.08, 0.32}, {0.15, 0.33}, {0.09, 0.35}, {0.15, 0.45}, {0.04, 0.47}, {0.04, 0.5}
    },
    N = {{0.18, 0}, {0.18, 0.04}, {0.12, 0.08}, {0.1, 0.13}}
}
-- What a turned piece cannot have: the head of the knight, the cross of the king and the slots of the rook
local Extras: {[string]: {{Vector3 | CFrame}}} = {
    N = {
        {Vector3.new(0.09, 0.22, 0.12), CFrame.new(0, 0.21, 0.01) * CFrame.Angles(-0.25, 0, 0)},
        {Vector3.new(0.08, 0.09, 0.2), CFrame.new(0, 0.29, -0.05) * CFrame.Angles(-0.35, 0, 0)},
        {Vector3.new(0.07, 0.07, 0.05), CFrame.new(0, 0.35, 0.03)}
    },
    K = {
        {Vector3.new(0.035, 0.12, 0.035), CFrame.new(0, 0.55, 0)},
        {Vector3.new(0.1, 0.035, 0.035), CFrame.new(0, 0.56, 0)}
    },
    R = {
        {Vector3.new(0.05, 0.05, 0.05), CFrame.new(0.05, 0.325, 0.05)},
        {Vector3.new(0.05, 0.05, 0.05), CFrame.new(-0.05, 0.325, 0.05)},
        {Vector3.new(0.05, 0.05, 0.05), CFrame.new(0.05, 0.325, -0.05)},
        {Vector3.new(0.05, 0.05, 0.05), CFrame.new(-0.05, 0.325, -0.05)}
    }
}

local function AddPieces(Kit: any): ()
    local Old: Instance? = ReplicatedStorage:FindFirstChild("ChessPieces")
    if Old then
        Old:Destroy()
    end

    local Store: Folder = Instance.new("Folder")
    Store.Name = "ChessPieces"
    for Letter: string, Profile: {{number}} in Profiles do
        local Larger: {{number}} = {}
        for Index: number, v: {number} in Profile do
            Larger[Index] = {v[1] * Scale, v[2] * Scale}
        end

        local Parts: {BasePart} = {Solids.Turn(Larger)}
        for _, v in Extras[Letter] or {} do
            local Place: CFrame = v[2] :: CFrame
            table.insert(
                Parts,
                Solids.Raw(Enum.PartType.Block, (v[1] :: Vector3) * Scale, Place.Rotation + Place.Position * Scale)
            )
        end

        local Low: number, High: number = Larger[1][2], Larger[#Larger][2]
        Parts[1].CFrame = CFrame.new(0, (Low + High) / 2, 0)

        local Piece: BasePart = #Parts > 1 and Solids.Combine(Parts) or Parts[1]
        Piece.Name = Letter
        Piece.Anchored = true
        Piece.CanCollide, Piece.CanTouch, Piece.CanQuery, Piece.CastShadow = false, false, false, false
        Piece.Material = Enum.Material.SmoothPlastic
        Piece.Reflectance = 0.03
        if Piece:IsA("PartOperation") then
            Piece.UsePartColor = true
        end

        Piece:SetAttribute("Home", Piece.CFrame)
        Piece.Parent = Store
    end

    Store.Parent = ReplicatedStorage
end

return function(Kit: any): ()
    local Root: Folder = Kit.Area("Chess", false)
    local Center: CFrame = CFrame.new(31.6, Kit.Floor, -18.6) * CFrame.Angles(0, math.pi / 2, 0)
    Solids = Kit.Solids
    AddPieces(Kit)

    Kit.Rounded(Root, "Mat", "Wine", Vector3.new(8.6, 0.12, 12.6), Center * CFrame.new(0, 0.06, 0), 0.05)
    Kit.Merge(Root, "MatLines", "Cream", {
        {Size = Vector3.new(8, 0.1, 0.16), Frame = CFrame.new(0, 0, -5.9)},
        {Size = Vector3.new(8, 0.1, 0.16), Frame = CFrame.new(0, 0, 5.9)},
        {Size = Vector3.new(0.16, 0.1, 11.6), Frame = CFrame.new(-3.9, 0, 0)},
        {Size = Vector3.new(0.16, 0.1, 11.6), Frame = CFrame.new(3.9, 0, 0)}
    }, Center * CFrame.new(0, 0.09, 0), "ChessMat")
    Kit.ChessTable(Root, Center * CFrame.new(0, 0.12, 0))

    -- A lamp on a chain from the loft
    local Lamp: Model, Hook: CFrame = Kit.Group(Root, "ChessLamp"), Center * CFrame.new(0, 10.1, 0)
    Kit.Tube(Lamp, "Cord", "Iron", 2.6, 0.06, Hook * CFrame.new(0, 2.9, 0))
    local Bulb: BasePart = Kit.Ball(Lamp, "Bulb", "Glow", 0.42, Hook * CFrame.new(0, 0.5, 0))
    Kit.Turned(Lamp, "Shade", "Brass", {{2.7, 0}, {2.5, 0.3}, {1.1, 1.2}, {0.5, 1.6}}, Hook)
    Kit.Light(Bulb, 1.1, 17, false)

    Kit.Bookcase(Root, 97, CFrame.new(39.1, Kit.Floor, -11.6) * CFrame.Angles(0, math.pi / 2, 0), 5.4, 2)
    Kit.Mesh(Root, "Fern", "Fern", 1.1, CFrame.new(38.2, Kit.Floor, -24.2))
    Kit.Finish(Root)
end
