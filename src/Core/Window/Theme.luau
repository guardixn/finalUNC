type Look = {
    Color: Color3,
    Back: Color3,
    Fill: string,
    Letter: string
}

local Theme: {[string]: any} = {
    Title = "finalUNC",
    Small = 17,
    Body = 19,
    Large = 26,
    Huge = 40
}

local Colors: {[string]: Color3} = {
    Base = Color3.fromRGB(23, 24, 26),
    Panel = Color3.fromRGB(29, 30, 33),
    Card = Color3.fromRGB(35, 37, 40),
    Raise = Color3.fromRGB(39, 41, 45),
    Border = Color3.fromRGB(51, 54, 59),
    Scroll = Color3.fromRGB(82, 86, 94),
    Text = Color3.fromRGB(237, 237, 238),
    Muted = Color3.fromRGB(163, 166, 173),
    Accent = Color3.fromRGB(47, 111, 235),
    AccentOver = Color3.fromRGB(67, 128, 245),
    AccentText = Color3.fromRGB(141, 181, 255),
    AccentBack = Color3.fromRGB(30, 44, 71),
    Green = Color3.fromRGB(63, 185, 80),
    GreenBack = Color3.fromRGB(28, 48, 36),
    Amber = Color3.fromRGB(227, 179, 65),
    AmberBack = Color3.fromRGB(56, 47, 28),
    Red = Color3.fromRGB(248, 104, 98),
    RedBack = Color3.fromRGB(58, 33, 35),
    Violet = Color3.fromRGB(167, 139, 250),
    VioletBack = Color3.fromRGB(43, 38, 64),
    Gray = Color3.fromRGB(139, 144, 152)
}

local function NewLook(Color: Color3, Back: Color3, Fill: string, Letter: string): Look
    return {
        Color = Color,
        Back = Back,
        Fill = Fill,
        Letter = Letter
    }
end

local Looks: {[string]: Look} = {
    Working = NewLook(Colors.Green, Colors.GreenBack, "Full", ""),
    Partial = NewLook(Colors.Amber, Colors.AmberBack, "Half", ""),
    Broken = NewLook(Colors.Red, Colors.RedBack, "Full", "X"),
    Missing = NewLook(Colors.Violet, Colors.VioletBack, "Ring", ""),
    Skipped = NewLook(Colors.Gray, Colors.Raise, "Full", "-"),
    Running = NewLook(Colors.AccentText, Colors.AccentBack, "Half", ""),
    Waiting = NewLook(Colors.Scroll, Colors.Raise, "Ring", ""),
    Notice = NewLook(Colors.Amber, Colors.AmberBack, "Full", "!")
}

Looks.Passed, Looks.Failed, Looks.NotRun = Looks.Working, Looks.Broken, Looks.Missing

local function NewFont(Family: string, Weight: string): Font?
    local Success: boolean, Result: any = pcall(function(): Font
        return Font.new(`rbxasset://fonts/families/{Family}.json`, Enum.FontWeight[Weight])
    end)

    return Success and Result or nil
end

Theme.Colors, Theme.Looks = Colors, Looks

Theme.Fonts = {
    Body = NewFont("BuilderSans", "Regular"),
    Medium = NewFont("BuilderSans", "Medium"),
    Strong = NewFont("BuilderSans", "Bold"),
    Code = NewFont("BuilderMono", "Regular")
}

Theme.Statuses = {"Working", "Partial", "Broken", "Missing", "Skipped"}

Theme.Ranks = {
    Broken = 1,
    Partial = 2,
    Missing = 3,
    Running = 4,
    Waiting = 5,
    Skipped = 6,
    Working = 7
}

Theme.Meanings = {
    Working = "Every check that ran passed.",
    Partial = "The main behavior works, but an edge case failed.",
    Broken = "A core check failed, so scripts cannot rely on this function.",
    Missing = "This executor does not have this function.",
    Skipped = "It needs something that this game lacks, or a setting that is off."
}

Theme.Filters = {
    Failed = {Broken = true, Partial = true},
    Broken = {Broken = true},
    Partial = {Partial = true},
    Missing = {Missing = true},
    Skipped = {Skipped = true},
    Working = {Working = true}
}

return Theme