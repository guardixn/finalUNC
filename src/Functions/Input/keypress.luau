local InputCases = require("@finalUNC/Support/Input/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"keypress">

local Definition: Types.Definition = {
    Name = "keypress",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Holds a key down",
    Signature = "keypress(KeyCode: number): ()",
    Cases = InputCases.PressCases("key"),
}

return Definition
