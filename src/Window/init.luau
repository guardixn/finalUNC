local Catalog = require("@finalUNC/Window/Catalog")
local Commands = require("@finalUNC/Window/Commands")
local Contents = require("@finalUNC/Window/List/Contents")
local Env = require("@finalUNC/Shared/Env")
local Fields = require("@finalUNC/Window/Fields")
local Frame = require("@finalUNC/Window/Frame")
local Header = require("@finalUNC/Window/Header")
local Icons = require("@finalUNC/Window/Widgets/Icons")
local List = require("@finalUNC/Window/List")
local Menu = require("@finalUNC/Window/Menu")
local Mounting = require("@finalUNC/Window/Mounting")
local Navigation = require("@finalUNC/Window/Navigation")
local Overview = require("@finalUNC/Window/Panel/Overview")
local Panel = require("@finalUNC/Window/Panel")
local Placement = require("@finalUNC/Window/Frame/Placement")
local RowList = require("@finalUNC/Window/List/RowList")
local TabBar = require("@finalUNC/Window/List/TabBar")
local Theme = require("@finalUNC/Window/Theme")
local Toast = require("@finalUNC/Window/Frame/Toast")
local Toolbar = require("@finalUNC/Window/Panel/Toolbar")
local Types = require("@finalUNC/Types")
local Updates = require("@finalUNC/Window/Updates")
local WindowTypes = require("@finalUNC/Window/Types")

type Group = WindowTypes.Group
type View = WindowTypes.View

local Window = {}
Window.__index = Window

local FaultLimit: number = 3
local TickSeconds: number = 0.1

Window.Refilter = Navigation.Refilter
Window.SetFilter = Navigation.SetFilter
Window.SetQuery = Navigation.SetQuery
Window.ClearFilter = Navigation.ClearFilter
Window.Fold = Navigation.Fold
Window.Open = Navigation.Open
Window.Select = Navigation.Select
Window.ShowList = Navigation.ShowList
Window.ShowOverview = Navigation.ShowOverview
Window.ShowGuide = Navigation.ShowGuide
Window.ShowFailure = Navigation.ShowFailure
Window.ShowFirstFailure = Navigation.ShowFirstFailure
Window.Jump = Navigation.Jump
Window.Step = Navigation.Step

Window.Copy = Commands.Copy
Window.CopySelected = Commands.CopySelected
Window.CopyCase = Commands.CopyCase
Window.CopyFix = Commands.CopyFix
Window.CopyLink = Commands.CopyLink
Window.CopyVerifiedLink = Commands.CopyVerifiedLink
Window.Rerun = Commands.Rerun
Window.Restart = Commands.Restart
Window.RunFailures = Commands.RunFailures

Window.Update = Updates.Update
Window.Testing = Updates.Testing
Window.DescribeTest = Updates.DescribeTest
Window.Progress = Updates.Progress
Window.CloseFinishedGroups = Updates.CloseFinishedGroups
Window.Finish = Updates.Finish

function Window.New(Settings: WindowTypes.Settings): View
    local Homes: { Instance } = Mounting.Find()

    Mounting.RemoveOld(Homes)
    Icons.Find()

    local Gui: ScreenGui, Root: Frame, Halo: Frame = Frame.NewRoot()
    local View: View = setmetatable(Fields.New(Settings, Gui, Root, Halo), Window)

    pcall(function(): ()
        View.IsStill = game:GetService("GuiService").ReducedMotionEnabled
    end)
    Frame.Build(View)
    View:Guard("header", Header.Build)
    View:Guard("function list", List.Build)
    View:Guard("panel", Panel.Build)
    View:Guard("run menu", Menu.Build)

    if not Mounting.Attach(View.Gui, Homes) then
        View:Destroy()
        error("gethui, CoreGui and PlayerGui do not accept it", 0)
    end

    View:Arrange()
    View:Flush()
    View:Guard("first animation", Placement.Appear)
    View:Listen(View.Gui:GetPropertyChangedSignal("AbsoluteSize"), function(): ()
        View.IsLayoutStale = true
    end)
    View:Listen(game:GetService("RunService").Heartbeat, function(): ()
        View:Flush()
    end)

    return View
end

function Window.Listen<A...>(self: View, Signal: RBXScriptSignal<A...>, Action: (A...) -> ()): ()
    table.insert(self.Connections, Signal:Connect(Action))
end

