local InputCases: {[string]: any} = Import("Support/InputCases")

return {
    Name = "keyclick",
    Category = "Input",
    Tier = "Extended",
    Aliases = {"keytap"},
    Lane = "Input",
    Timeout = 25,
    Purpose = "Presses a key and lets it go",
    Signature = "keyclick(KeyCode: number): ()",
    Cases = InputCases.ClickCases("key")
}