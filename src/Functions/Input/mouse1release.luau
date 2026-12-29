local InputCases: {[string]: any} = Import("Support/InputCases")

return {
    Name = "mouse1release",
    Category = "Input",
    Tier = "Standard",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Lets the left mouse button go",
    Signature = "mouse1release(): ()",
    Cases = InputCases.ReleaseCases("mouse1")
}