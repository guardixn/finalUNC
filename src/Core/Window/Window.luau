local Catalog = require("@finalUNC/Core/Window/Catalog")
local Env = require("@finalUNC/Core/Env")
local Frame = require("@finalUNC/Core/Window/Frame")
local Header = require("@finalUNC/Core/Window/Header")
local List = require("@finalUNC/Core/Window/List")
local Menu = require("@finalUNC/Core/Window/Menu")
local Overview = require("@finalUNC/Core/Window/Overview")
local Panel = require("@finalUNC/Core/Window/Panel")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local Widgets = require("@finalUNC/Core/Window/Widgets")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type Group = WindowTypes.Group
type View = WindowTypes.View

local Window = {}
Window.__index = Window

local FaultLimit: number = 3
local TickSeconds: number = 0.1

local function FindHomes(): { Instance }
    local Homes: { Instance } = {}
    local HasHidden: boolean, Hidden: any = Env.Call((Env.Find("gethui")))

    local function Add(Read: () -> Instance?): ()
        pcall(function(): ()
            local Home: Instance? = Read()

            if not Home then
                return
            end

            local Screen: Instance? = Home:IsA("BasePlayerGui") and Home
                or Home:FindFirstAncestorWhichIsA("BasePlayerGui")

            if Screen and not Screen:IsA("StarterGui") then
                table.insert(Homes, Home)
            end
        end)
    end

    Add(function(): Instance?
        return HasHidden and Hidden or nil
    end)
    Add(function(): Instance?
        return game:GetService("CoreGui")
    end)
    Add(function(): Instance?
        return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
    end)

    return Homes
end

local function RemoveOld(Homes: { Instance }): ()
    for _, Home: Instance in Homes do
        pcall(function(): ()
            for _, v: Instance in Home:GetChildren() do
                if v.Name == Theme.Title and v:IsA("ScreenGui") then
                    v:Destroy()
                end
            end
        end)
    end
end

local function Mount(Gui: ScreenGui, Homes: { Instance }): boolean
    for _, Home: Instance in Homes do
        local Success: boolean, IsInside: boolean = pcall(function(): boolean
            Gui.Parent = Home

            return Gui:IsDescendantOf(game)
        end)

        if Success and IsInside then
            return true
        end
    end

    return false
end

function Window.New(Settings: WindowTypes.Settings): View
    local Homes: { Instance } = FindHomes()

    RemoveOld(Homes)
    Widgets.FindIcons()

    local Gui: ScreenGui, Root: Frame, Halo: Frame = Frame.NewRoot()
    local Fields: WindowTypes.ViewFields = {
        Settings = Settings,
        Catalog = Catalog.New(Settings.Records),
        Parts = {},
        Gui = Gui,
        Root = Root,
        Halo = Halo,
        Connections = {},
        Faults = {},
        Dirty = {},
        Closed = {},
        ClosedNow = {},
        Opened = {},
        Items = {},
        Notices = {},
        Tests = {},
        FirstNotice = 1,
        Filter = "All",
        Query = "",
        Page = "List",
        Mode = "Overview",
        Messages = 0,
        Done = 0,
        Total = #Settings.Records,
        Started = os.clock(),
        Ticked = 0,
        Finished = 0,
        X = 0,
        Y = 0,
        Width = 0,
        Height = 0,
        Top = 0,
        Side = 0,
        RowHeight = 32,
        ListWidth = 0,
        ListHeight = 0,
        PanelWidth = 0,
        PanelHeight = 0,
        TotalWidth = 0,
        TotalHeight = 0,
        IsRunning = true,
        IsMinimized = false,
        IsDead = false,
        IsStill = false,
        IsTouch = false,
        IsHovered = false,
        IsPlaced = false,
        IsCompact = false,
        IsNarrow = false,
        IsLayoutStale = false,
        IsHeadStale = false,
        IsListStale = false,
        IsPanelStale = false,
        IsFolding = false,
        WantsReveal = false,
        WantsSlide = false,
    }
    local View: View = setmetatable(Fields, Window)

    pcall(function(): ()
        View.IsStill = game:GetService("GuiService").ReducedMotionEnabled
    end)
    Frame.Build(View)
    View:Guard("header", Header.Build)
    View:Guard("function list", List.Build)
    View:Guard("panel", Panel.Build)
    View:Guard("run menu", Menu.Build)

    if not Mount(View.Gui, Homes) then
        View:Destroy()
        error("gethui, CoreGui and PlayerGui do not accept it", 0)
    end

    View:Arrange()
    View:Flush()
    View:Guard("first animation", Frame.Appear)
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
    Frame.Fit(self)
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
        self:Guard("tabs", List.PaintTabs)
        self:Guard("details bar", Panel.PaintTools)
    end

    if self.IsMinimized then
        return
    end

    local IsForced: boolean = self.IsListStale

    if IsForced then
        self.IsListStale = false
        self:Guard("function list", List.Collect)
        self:Guard("overview", Overview.Layout)
    end

    if self.IsPanelStale then
        self.IsPanelStale = false
        Panel.Paint(self)
    end

    if IsForced or next(Records) then
        self:Guard("function list", List.PaintRows, IsForced, Records, Groups)
        self:Guard("overview", Overview.Paint, Records, Groups)
    end

    if self.WantsReveal then
        self.WantsReveal = false
        self:Guard("function list", List.Reveal)
    end
