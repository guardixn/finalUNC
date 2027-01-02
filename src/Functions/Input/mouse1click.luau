local InputCases = require("@finalUNC/Support/Input/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mouse1click">

local Definition: Types.Definition = {
    Name = "mouse1click",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Clicks the left mouse button at the current cursor position",
    Signature = "mouse1click(): ()",
    Cases = InputCases.ClickCases("mouse1"),
}

return Definition
