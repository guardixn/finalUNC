local Objects = require("@finalUNC/Window/Widgets/Objects")
local Packing = require("@finalUNC/Window/Panel/Overview/Packing")
local Pools = require("@finalUNC/Window/Panel/Overview/Pools")
local Tiles = require("@finalUNC/Window/Panel/Overview/Tiles")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type Group = WindowTypes.Group
type Place = WindowTypes.Place
type View = WindowTypes.View
local Edge: number, Gap: number = 12, 8
local HeadingHeight: number = 36
local ColumnLeast: number = 205

local Overview = {}

function Overview.Build(View: View, Parent: Frame): ()
    local Object: ScrollingFrame = Objects.Scroll(Parent)

    View.Parts.Overview = {
        Object = Object,
        Headings = {
            Items = {},
            Used = {},
            Free = {},
        },
        Cards = {
            Items = {},
            Used = {},
            Free = {},
        },
        Rows = {
            Items = {},
            Used = {},
            Free = {},
        },
    }
    View:Listen(Object:GetPropertyChangedSignal("CanvasPosition"), function(): ()
        View:Guard("overview", function(): ()
            Overview.Paint(View, {}, {})
        end)
    end)
end

function Overview.Layout(View: View): ()
    local Parts = View.Parts.Overview
    local Width: number = View.PanelWidth - Edge * 2 - 4
    local Columns: number = math.max(math.floor((Width + Gap) / (ColumnLeast + Gap)), 1)
    local ColumnWidth: number = math.floor((Width - (Columns - 1) * Gap) / Columns)
    local RowHeight: number, Y: number = View.IsTouch and 32 or 23, 0
    local Headings: { Place }, Cards: { Place }, Rows: { Place } = {}, {}, {}

    if not Parts then
        return
    end

    for _, Section: WindowTypes.Section in View.Catalog.Sections do
        local Own: { Packing.Card } = Packing.Collect(View, Section, ColumnWidth, Columns)

        if #Own == 0 then
            continue
        end

        table.insert(Headings, {
            Title = Section.Name,
            X = Edge + 2,
            Y = Y,
            Width = Width,
            Height = HeadingHeight,
        })
        Y += HeadingHeight

        local Height: number = Packing.Pack(Own, Columns, ColumnWidth, RowHeight)

        for _, v: Packing.Card in Own do
            v.Y += Y
            table.insert(Cards, {
                Group = v.Group,
                X = v.X,
                Y = v.Y,
                Width = v.Width,
                Height = v.Height,
            })
            Packing.AddRows(Rows, v, RowHeight)
        end

        Y += Height
    end

    Pools.Refill(Parts.Headings, Headings)
    Pools.Refill(Parts.Cards, Cards)
    Pools.Refill(Parts.Rows, Rows)
    Parts.Object.CanvasSize = UDim2.fromOffset(0, Y + 6)
end

function Overview.Paint(View: View, Records: { [Types.Record]: boolean }, Groups: { [Group]: boolean }): ()
    local Parts = View.Parts.Overview

    if not Parts or View.Mode ~= "Overview" or not View:Shows("Panel") then
        return
    end

    local function IsStale(Item: Place): boolean
        return Item.Record ~= nil and Records[Item.Record] == true or Item.Group ~= nil and Groups[Item.Group] == true
    end

    Pools.Paint(View, Parts.Object, Parts.Headings, Tiles.NewHeading, Tiles.DrawHeading, IsStale)
    Pools.Paint(View, Parts.Object, Parts.Cards, Tiles.NewCard, Tiles.DrawCard, IsStale)
    Pools.Paint(View, Parts.Object, Parts.Rows, Tiles.NewRow, Tiles.DrawRow, IsStale)
end

return Overview
