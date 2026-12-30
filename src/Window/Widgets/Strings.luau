type WidthGroup = {
    Width: number,
    Letters: string,
}

local Strings = {}

local TextLimit: number = 4000

local WidthGroups: { WidthGroup } = {
    { Width = 3.4, Letters = "!',.:;I`ijl" },
    { Width = 4, Letters = " |" },
    { Width = 4.5, Letters = "()-" },
    { Width = 5, Letters = "[]ft" },
    { Width = 5.4, Letters = '"*/1\\_r' },
    { Width = 6, Letters = "^{}" },
    { Width = 6.4, Letters = "Jsxz" },
    { Width = 7, Letters = "+7<=>?Tkvy" },
    { Width = 7.5, Letters = "$EFLSZac" },
    { Width = 8.5, Letters = "0ABKR" },
    { Width = 9.3, Letters = "UV#&CDGHN" },
    { Width = 10, Letters = "OQw" },
    { Width = 12, Letters = "%@MWm" },
}

local Widths: { [string]: number } = {}

for _, v: WidthGroup in WidthGroups do
    for Letter: string in string.gmatch(v.Letters, ".") do
        Widths[Letter] = v.Width
    end
end

function Strings.Measure(Text: string): number
    local Total: number = 0

    for Letter: string in string.gmatch(Text, ".") do
        Total += Widths[Letter] or 7.9
    end

    return math.ceil(Total)
end

function Strings.Plain(Value: unknown): string
    local Text: string = string.gsub(tostring(Value), "\t", "    ")

    if #Text > TextLimit then
        Text = `{string.sub(Text, 1, TextLimit)}... (cut here, copy it to read all {#Text} characters)`
    end

    local Unsafe: string = utf8.len(Text) and "[^\n\32-\126\128-\255]" or "[^\n\32-\126]"

    return (
        string.gsub(Text, Unsafe, function(Byte: string): string
            return string.format("\\x%02X", string.byte(Byte))
        end)
    )
end

function Strings.Line(Value: unknown): string
    return (string.gsub(Strings.Plain(Value), "%s+", " "))
end

return Strings