function Window.Guard<A...>(self: View, Name: string, Action: (View, A...) -> (), ...: A...): ()
    if (self.Faults[Name] or 0) >= FaultLimit then
        return
    end

    local Success: boolean, Problem: unknown = pcall(Action, self, ...)

    if Success then
        return
    end

    self.Faults[Name] = (self.Faults[Name] or 0) + 1

    if self.Faults[Name] == 1 then
        self:Notice(`the {Name} of this window had an error: {tostring(Problem)}`)
    end
end

function Window.Animate(self: View, Object: Instance, Seconds: number, Goal: WindowTypes.Properties): ()
    local Success: boolean = not self.IsStill
        and pcall(function(): ()
            local Info: TweenInfo = TweenInfo.new(Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

            game:GetService("TweenService"):Create(Object, Info, Goal):Play()
        end)

    if Success then
        return
    end

    for Key: string, Value: any in Goal do
        Env.NewIndex(Object, Key, Value)
    end
end

function Window.IsReady(self: View): boolean
    return self.Summary ~= nil and not self.IsRunning
end

function Window.IsLit(self: View, Status: Types.Status): boolean
    return self.Filter == "All" or Theme.Filters[self.Filter][Status] == true
end

function Window.Shows(self: View, Page: WindowTypes.Page): boolean
    return not self.IsMinimized and (not self.IsCompact or self.Page == Page)
end

function Window.Matches(self: View, Record: Types.Record): boolean
    return self.Catalog:Matches(Record, self.Filter, self.Query)
end

function Window.Folds(self: View): { [Group]: boolean }
    return self.Filter == "All" and self.Query == "" and self.Closed or self.ClosedNow
end

function Window.Arrange(self: View): ()
    self.IsLayoutStale = false
    Menu.Close(self)
    Placement.Fit(self)
    self:Guard("title bar", Frame.Arrange)
    Header.Arrange(self)
    self:Guard("function list", List.Arrange)
    self:Guard("panel", Panel.Arrange)
    self.IsHeadStale, self.IsListStale, self.IsPanelStale = true, true, true
end

function Window.Absorb(self: View, Records: { [Types.Record]: boolean }): { [Group]: boolean }
    local Groups: { [Group]: boolean } = {}

    for Record: Types.Record in Records do
        Groups[self.Catalog.GroupOf[Record]] = true

        if self.Catalog:Settle(Record, self.Summary ~= nil) then
            self.IsHeadStale = true
            self.IsListStale = self.IsListStale or self.Filter ~= "All"
        end

        if Record == self.Selected then
            self.IsPanelStale = true
        end

        if Catalog.IsSettled(Record) then
            self.Tests[Record] = nil
        end
    end

    return Groups
end

function Window.Flush(self: View): ()
    if self.IsDead then
        return
    end

    if self.IsLayoutStale then
        self:Arrange()
    end

    local Records: { [Types.Record]: boolean } = self.Dirty

    self.Dirty = {}

    local Groups: { [Group]: boolean } = self:Absorb(Records)

    if self.IsRunning and os.clock() - self.Ticked > TickSeconds then
        self.Ticked, self.IsHeadStale = os.clock(), true
    end

    if self.IsHeadStale then
        self.IsHeadStale = false
        Header.Paint(self)
        self:Guard("tabs", TabBar.Paint)
        self:Guard("details bar", Toolbar.Paint)
    end

    if self.IsMinimized then
        return
    end

    local IsForced: boolean = self.IsListStale

    if IsForced then
        self.IsListStale = false
        self:Guard("function list", Contents.Collect)
        self:Guard("overview", Overview.Layout)
    end

    if self.IsPanelStale then
        self.IsPanelStale = false
        Panel.Paint(self)
    end

    if IsForced or next(Records) then
        self:Guard("function list", RowList.Paint, IsForced, Records, Groups)
        self:Guard("overview", Overview.Paint, Records, Groups)
    end

    if self.WantsReveal then
        self.WantsReveal = false
        self:Guard("function list", Contents.Reveal)
    end
end

function Window.Toggle(self: View): ()
    self.IsMinimized = not self.IsMinimized
    self.IsLayoutStale, self.IsFolding = true, true
end

function Window.Say(self: View, Text: string): ()
    Toast.Say(self, Text)
end

function Window.Notice(self: View, Text: string, Button: string?, Action: (() -> ())?): ()
    table.insert(self.Notices, {
        Text = tostring(Text),
        Button = Button,
        Action = Action,
    })
    self.IsLayoutStale = true
end

function Window.Destroy(self: View): ()
    if self.IsDead then
        return
    end

    self.IsDead = true

    for _, v: RBXScriptConnection in self.Connections do
        v:Disconnect()
    end

    table.clear(self.Connections)
    pcall(function(): ()
        self.Halo:Destroy()
        self.Gui:Destroy()
    end)
end

return Window
