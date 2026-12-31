local Blocks = require("@finalUNC/Window/Panel/Details/Blocks")
local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Icons = require("@finalUNC/Window/Widgets/Icons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Strings = require("@finalUNC/Window/Widgets/Strings")
local Theme = require("@finalUNC/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type Block = WindowTypes.Block
type Check = WindowTypes.Check
type View = WindowTypes.View

type Content = {
    Style: Blocks.StyleName,
    Caption: string,
    Value: unknown,
}

local CheckList = {}

local Colors = Theme.Colors
local Small: number, Body: number = Theme.Small, Theme.Body
local CopyWidth: number = 54
local Normal: WindowTypes.Weight, Loud: WindowTypes.Weight = "Body", "Strong"

function CheckList.New(View: View, Parent: Instance): Check
    local New: Check? = nil
    local Object: Frame = Objects.Box(Parent, {
        BackgroundColor3 = Colors.Raise,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
    })
    local Head: TextButton = Buttons.New(View, Object, {
        LayoutOrder = 0,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
    }, function(): ()
        if New then
            View.Opened[New.Position], View.Toggled = not New.IsOpen, New.Position
            View.IsPanelStale = true
        end
    end)

    Layout.Round(Object, 6)
    Layout.StackDown(Object, 6)

    local Check: Check = {
        Object = Object,
        Space = Layout.Pad(Object, 14, 14, 0, 0),
        Head = Head,
        Edge = Layout.Pad(Head, 24, 28, 7, 5),
        Icon = Icons.New(Head),
        Sign = Icons.NewSign(Head),
        Tag = Objects.Text(Head, "Body", Small, {
            Position = UDim2.new(1, 6, 0, 1),
            Size = UDim2.fromOffset(84, Small),
            TextColor3 = Colors.Muted,
            TextXAlignment = Enum.TextXAlignment.Right,
        }),
        Copy = Buttons.New(View, Head, {
            Name = "Copy check",
            Text = "Copy",
            BackgroundColor3 = Colors.Border,
            TextXAlignment = Enum.TextXAlignment.Center,
            Size = UDim2.fromOffset(CopyWidth, 22),
            Visible = false,
        }, function(): ()
            if New and New.Case then
                View:CopyCase(New.Case)
            end
        end),
        Blocks = {},
        IsOpen = false,
        Position = 0,
    }

    New = Check
    Layout.Round(Check.Copy, 5)
    Buttons.Hover(View, Check.Copy, Colors.Border, Colors.Scroll)

    return Check
end

local function ReadContents(Case: Types.CaseResult, State: Types.State): { Content }
    local Contents: { Content } = {}

    local function Add(Style: Blocks.StyleName, Caption: string, Value: unknown): ()
        table.insert(Contents, {
            Style = Style,
            Caption = Caption,
            Value = Value,
        })
    end

    if State ~= "Failed" or Case.Expected ~= Case.Expect then
        Add("Plain", "", Case.Expect)
    end

    if State == "Failed" then
        if Case.Steps then
            Add("Note", "Worked", table.concat(Case.Steps, "\n"))
        end

        Add("Row", "Problem", Case.What)
        Add("Expected", "Expected", Case.Expected)
        Add("Got", "Got", Case.Got)

        if Case.Error then
            Add("Error", "Error", Case.Error)
        end

        Add("Fix", "How to fix", Case.Fix)
    elseif State == "NotRun" then
        Add("Fix", "How to implement", Case.Fix)
    elseif State == "Skipped" then
        Add("Row", "Reason", Case.Reason)
    end

    for _, v: string in Case.Notes do
        Add("Note", "Note", v)
    end

    return Contents
end

local function FillCheck(Check: Check, Case: Types.CaseResult, State: Types.State): ()
    local Contents: { Content } = Check.IsOpen and ReadContents(Case, State) or {}

    for Index: number, v: Content in Contents do
        if not Check.Blocks[Index] then
            Check.Blocks[Index] = Blocks.New(Check.Object, Index)
        end

        Blocks.Set(Check.Blocks[Index], v.Style, v.Caption, v.Value)
    end

    for Index: number = #Contents + 1, #Check.Blocks do
        Check.Blocks[Index].Value.Visible = false
    end
end

function CheckList.OpensByItself(Record: Types.Record, Case: Types.CaseResult, State: Types.State): boolean
    return State == "Failed"
        or State == "NotRun"
        or State == "Skipped" and not Case.IsLeftOut and Case.Reason ~= Record.Reason
end

function CheckList.Paint(
    View: View,
    Check: Check,
    Case: Types.CaseResult,
    State: Types.State,
    IsOpen: boolean,
    Position: number,
    Order: number
): ()
    local IsLoud: boolean = State == "Failed" or State == "NotRun"
    local IsEdgeCase: boolean = IsLoud and Case.Level == "Strict"
    local HasCopy: boolean, Side: number = IsLoud and IsOpen, IsOpen and 14 or 0
    local TagRoom: number = IsEdgeCase and 84 or 0
    local Room: number = 28 + TagRoom + (HasCopy and CopyWidth + 10 or 0)
    local Move: WindowTypes.Move? = nil

    if View.Toggled == Position then
        Move = function(Object: GuiObject, Goal: WindowTypes.Properties): ()
            View:Animate(Object, 0.14, Goal)
        end
    end

    Check.IsOpen, Check.Position, Check.Case = IsOpen, Position, Case
    Check.Copy.Visible = HasCopy
    Check.Copy.Position = UDim2.new(1, TagRoom + 10, 0, -2)
    Check.Object.Visible = true
    Check.Object.LayoutOrder = Order
    Check.Object.BackgroundTransparency = IsOpen and 0 or 1
    Check.Space.PaddingLeft = UDim.new(0, Side)
    Check.Space.PaddingRight = UDim.new(0, Side)
    Check.Space.PaddingTop = UDim.new(0, IsOpen and 4 or 0)
    Check.Space.PaddingBottom = UDim.new(0, Side)
    Check.Head.Text = Strings.Line(Case.Name)
    Check.Head.TextSize = IsLoud and Body or Small
    Check.Tag.Text = IsEdgeCase and "Edge case" or ""
    Check.Edge.PaddingRight = UDim.new(0, Room)
    Objects.SetFont(Check.Head, IsLoud and Loud or Normal)
    Icons.Draw(Check.Icon, State, -24, IsLoud and 3 or 1)
    Icons.DrawSign(Check.Sign, IsOpen, 0, 4, Move)

    for _, v: Frame in Check.Sign do
        v.Position = UDim2.new(1, Room - 11 + v.Position.X.Offset, 0, v.Position.Y.Offset)
    end

    FillCheck(Check, Case, State)

    for _, v: Block in Move and Check.Blocks or {} do
        v.Value.TextTransparency = 0.8
        View:Animate(v.Value, 0.2, {
            TextTransparency = 0,
        })
    end
end

return CheckList
