--!strict
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService: TweenService = game:GetService("TweenService")

local Make = require(script.Parent.Parent.Core.Make)
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Chess"))

export type Set = {
    Field: BasePart,
    Cell: number,
    Folder: Folder,
    Board: {string},
    Pieces: {[number]: BasePart},
    Marks: {BasePart}
}

local MoveTime: number = 0.4
local Lift: number = 0.5
local Up: TweenInfo = TweenInfo.new(MoveTime / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local Down: TweenInfo = TweenInfo.new(MoveTime / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
local Light: Color3, Dark: Color3 = Color3.fromRGB(238, 218, 182), Color3.fromRGB(58, 34, 26)
local MarkColors: {[string]: Color3} = {
    Last = Color3.fromRGB(214, 168, 72),
    Chosen = Color3.fromRGB(255, 196, 84),
    Target = Color3.fromRGB(96, 196, 116),
    Check = Color3.fromRGB(226, 76, 64)
}

local Set = {}

function Set.New(Model: Instance): Set
    local Field: BasePart = Model:WaitForChild("Field") :: BasePart
    local Folder: Folder = Instance.new("Folder")
    Folder.Name = "ChessPieces"
    Folder.Parent = workspace

    return {
        Field = Field,
        Cell = Field.Size.X / 8,
        Folder = Folder,
        Board = table.create(64, ""),
        Pieces = {},
        Marks = {}
    }
end

-- The middle of a square on the board. White sits at the positive Z side, with the a file on the left
local function GetSpot(Self: Set, Square: number, Height: number): CFrame
    local File: number, Rank: number = (Square - 1) % 8, (Square - 1) // 8

    return Self.Field.CFrame
        * CFrame.new((File - 3.5) * Self.Cell, Self.Field.Size.Y / 2 + Height, (3.5 - Rank) * Self.Cell)
end

function Set.GetSquare(Self: Set, Ray: Ray): number?
    local Top: CFrame = Self.Field.CFrame * CFrame.new(0, Self.Field.Size.Y / 2, 0)
    local Origin: Vector3, Way: Vector3 = Top:PointToObjectSpace(Ray.Origin), Top:VectorToObjectSpace(Ray.Direction)
    if Way.Y >= -0.001 then
        return nil
    end

    local Point: Vector3 = Origin - Way * (Origin.Y / Way.Y)
    local File: number, Rank: number = math.floor(Point.X / Self.Cell + 4), math.floor(4 - Point.Z / Self.Cell)
    if File < 0 or File > 7 or Rank < 0 or Rank > 7 then
        return nil
    end

    return Rank * 8 + File + 1
end

local function GetPlace(Self: Set, Piece: BasePart, Square: number, Height: number): CFrame
    local Turn: number = Piece:GetAttribute("White") and 0 or math.pi

    return GetSpot(Self, Square, Height) * CFrame.Angles(0, Turn, 0) * (Piece:GetAttribute("Home") :: CFrame)
end

local function Add(Self: Set, Letter: string, Square: number): BasePart
    local White: boolean = Letter == string.upper(Letter)
    local Piece: BasePart =
        (ReplicatedStorage:WaitForChild("ChessPieces"):WaitForChild(string.upper(Letter)) :: BasePart):Clone()
    Piece.Color = White and Light or Dark
    Piece:SetAttribute("White", White)
    Piece.CFrame = GetPlace(Self, Piece, Square, 0)
    Piece.Parent = Self.Folder

    return Piece
end

local function Slide(Self: Set, Piece: BasePart, From: number, To: number): ()
    local Middle: CFrame = GetPlace(Self, Piece, From, Lift):Lerp(GetPlace(Self, Piece, To, Lift), 0.5)
    local Rise: Tween = TweenService:Create(Piece, Up, {CFrame = Middle})
    Rise.Completed:Once(function(State: Enum.PlaybackState)
        if State == Enum.PlaybackState.Completed then
            TweenService:Create(Piece, Down, {CFrame = GetPlace(Self, Piece, To, 0)}):Play()
        end
    end)
    Rise:Play()
end

-- Shows a board. A piece that is on another square now moves there, the rest appears or goes
function Set.Show(Self: Set, Board: {string}, IsNear: boolean): ()
    local Gone: {[string]: {number}}, New: {number} = {}, {}
    for Square: number, Letter: string in Board do
        local Old: string = Self.Board[Square]
        if Old == Letter then
            continue
        end

        if Old ~= "" then
            Gone[Old] = Gone[Old] or {}
            table.insert(Gone[Old], Square)
        end

        if Letter ~= "" then
            table.insert(New, Square)
        end
    end

    local Pieces: {[number]: BasePart} = table.clone(Self.Pieces)
    for _, List: {number} in Gone do
        for _, v: number in List do
            Pieces[v] = nil :: any
        end
    end

    for _, Square: number in New do
        local List: {number}? = Gone[Board[Square]]
        local From: number? = List and table.remove(List)
        if not From then
            Pieces[Square] = Add(Self, Board[Square], Square)
            continue
        end

        local Piece: BasePart = Self.Pieces[From]
        Pieces[Square] = Piece
        if IsNear then
            Slide(Self, Piece, From, Square)
        else
            Piece.CFrame = GetPlace(Self, Piece, Square, 0)
        end
    end

    for _, List: {number} in Gone do
        for _, v: number in List do
            Self.Pieces[v]:Destroy()
        end
    end

    Self.Board, Self.Pieces = table.clone(Board), Pieces
end

function Set.Clear(Self: Set): ()
    for _, v: BasePart in Self.Marks do
        v:Destroy()
    end

    table.clear(Self.Marks)
end

function Set.Mark(Self: Set, Square: number, Kind: string): ()
    local Small: boolean = Kind == "Target" and Self.Board[Square] == ""
    local Size: number = Self.Cell * (Small and 0.34 or 0.96)
    table.insert(Self.Marks, Make(Instance.new("Part"), Self.Folder, {
        Name = "Mark",
        Anchored = true,
        CanCollide = false,
        CanTouch = false,
        CanQuery = false,
        CastShadow = false,
        Material = Enum.Material.Neon,
        Color = MarkColors[Kind],
        Transparency = 0.45,
        Size = Vector3.new(Size, 0.012, Size),
        CFrame = GetSpot(Self, Square, 0.008 + #Self.Marks * 0.0004)
    }))
end

function Set.Read(State: unknown): Rules.Position?
    return type(State) == "string" and Rules.Read(State) or nil
end

return Set
