local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Icons = require("@finalUNC/Window/Widgets/Icons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Strings = require("@finalUNC/Window/Widgets/Strings")
local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local NoticeStrip = {}

local Colors = Theme.Colors
local Small: number = Theme.Small
local OfferWidth: number = 104

function NoticeStrip.Build(View: View): ()
    local Object: Frame = Objects.Box(View.Root, {
        BackgroundColor3 = Colors.Raise,
        ZIndex = 3,
        Visible = false,
    })

    local Offer: TextButton = Buttons.New(View, Object, {
        BackgroundColor3 = Colors.Accent,
        TextXAlignment = Enum.TextXAlignment.Center,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -92, 0.5, 0),
        Size = UDim2.fromOffset(OfferWidth, 26),
        Visible = false,
    }, function(): ()
        local Notice: WindowTypes.Notice? = View.Notices[View.FirstNotice]

        View.FirstNotice += 1
        View.IsLayoutStale = true

        if Notice and Notice.Action then
            task.spawn(Notice.Action)
        end
    end)

    Layout.Round(Object, 6)
    View.Parts.Strip = {
        Object = Object,
        Icon = Icons.New(Object),
        Text = Objects.Text(Object, "Body", Small, {
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }),
        Offer = Offer,
    }
    Layout.Round(Offer, 6)
    Layout.Round(
        Buttons.New(View, Object, {
            Text = "Dismiss",
            BackgroundColor3 = Colors.Border,
            TextXAlignment = Enum.TextXAlignment.Center,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -6, 0.5, 0),
            Size = UDim2.fromOffset(80, 26),
        }, function(): ()
            View.FirstNotice += 1
            View.IsLayoutStale = true
        end),
        6
    )
end

function NoticeStrip.Arrange(View: View): ()
    local Strip = View.Parts.Strip
    local Total: number, First: number = #View.Notices, View.FirstNotice
    local IsShown: boolean = First <= Total and not View.IsMinimized

    if not Strip then
        return
    end

    Strip.Object.Visible = IsShown

    if not IsShown then
        return
    end

    local Prefix: string = Total == 1 and "" or `{First} of {Total}: `
    local Notice: WindowTypes.Notice = View.Notices[First]
    local Text: string = `{Prefix}{Strings.Line(Notice.Text)}`
    local Wide: number = View.Width - 164 - (Notice.Button and OfferWidth + 6 or 0)
    local Lines: number = math.clamp(math.ceil(Strings.Measure(Text) * 1.1 / Wide), 1, 6)
    local Height: number = Lines * Small + 21

    Strip.Text.Text = Text
    Strip.Offer.Text, Strip.Offer.Visible = Notice.Button or "", Notice.Button ~= nil
    Layout.Place(Strip.Object, 12, View.Top, View.Width - 24, Height)
    Layout.Place(Strip.Text, 38, 0, Wide, Height)
    Icons.Draw(Strip.Icon, "Notice", 14, math.floor(Height / 2) - 7)
    View.Top += Height + 8
end

return NoticeStrip
