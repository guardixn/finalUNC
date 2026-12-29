local InputCases: {[string]: any} = Import("Support/InputCases")

return {
    Name = "mouse2click",
    Category = "Input",
    Tier = "Standard",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Clicks the right mouse button at the current cursor position",
    Signature = "mouse2click(): ()",
    Cases = InputCases.ClickCases("mouse2")
}