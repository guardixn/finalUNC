local InputCases: {[string]: any} = Import("Support/InputCases")

return {
    Name = "keypress",
    Category = "Input",
    Tier = "Extended",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Holds a key down",
    Signature = "keypress(KeyCode: number): ()",
    Cases = InputCases.PressCases("key")
}