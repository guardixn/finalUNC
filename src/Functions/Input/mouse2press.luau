local InputCases = require("@finalUNC/Support/Input/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mouse2press">

local Definition: Types.Definition = {
    Name = "mouse2press",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Holds the right mouse button down",
    Signature = "mouse2press(): ()",
    Cases = InputCases.PressCases("mouse2"),
}

return Definition
