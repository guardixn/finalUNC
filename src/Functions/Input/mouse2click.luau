local InputCases = require("@finalUNC/Support/Input/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mouse2click">

local Definition: Types.Definition = {
    Name = "mouse2click",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Clicks the right mouse button at the current cursor position",
    Signature = "mouse2click(): ()",
    Cases = InputCases.ClickCases("mouse2"),
}

return Definition
