local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Theme = require("@finalUNC/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type Properties = WindowTypes.Properties

local Bars = {}

local Colors = Theme.Colors

function Bars.New(Parent: Instance, Properties: Properties): WindowTypes.Bar
    Properties.BackgroundColor3 = Colors.Border

    local Object: Frame = Objects.Box(Parent, Properties)

    Layout.Round(Object, 5)

    return {
        Object = Object,
        Pieces = {},
        Goals = {},
    }
end

local function PieceOf(Bar: WindowTypes.Bar, Index: number, Color: Color3): Frame
    if not Bar.Pieces[Index] then
        Bar.Pieces[Index] = Objects.Box(Bar.Object, {
            BackgroundColor3 = Color,
        })
        Layout.Round(Bar.Pieces[Index], 5)
    end

    return Bar.Pieces[Index]
end

local function MovePiece(
    Bar: WindowTypes.Bar,
    Index: number,
    Left: number,
    Length: number,
    Height: number,
    Move: WindowTypes.Move?
): ()
    local Goal: number = Left * 100000 + Length

    if not Move then
        Layout.Place(Bar.Pieces[Index], Left, 0, Length, Height)
    elseif Bar.Goals[Index] ~= Goal then
        Move(Bar.Pieces[Index], {
            Position = UDim2.fromOffset(Left, 0),
            Size = UDim2.fromOffset(math.max(Length, 0), Height),
        })
    end

    Bar.Goals[Index] = Goal
end

function Bars.Fill(
    Bar: WindowTypes.Bar,
    Width: number,
    Height: number,
    Total: number,
    Shares: { WindowTypes.Share },
    Move: WindowTypes.Move?
): ()
    local Gap: number, Least: number = 2, math.min(Height, 8)
    local Used: number, Sum: number, Left: number = 0, 0, 0

    for _, v: WindowTypes.Share in Shares do
        if v.Count > 0 then
            Used += 1
            Sum += v.Count
        end
    end

    local IsFull: boolean = Sum >= Total and Used > 0
    local Free: number = Width - (Used - 1) * Gap - Used * Least
    local Index: number = 0

    Bar.Object.BackgroundTransparency = IsFull and 1 or 0

    for _, v: WindowTypes.Share in Shares do
        if v.Count <= 0 then
            continue
        end

        Index += 1

        local Piece: Frame = PieceOf(Bar, Index, v.Color)
        local Length: number = math.floor(Least + Free * v.Count / math.max(Total, 1))

        if IsFull and Index == Used then
            Length = Width - Left
        end

        Piece.BackgroundColor3 = v.Color
        Piece.Visible = true
        MovePiece(Bar, Index, Left, Length, Height, Move)
        Left += Length + Gap
    end

    for Position: number = Used + 1, #Bar.Pieces do
        Bar.Pieces[Position].Visible = false
        Bar.Goals[Position] = -1
    end
end

function Bars.SharesOf(Counts: Types.Counts, IsLit: ((Types.Status) -> boolean)?): { WindowTypes.Share }
    local Shares: { WindowTypes.Share } = {}

    for _, v: Types.Status in Theme.Statuses do
        local Color: Color3 = Theme.Looks[v].Color

        if IsLit and not IsLit(v) then
            Color = Color:Lerp(Colors.Base, 0.7)
        end

        table.insert(Shares, {
            Color = Color,
            Count = Counts[v] or 0,
        })
    end

    return Shares
end

return Bars