end

function Window.Refilter(self: View): ()
    table.clear(self.ClosedNow)
    self.IsHeadStale, self.IsListStale = true, true

    if self.Parts.List then
        self.Parts.List.Object.CanvasPosition = Vector2.new(0, 0)
    end

    if self.Parts.Overview then
        self.Parts.Overview.Object.CanvasPosition = Vector2.new(0, 0)
    end
end

function Window.SetFilter(self: View, Filter: WindowTypes.Filter): ()
    self.Filter = Filter
    self:Refilter()
end

function Window.SetQuery(self: View, Text: string): ()
    self.Query = string.lower(Text)
    self:Refilter()
end

function Window.ClearFilter(self: View): ()
    if self.Parts.Search then
        self.Parts.Search.Text = ""
    end

    self:SetQuery("")
    self:SetFilter("All")
end

function Window.Fold(self: View, Group: Group, IsClosed: boolean): ()
    self:Folds()[Group] = IsClosed
    self.IsListStale = true
end

function Window.Open(self: View, Page: WindowTypes.Page, Mode: WindowTypes.Mode, Record: Types.Record?): ()
    self.WantsSlide = self.WantsSlide or self.Selected ~= Record or self.Mode ~= Mode

    if self.Selected ~= Record then
        table.clear(self.Opened)

        if self.Parts.Details then
            self.Parts.Details.Object.CanvasPosition = Vector2.new(0, 0)
        end
    end

    self.IsLayoutStale = self.IsLayoutStale or self.IsCompact and self.Page ~= Page
    self.Page, self.Mode, self.Selected = Page, Mode, Record
    self.IsPanelStale, self.IsListStale = true, true
end

function Window.Select(self: View, Record: Types.Record): ()
    self:Open("Panel", "Details", Record)
end

function Window.ShowList(self: View): ()
    self:Open("List", self.Mode, self.Selected)
end

function Window.ShowOverview(self: View): ()
    self:Open("Panel", "Overview", nil)
end

function Window.ShowGuide(self: View): ()
    if self.Mode == "Guide" then
        self:ShowOverview()
        return
    end

    self:Open("Panel", "Guide", nil)
end

function Window.ShowFailure(self: View, Record: Types.Record): ()
    self:Folds()[self.Catalog.GroupOf[Record]] = false
    self:Select(Record)
    self.WantsReveal = true
end

function Window.ShowFirstFailure(self: View): ()
    local Record: Types.Record? = self.Catalog:FirstFailure()

    if Record then
        self:ShowFailure(Record)
    end
end

