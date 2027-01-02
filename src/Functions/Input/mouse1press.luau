local InputCases = require("@finalUNC/Support/Input/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mouse1press">

local Definition: Types.Definition = {
    Name = "mouse1press",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Holds the left mouse button down",
    Signature = "mouse1press(): ()",
    Cases = InputCases.PressCases("mouse1"),
}

return Definition
