local InputCases: {[string]: any} = Import("Support/InputCases")

return {
    Name = "mouse2release",
    Category = "Input",
    Tier = "Standard",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Lets the right mouse button go",
    Signature = "mouse2release(): ()",
    Cases = InputCases.ReleaseCases("mouse2")
}