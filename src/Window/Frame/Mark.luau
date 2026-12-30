local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Theme = require("@finalUNC/Window/Theme")

type Piece = {
    Corner: Vector2,
    Size: Vector2,
    LoopCorner: Vector2,
    LoopSize: Vector2,
}

local Mark = {
    Size = Vector2.new(31, 19),
}

local DotCorner: Vector2, DotSize: number = Vector2.new(27, 15), 4
local LineWidth: number, LoopRadius: number = 3, 2
local Tall: Vector2, Wide: Vector2 = Vector2.new(4, 26), Vector2.new(20, 13)

local function NewPiece(Corner: Vector2, Size: Vector2, LoopCorner: Vector2, LoopSize: Vector2): Piece
    return {
        Corner = Corner,
        Size = Size,
        LoopCorner = LoopCorner,
        LoopSize = LoopSize,
    }
end

local Pieces: { Piece } = {
    NewPiece(Vector2.new(0, 0), Vector2.new(5, 19), Vector2.new(3, -10), Tall),
    NewPiece(Vector2.new(5, 5), Vector2.new(5, 14), Vector2.new(-2, -15), Tall),
    NewPiece(Vector2.new(7, 0), Vector2.new(5, 14), Vector2.new(3, 3), Tall),
    NewPiece(Vector2.new(12, 0), Vector2.new(5, 19), Vector2.new(-2, 3), Tall),
    NewPiece(Vector2.new(19, 0), Vector2.new(12, 10), Vector2.new(3, 3), Wide),
    NewPiece(Vector2.new(19, 10), Vector2.new(6, 9), Vector2.new(3, -7), Wide),
}

function Mark.New(Parent: Instance, Order: number): Frame
    local Object: Frame = Objects.Box(Parent, {
        Name = "Mark",
        LayoutOrder = Order,
        Size = UDim2.fromOffset(Mark.Size.X, Mark.Size.Y),
    })

    for _, v: Piece in Pieces do
        local Part: Frame = Objects.Box(Object, {
            ClipsDescendants = true,
            Position = UDim2.fromOffset(v.Corner.X, v.Corner.Y),
            Size = UDim2.fromOffset(v.Size.X, v.Size.Y),
        })
        local Loop: Frame = Objects.Box(Part, {
            Position = UDim2.fromOffset(v.LoopCorner.X, v.LoopCorner.Y),
            Size = UDim2.fromOffset(v.LoopSize.X, v.LoopSize.Y),
        })

        Layout.Round(Loop, LoopRadius)
        Layout.Outline(Loop, Theme.Colors.Text, LineWidth)
    end

    local Dot: Frame = Objects.Box(Object, {
        BackgroundColor3 = Theme.Colors.Dot,
        Position = UDim2.fromOffset(DotCorner.X, DotCorner.Y),
        Size = UDim2.fromOffset(DotSize, DotSize),
    })

    Layout.Round(Dot, DotSize / 2)

    return Object
end

return Mark
