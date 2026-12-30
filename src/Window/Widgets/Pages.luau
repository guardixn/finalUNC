local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")

local Pages = {}

function Pages.New(Parent: Instance): ScrollingFrame
    local Scroll: ScrollingFrame = Objects.Scroll(Parent)

    Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Layout.StackDown(Scroll, 8)
    Layout.Pad(Scroll, 20, 20, 14, 20)

    return Scroll
end

return Pages
