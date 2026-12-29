local InputCases: {[string]: any} = Import("Support/InputCases")

return {
    Name = "mouse1click",
    Category = "Input",
    Tier = "Standard",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Clicks the left mouse button at the current cursor position",
    Signature = "mouse1click(): ()",
    Cases = InputCases.ClickCases("mouse1")
}