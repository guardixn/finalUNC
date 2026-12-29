local Kit = require(script.Parent.Kit)

local BarHeight: number = 196
local TickerHeight: number = 68
local TickerSpeed: number = 110
local WipeTime: number = 0.55
local Title: string = "SNOWFALL"

local Graphics = {}

local function Pill(
    Parent: Instance,
    X: number,
    Y: number,
    Height: number,
    Size: number,
    Color: Color3,
    TextColor: Color3,
    Layer: number?
): TextLabel
    local Label: TextLabel = Kit.Make("TextLabel", Parent, {
        Position = UDim2.fromOffset(X, Y),
        Size = UDim2.fromOffset(0, Height),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Color,
        FontFace = Kit.Fonts.Narrow,
        TextSize = Size,
        TextColor3 = TextColor,
        Text = "",
        ZIndex = Layer or 1
    })
    Kit.Make("UIPadding", Label, {PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22)})

    return Label
end

function Graphics.Bar(Parent: Instance): any
    local Bar: Frame = Kit.Frame(Parent, 0, Kit.Rows, Kit.Width, BarHeight, nil, 1)
    local Strip: Frame = Kit.Frame(Bar, 0, 0, Kit.Width, 70, Kit.Colors.White, 2)
    local StripShade: UIGradient = Kit.Shade(Strip, Kit.Colors.Blue, Kit.Colors.Navy, 0)
    Kit.Frame(Bar, 0, -5, Kit.Width, 5, Kit.Colors.Ice, 2)
    Kit.Make(
        "UIListLayout",
        Strip,
        {
            FillDirection = Enum.FillDirection.Horizontal,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 26)
        }
    )
    local Tag: TextLabel = Pill(Strip, 0, 0, 70, 46, Kit.Colors.Red, Kit.Colors.White)
    Tag.LayoutOrder = 1
    local Headline: TextLabel = Kit.Text(Strip, 0, 0, 1000, 70, 54, Kit.Fonts.Narrow, Kit.Colors.White)
    Headline.LayoutOrder = 2

    local Speech: Frame = Kit.Frame(Bar, 0, 70, Kit.Width, BarHeight - 70, Kit.Colors.Night, 1)
    Speech.BackgroundTransparency = 0.1
    Kit.Frame(Speech, 34, 18, 7, BarHeight - 106, Kit.Colors.Amber, 2)
    local Words: TextLabel =
        Kit.Text(Speech, 64, 0, Kit.Width - 110, BarHeight - 70, 48, Kit.Fonts.Body, Kit.Colors.White, 2)
    Words.TextWrapped = true
    Words.LineHeight = 1.06

    return function(Shown: number, TagText: string, Text: string, Subtitle: string, Breaking: boolean): ()
        Bar.Position = UDim2.fromOffset(0, Kit.Rows + (1 - Shown) * (BarHeight + 20))
        Bar.Visible = Shown > 0.01
        if Headline.Text ~= Text then
            Headline.Text = Text
            StripShade.Color = Breaking and ColorSequence.new(Kit.Colors.Red, Color3.fromRGB(122, 14, 26))
                or ColorSequence.new(Kit.Colors.Blue, Kit.Colors.Navy)
            Tag.BackgroundColor3 = Breaking and Kit.Colors.White or Kit.Colors.Red
            Tag.TextColor3 = Breaking and Kit.Colors.Red or Kit.Colors.White
        end

        if Tag.Text ~= TagText then
            Tag.Text = TagText
        end

        if Words.Text ~= Subtitle then
            Words.Text = Subtitle
        end
    end
end

