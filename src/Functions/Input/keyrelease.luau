local InputCases: {[string]: any} = Import("Support/InputCases")

return {
    Name = "keyrelease",
    Category = "Input",
    Tier = "Extended",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Lets a key go that keypress holds down",
    Signature = "keyrelease(KeyCode: number): ()",
    Cases = InputCases.ReleaseCases("key")
}