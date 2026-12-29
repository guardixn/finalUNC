local InputCases: {[string]: any} = Import("Support/InputCases")

return {
    Name = "mouse1press",
    Category = "Input",
    Tier = "Standard",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Holds the left mouse button down",
    Signature = "mouse1press(): ()",
    Cases = InputCases.PressCases("mouse1")
}