function Graphics.Ticker(Parent: Instance, Items: {string}): any
    local Strip: Frame =
        Kit.Frame(Parent, 0, Kit.Height - TickerHeight, Kit.Width, TickerHeight, Color3.fromRGB(236, 242, 250), 3)
    local Labels: {TextLabel} = {}
    local Starts: {number} = {}
    local Total: number = 0

    for Index: number, v: string in Items do
        local Label: TextLabel = Kit.Text(Strip, 0, 0, 0, TickerHeight, 40, Kit.Fonts.Body, Kit.Colors.Night, 1)
        Label.AutomaticSize = Enum.AutomaticSize.X
        Label.Text = v
        Kit.Flake(Label, -30, TickerHeight / 2, 28, Kit.Colors.Red, 1)
        Labels[Index] = Label
    end

    local Badge: Frame = Kit.Frame(Strip, 0, 0, 232, TickerHeight, Kit.Colors.Amber, 4)
    local Name: TextLabel = Kit.Text(Badge, 0, 0, 232, TickerHeight, 42, Kit.Fonts.Narrow, Kit.Colors.Night, 1)
    Name.Text = "SNOW WIRE"
    Name.TextXAlignment = Enum.TextXAlignment.Center

    return function(Shown: boolean, Time: number)
        Strip.Visible = Shown
        if not Shown then
            return
        end

        if Total == 0 then
            local Position: number = 0
            for Index: number, v: TextLabel in Labels do
                if v.TextBounds.X < 1 then
                    return
                end

                Starts[Index] = Position
                Position += v.TextBounds.X + 90
            end

            Total = Position
        end

        local Shift: number = Time * TickerSpeed % Total
        for Index: number, v: TextLabel in Labels do
            local X: number = Starts[Index] - Shift
            if X < 232 - v.TextBounds.X - 90 then
                X += Total
            end

            v.Visible = X < Kit.Width + 60
            if v.Visible then
                v.Position = UDim2.fromOffset(X, 0)
            end
        end
    end
end

function Graphics.Top(Parent: Instance): any
    local Bug: Frame = Kit.Frame(Parent, 40, 34, 392, 66, Kit.Colors.Night, 4)
    Bug.BackgroundTransparency = 0.12
    Kit.Round(Bug, 10)
    local Flake: Frame = Kit.Flake(Bug, 38, 33, 44, Kit.Colors.Ice, 2)
    local Name: TextLabel = Kit.Text(Bug, 72, 0, 320, 66, 42, Kit.Fonts.Narrow, Kit.Colors.White, 2)
    Name.RichText = true
    Name.Text = `SNOWFALL <font color="#FFBA58">NEWS</font>`

    local Live: Frame = Kit.Frame(Parent, 446, 34, 126, 66, Kit.Colors.Red, 4)
    Kit.Round(Live, 10)
    local Dot: Frame = Kit.Frame(Live, 16, 24, 18, 18, Kit.Colors.White, 2)
    Kit.Round(Dot, 9)
    Kit.Text(Live, 44, 0, 80, 66, 42, Kit.Fonts.Narrow, Kit.Colors.White, 2).Text = "LIVE"

    local Clock: Frame = Kit.Frame(Parent, Kit.Width - 40 - 178, 34, 178, 66, Kit.Colors.Night, 4)
    Clock.BackgroundTransparency = 0.12
    Kit.Round(Clock, 10)
    local Digits: TextLabel = Kit.Text(Clock, 0, 0, 178, 66, 50, Kit.Fonts.Narrow, Kit.Colors.White, 2)
    Digits.TextXAlignment = Enum.TextXAlignment.Center

    local Place: TextLabel = Pill(Parent, 40, 112, 56, 38, Kit.Colors.Amber, Kit.Colors.Night, 4)

    return function(Shown: boolean, Time: number, Where: string, IsLive: boolean)
        for _, v: GuiObject in {Bug, Clock} do
            v.Visible = Shown
        end

        Live.Visible = Shown and IsLive
        Place.Visible = Shown and Where ~= ""
        if not Shown then
            return
        end

        if Place.Text ~= Where then
            Place.Text = Where
        end

        Flake.Rotation = Time * 24 % 360
        Dot.BackgroundTransparency = Time % 1.2 < 0.7 and 0 or 0.7

        local Now: string = os.date("%H:%M")
        if Digits.Text ~= Now then
            Digits.Text = Now
        end
    end
end

function Graphics.Names(Parent: Instance): any
    local Group: Frame = Kit.Frame(Parent, 0, 404, 700, 116, nil, 3)
    local Name: TextLabel = Pill(Group, 0, 0, 66, 50, Kit.Colors.White, Kit.Colors.Navy, 2)
    local Role: TextLabel = Pill(Group, 0, 66, 48, 36, Kit.Colors.Navy, Kit.Colors.Ice, 1)
    Role.FontFace = Kit.Fonts.Body

    return function(Shown: number, NameText: string, RoleText: string)
        Group.Visible = Shown > 0.01
        Group.Position = UDim2.fromOffset(48 - (1 - Shown) * 760, 404)
        if Name.Text ~= NameText then
            Name.Text = NameText
        end

        if Role.Text ~= RoleText then
            Role.Text = RoleText
        end
    end