function Window.Jump(self: View, Distance: number): ()
    local Failed: { Types.Record }, Position: number? = self.Catalog:Failures(self.Selected)

    if #Failed == 0 then
        self:Say("No function failed")
        return
    end

    self:ShowFailure(Failed[((Position or (Distance > 0 and 0 or 1)) + Distance - 1) % #Failed + 1])
end

function Window.Step(self: View, Distance: number): ()
    local Index: number = (List.Find(self, self.Selected) or 0) + Distance

    while self.Items[Index] do
        local Record: Types.Record? = self.Items[Index].Record

        if Record then
            self:Select(Record)
            self.WantsReveal = true
            return
        end

        Index += Distance
    end
end

function Window.Toggle(self: View): ()
    self.IsMinimized = not self.IsMinimized
    self.IsLayoutStale, self.IsFolding = true, true
end

function Window.Say(self: View, Text: string): ()
    Frame.Say(self, Text)
end

function Window.Copy(self: View, Read: () -> string, What: string): ()
    local Success: boolean, Text: string = pcall(Read)

    if not Success then
        self:Say(`Could not make the text: {tostring(Text)}`)
        return
    end

    local Called: boolean, Copied: boolean = pcall(self.Settings.Copy, Text)

    if Called and Copied == true then
        self:Say(`Copied {What}`)
        return
    end

    local Saved: string = self.SavedPath and ` Open workspace/{self.SavedPath} instead.` or ""

    self:Say(`Not copied, because this executor has no clipboard function that works.{Saved}`)
end

function Window.CopySelected(self: View): ()
    local Record: Types.Record? = self.Selected

    if not Record then
        return
    end

    self:Copy(function(): string
        return self.Settings.RecordText(Record)
    end, Record.Name)
end

function Window.CopyCase(self: View, Case: Types.CaseResult): ()
    local Record: Types.Record? = self.Selected

    if Record then
        self:Copy(function(): string
            return self.Settings.CaseText(Record, Case)
        end, Case.State == "Failed" and "this failed check" or "this check")
    end
end

function Window.CopyFix(self: View): ()
    local Success: boolean, Text: string? = pcall(self.Settings.FixText)

    if Success and not Text then
        self:Say("Nothing failed, so there is nothing to fix")
        return
    end

    self:Copy(function(): string
        return Success and Text or error(Text, 0)
    end, "the failures as a prompt. Paste it into your AI")
end

function Window.CopyLink(self: View): ()
    if not self:IsReady() then
        self:Say("Wait until the current run ends")
        return
    end

    local Success: boolean, Link: string? = pcall(self.Settings.Link)

    if Success and not Link then
        self:Say("No check ran, so there is no result to share")
        return
    end

    self:Copy(function(): string
        return Success and Link or error(Link, 0)
    end, "the link to your result")
end

function Window.Rerun(self: View, Records: { Types.Record }, Choice: Types.Choice): ()
    local Success: boolean, Started: unknown = not self.IsRunning, false

    if Success then
        Success, Started = pcall(self.Settings.Rerun, Records, Choice)
    end

    if not Success and Started then
        self:Say(`Could not start: {tostring(Started)}`)
    elseif not Started then
        self:Say("Wait until the current run ends")
    end
end

function Window.RunFailures(self: View): ()
    local Failed: { Types.Record } = self.Catalog:Failures()

    if #Failed == 0 and not self.IsRunning then
        self:Say("No function failed, so there is nothing to run")
        return
    end

    self:Rerun(Failed, "Same")
end

function Window.Update(self: View, Record: Types.Record): ()
    self.Dirty[Record] = true
end

function Window.Testing(self: View, Record: Types.Record, Case: Types.CaseResult): ()
    self.Dirty[Record], self.Tests[Record], self.Newest = true, Case, Record
end

function Window.DescribeTest(self: View): (string?, string?)
    local Newest: Types.Record? = self.Newest

    if Newest and self.Tests[Newest] then
        return Newest.Name, self.Tests[Newest].Name
    end

    for Record: Types.Record, Case: Types.CaseResult in self.Tests do
        return Record.Name, Case.Name
    end

    return nil, nil
end

function Window.Progress(self: View, Done: number, Total: number): ()
    if not self.IsRunning then
        self.IsRunning, self.Started, self.IsPanelStale = true, os.clock(), true

        for _, v: Types.Record in self.Settings.Records do
            self.Dirty[v] = true
        end
    end

    self.Done, self.Total, self.IsHeadStale = Done, Total, true
end

function Window.CloseFinishedGroups(self: View): ()
    local Kept: Group? = self.Selected and self.Catalog.GroupOf[self.Selected]

    for _, v: Group in self.Catalog.Groups do
        self.Closed[v] = self.Catalog:IsPerfect(v) and v ~= Kept
    end
end

function Window.Finish(self: View, Summary: Types.Summary, SavedPath: string?): ()
    if self.IsDead then
        return
    end

    local IsFirst: boolean = self.Summary == nil

    self.IsRunning, self.Summary, self.SavedPath = false, Summary, SavedPath
    self.Finished = os.clock()
    table.clear(self.Tests)

    for _, v: Types.Record in self.Settings.Records do
        self.Catalog:Settle(v)
        self.Dirty[v] = true
    end

    self.Catalog:Sort()

    if self.IsCompact and self.Page == "List" and not self.Selected then
        local First: Types.Record? = self.Catalog:FirstFailure()

        self.Selected, self.Mode = First, "Overview"

        if First then
            self.Mode = "Details"
        end
    end

    if IsFirst then
        self:CloseFinishedGroups()
    end

    self.IsHeadStale, self.IsListStale, self.IsPanelStale = true, true, true
    self.WantsReveal = true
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
