local WindowTypes = require("@finalUNC/Window/Types")

type Place = WindowTypes.Place
type View = WindowTypes.View
local Spare: number = 60

local Pools = {}

local function Release<Parts>(Pool: WindowTypes.Pool<Parts>, Item: Place): ()
    local Widget: WindowTypes.Widget<Parts> = Pool.Used[Item]

    Widget.Object.Visible = false
    Pool.Used[Item] = nil
    table.insert(Pool.Free, Widget)
end

function Pools.Refill<Parts>(Pool: WindowTypes.Pool<Parts>, Items: { Place }): ()
    for Item: Place in Pool.Used do
        Release(Pool, Item)
    end

    Pool.Items = Items
end

function Pools.Paint<Parts>(
    View: View,
    Parent: ScrollingFrame,
    Pool: WindowTypes.Pool<Parts>,
    Create: (View, ScrollingFrame) -> WindowTypes.Widget<Parts>,
    Draw: (View, WindowTypes.Widget<Parts>, Place) -> (),
    IsStale: (Place) -> boolean
): ()
    local Top: number = Parent.CanvasPosition.Y - Spare
    local Bottom: number = Top + View.PanelHeight + Spare * 2

    for Item: Place in Pool.Used do
        if Item.Y >= Bottom or Item.Y + Item.Height <= Top then
            Release(Pool, Item)
        end
    end

    for _, Item: Place in Pool.Items do
        if Item.Y >= Bottom or Item.Y + Item.Height <= Top then
            continue
        end

        local Widget: WindowTypes.Widget<Parts>? = Pool.Used[Item]

        if not Widget then
            local New: WindowTypes.Widget<Parts> = table.remove(Pool.Free) or Create(View, Parent)

            Pool.Used[Item], New.Item = New, Item
            New.Object.Visible = true
            Draw(View, New, Item)
        elseif IsStale(Item) then
            Draw(View, Widget, Item)
        end
    end
end

return Pools