end

function Graphics.Wipe(Parent: Instance): any
    local Bars: {{Object: Frame, Delay: number, Width: number}} = {}
    for Index: number, Color: Color3 in {Kit.Colors.Ice, Kit.Colors.Red, Kit.Colors.Navy} do
        local Width: number = 2300 - Index * 130
        table.insert(Bars, {
            Object = Kit.Make("Frame", Parent, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(Width, 1500),
                Rotation = 14,
                BackgroundColor3 = Color,
                ZIndex = 8 + Index
            }),
            Delay = 0,
            Width = Width
        })
    end

    local Flake: Frame = Kit.Flake(Bars[3].Object, 0, 0, 380, Kit.Colors.White, 2)
    Flake.Position = UDim2.fromScale(0.5, 0.5)

    return function(Moment: number)
        local Shown: boolean = math.abs(Moment) < WipeTime
        for _, v in Bars do
            v.Object.Visible = Shown
            if Shown then
                local Phase: number = Moment / WipeTime
                local Shift: number = math.sign(Phase) * math.abs(Phase) ^ 2.2
                v.Object.Position = UDim2.fromOffset(Kit.Width / 2 + Shift * 2150, Kit.Height / 2)
            end
        end

        Flake.Rotation = Moment * 260
    end
end

function Graphics.Intro(Parent: Instance): any
    local Scene: Frame = Kit.Frame(Parent, 0, 0, Kit.Width, Kit.Height, Kit.Colors.White, 5)
    Kit.Shade(Scene, Color3.fromRGB(8, 18, 48), Color3.fromRGB(34, 92, 168), 60)
    local Center: number = Kit.Width / 2
    Kit.Glow(Scene, Center, 330, 640, Color3.fromRGB(110, 180, 255), 0.42, 1)
    local Beams: {Frame} = {}
    for Index = 1, 6 do
        local Beam: Frame = Kit.Make("Frame", Scene, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(Center, 330),
            Size = UDim2.fromOffset(26 + Index % 3 * 30, 2200),
            BackgroundColor3 = Kit.Colors.Ice,
            ZIndex = 1
        })
        Kit.Make("UIGradient", Beam, {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.5, 0.72),
                NumberSequenceKeypoint.new(1, 1)
            })
        })
        table.insert(Beams, Beam)
    end

    local Big: Frame = Kit.Flake(Scene, Center, 330, 600, Color3.fromRGB(126, 190, 244), 2)
    local Small: Frame = Kit.Flake(Scene, Center, 330, 250, Kit.Colors.White, 3)
    local Snow: (Time: number) -> () = Kit.Snowfall(Scene, Kit.Width, Kit.Height, 40, 16, 3)

    local Letters: {TextLabel} = {}
    for Index = 1, #Title do
        local Letter: TextLabel = Kit.Text(Scene, 0, 0, 160, 200, 100, Kit.Fonts.Heavy, Kit.Colors.White, 5)
        Letter.AnchorPoint = Vector2.new(0.5, 0.5)
        Letter.TextXAlignment = Enum.TextXAlignment.Center
        Letter.Text = string.sub(Title, Index, Index)
        Kit.Make("UIScale", Letter, {Scale = 1.95})
        Kit.Make("UIStroke", Letter, {Color = Kit.Colors.Night, Thickness = 5})
        Letters[Index] = Letter
    end

    local Box: Frame = Kit.Frame(Scene, Center, 560, 470, 130, Kit.Colors.Red, 6)
    Box.AnchorPoint = Vector2.new(0.5, 0.5)
    local BoxScale: UIScale = Kit.Make("UIScale", Box, {Scale = 1})
    local News: TextLabel = Kit.Text(Box, 0, 0, 470, 130, 100, Kit.Fonts.Heavy, Kit.Colors.White, 1)
    News.TextXAlignment = Enum.TextXAlignment.Center
    News.Text = "NEWS"

    local Slogan: TextLabel = Kit.Text(Scene, 0, 660, Kit.Width, 70, 50, Kit.Fonts.Body, Kit.Colors.Ice, 6)
    Slogan.TextXAlignment = Enum.TextXAlignment.Center
    Slogan.Text = "24 hours of snow. Every hour."

    return function(Shown: boolean, Elapsed: number)
        Scene.Visible = Shown
        if not Shown then
            return
        end

        Snow(Elapsed * 2.4 + 9)
        for Index: number, v: Frame in Beams do
            v.Rotation = Index * 31 + Elapsed * (Index % 2 * 2 - 1) * 9
        end

        local Zoom: number = Kit.Rise(Elapsed / 1.6)
        Big.Rotation = Elapsed * 16 + (1 - Zoom) * 200
        Small.Rotation = -Elapsed * 26
        Big.Size = UDim2.fromOffset(600, 600)
        Small.Visible = Elapsed > 0.5 and Elapsed < 2.1
        for Index: number, v: TextLabel in Letters do
            local Alpha: number = (Elapsed - 1.5 - Index * 0.09) / 0.45
            local Drop: number = Alpha > 0 and Kit.Pop(Alpha) or 0
            v.Visible = Alpha > 0
            v.Position = UDim2.fromOffset(Center + (Index - (#Title + 1) / 2) * 146, 170 + Drop * 200)
            v.Rotation = (1 - math.clamp(Drop, 0, 1)) * -40
        end

        local Slam: number = (Elapsed - 2.9) / 0.35
        Box.Visible = Slam > 0
        BoxScale.Scale = 1 + (1 - Kit.Ease(Slam)) * 1.6
        Slogan.TextTransparency = 1 - Kit.Ease((Elapsed - 3.6) / 0.8)
    end
end

function Graphics.Breaking(Parent: Instance): any
    local Scene: Frame = Kit.Frame(Parent, 0, 0, Kit.Width, Kit.Height, Kit.Colors.White, 5)
    Kit.Shade(Scene, Color3.fromRGB(196, 24, 38), Color3.fromRGB(74, 6, 18), 70)
    local Stripes: {Frame} = {}
    for Index = 1, 7 do
        local Stripe: Frame = Kit.Make("Frame", Scene, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(120, 1500),
            Rotation = 24,
            BackgroundColor3 = Color3.fromRGB(255, 90, 80),
            BackgroundTransparency = 0.82,
            ZIndex = 1
        })
        Stripes[Index] = Stripe
    end

    local Lines: {Frame} = {}
    for Index: number, Y: number in {216, 476} do
        Lines[Index] = Kit.Frame(Scene, 0, Y, Kit.Width, 12, Kit.Colors.White, 2)
    end

    local Group: Frame = Kit.Frame(Scene, Kit.Width / 2, 352, Kit.Width, 230, nil, 3)
    Group.AnchorPoint = Vector2.new(0.5, 0.5)
    local Scale: UIScale = Kit.Make("UIScale", Group, {Scale = 1})
    local Big: TextLabel = Kit.Text(Group, 0, 0, Kit.Width, 230, 100, Kit.Fonts.Heavy, Kit.Colors.White, 1)
    Big.TextXAlignment = Enum.TextXAlignment.Center
    Big.Text = "BREAKING NEWS"
    Kit.Make("UIScale", Big, {Scale = 1.44})
    Big.AnchorPoint = Vector2.new(0.5, 0.5)
    Big.Position = UDim2.fromScale(0.5, 0.5)

    local Headline: TextLabel = Kit.Text(Scene, 0, 530, Kit.Width, 110, 84, Kit.Fonts.Narrow, Kit.Colors.Amber, 3)
    Headline.TextXAlignment = Enum.TextXAlignment.Center

    return function(Shown: boolean, Elapsed: number, Text: string)
        Scene.Visible = Shown
        if not Shown then
            return
        end

        for Index: number, v: Frame in Stripes do
            v.Position = UDim2.fromOffset((Index * 280 + Elapsed * 260) % 1960 - 260, Kit.Height / 2)
        end

        for Index: number, v: Frame in Lines do
            v.Size = UDim2.fromOffset(Kit.Width * Kit.Rise((Elapsed - 0.4) / 0.6), 12)
            v.Position = UDim2.fromOffset(Index == 1 and 0 or Kit.Width - v.Size.X.Offset, v.Position.Y.Offset)
        end

        Scale.Scale = 1 + (1 - Kit.Rise((Elapsed - 0.3) / 0.5)) * 1.4 + math.abs(math.sin(Elapsed * 3.4)) * 0.025
        Headline.Text = Text
        Headline.TextTransparency = 1 - Kit.Ease((Elapsed - 1.1) / 0.5)
    end
end

return Graphics