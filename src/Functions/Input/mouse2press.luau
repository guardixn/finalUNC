local InputCases: {[string]: any} = Import("Support/InputCases")

return {
    Name = "mouse2press",
    Category = "Input",
    Tier = "Standard",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Holds the right mouse button down",
    Signature = "mouse2press(): ()",
    Cases = InputCases.PressCases("mouse2")
}