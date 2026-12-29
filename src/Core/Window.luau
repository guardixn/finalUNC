local Env: {[string]: any} = Import("Core/Env")
local Theme: {[string]: any} = Import("Core/Window/Theme")
local Catalog: {[string]: any} = Import("Core/Window/Catalog")
local Frame: {[string]: any} = Import("Core/Window/Frame")
local Header: {[string]: any} = Import("Core/Window/Header")
local List: {[string]: any} = Import("Core/Window/List")
local Panel: {[string]: any} = Import("Core/Window/Panel")
local Overview: {[string]: any} = Import("Core/Window/Overview")

local Window: {[string]: any} = {}
Window.__index = Window

local FaultLimit: number = 3
local TickSeconds: number = 0.1

local function FindHomes(): {any}
    local Homes: {any} = {}
    local HasHidden: boolean, Hidden: any = Env.Call((Env.Find("gethui")))

    local function Add(Read: () -> any): ()
        pcall(function(): ()
            local Home: any = Read()
            local Screen: any = Home:IsA("BasePlayerGui") and Home or Home:FindFirstAncestorWhichIsA("BasePlayerGui")

            if Screen and not Screen:IsA("StarterGui") then
                table.insert(Homes, Home)
            end
        end)
    end

    Add(function(): any
        return HasHidden and Hidden or nil
    end)
    Add(function(): any
        return game:GetService("CoreGui")
    end)
    Add(function(): any
        return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
    end)

    return Homes
end

local function RemoveOld(Homes: {any}): ()
    for _, Home: any in Homes do
        pcall(function(): ()
            for _, v: any in Home:GetChildren() do
                if v.Name == Theme.Title and v:IsA("ScreenGui") then
                    v:Destroy()
                end
            end
        end)
    end
end

local function Mount(Gui: any, Homes: {any}): boolean
    for _, Home: any in Homes do
        local Success: boolean, IsInside: any = pcall(function(): boolean
            Gui.Parent = Home

            return Gui:IsDescendantOf(game)
        end)

        if Success and IsInside then
            return true
        end
    end

    return false
end

function Window.New(Settings: any): any
    local Homes: {any} = FindHomes()
    local View: any = setmetatable({
        Settings = Settings,
        Catalog = Catalog.New(Settings.Records),
        Connections = {},
        Parts = {},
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
        IsRunning = true,
        IsMinimized = false,
        IsDead = false
    }, Window)

    pcall(function(): ()
        View.Tweens = game:GetService("TweenService")
        View.IsStill = game:GetService("GuiService").ReducedMotionEnabled
    end)
    RemoveOld(Homes)
    Frame.Build(View)
    View:Guard("header", Header.Build)
    View:Guard("function list", List.Build)
    View:Guard("panel", Panel.Build)

    if not Mount(View.Gui, Homes) then
        View:Destroy()
        error("gethui, CoreGui and PlayerGui do not accept it", 0)
    end

    View:Arrange()
    View:Flush()
    View:Listen(View.Gui:GetPropertyChangedSignal("AbsoluteSize"), function(): ()
        View.IsLayoutStale = true
    end)
    View:Listen(game:GetService("RunService").Heartbeat, function(): ()
        View:Flush()
    end)

    return View
end

function Window:Listen(Signal: any, Action: (...any) -> ()): ()
    table.insert(self.Connections, Signal:Connect(Action))
end

function Window:Guard(Name: string, Action: (...any) -> (), ...: any): ()
    if (self.Faults[Name] or 0) >= FaultLimit then
        return
    end

    local Success: boolean, Problem: any = pcall(Action, self, ...)

    if Success then
        return
    end

    self.Faults[Name] = (self.Faults[Name] or 0) + 1

    if self.Faults[Name] == 1 then
        self:Notice(`the {Name} of this window had an error: {tostring(Problem)}`)
    end
end

function Window:Animate(Object: any, Seconds: number, Goal: {[string]: any}): ()
    local Success: boolean = not self.IsStill and pcall(function(): ()
        self.Tweens:Create(Object, TweenInfo.new(Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), Goal):Play()
    end)

    if Success then
        return
    end

    for Key: string, Value: any in Goal do
        Object[Key] = Value
    end
end

function Window:IsReady(): boolean
    return self.Summary ~= nil and not self.IsRunning
end

function Window:IsLit(Status: string): boolean
    return self.Filter == "All" or Theme.Filters[self.Filter][Status] == true
end

function Window:Shows(Page: string): boolean
    return not self.IsMinimized and (not self.IsCompact or self.Page == Page)
end

function Window:Matches(Record: any): boolean
    return self.Catalog:Matches(Record, self.Filter, self.Query)
end

function Window:Folds(): {[any]: boolean}
    return self.Filter == "All" and self.Query == "" and self.Closed or self.ClosedNow
end

function Window:Arrange(): ()
    self.IsLayoutStale = false
    Frame.Fit(self)
    self:Guard("title bar", Frame.Arrange)
    Header.Arrange(self)
    self:Guard("function list", List.Arrange)
    self:Guard("panel", Panel.Arrange)
    self.IsHeadStale, self.IsListStale, self.IsPanelStale = true, true, true
end

function Window:Absorb(Records: {[any]: boolean}): {[any]: boolean}
    local Groups: {[any]: boolean} = {}

    for Record: any in Records do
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

function Window:Flush(): ()
    if self.IsDead then
        return
    end

    if self.IsLayoutStale then
        self:Arrange()
    end

    local Records: {[any]: boolean} = self.Dirty

    self.Dirty = {}

    local Groups: {[any]: boolean} = self:Absorb(Records)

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

    local IsForced: boolean = self.IsListStale == true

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

function Window:Refilter(): ()
    table.clear(self.ClosedNow)
    self.IsHeadStale, self.IsListStale = true, true

    for _, v: string in {"List", "Overview"} do
        if self.Parts[v] then
            self.Parts[v].CanvasPosition = Vector2.new(0, 0)
        end
    end
end

function Window:SetFilter(Filter: string): ()
    self.Filter = Filter
    self:Refilter()
end

function Window:SetQuery(Text: string): ()
    self.Query = string.lower(Text)
    self:Refilter()
end

function Window:ClearFilter(): ()
    self.Parts.Search.Text = ""
    self:SetQuery("")
    self:SetFilter("All")
end

function Window:Fold(Group: any, IsClosed: boolean): ()
    self:Folds()[Group] = IsClosed or nil
    self.IsListStale = true
end

function Window:Open(Page: string, Mode: string, Record: any): ()
    if self.Selected ~= Record then
        table.clear(self.Opened)

        if self.Parts.Details then
            self.Parts.Details.CanvasPosition = Vector2.new(0, 0)
        end
    end

    self.IsLayoutStale = self.IsLayoutStale or self.IsCompact and self.Page ~= Page
    self.Page, self.Mode, self.Selected = Page, Mode, Record
    self.IsPanelStale, self.IsListStale = true, true
end

function Window:Select(Record: any): ()
    self:Open("Panel", "Details", Record)
end

function Window:ShowList(): ()
    self:Open("List", self.Mode, self.Selected)
end

function Window:ShowOverview(): ()
    self:Open("Panel", "Overview", nil)
end

function Window:ShowGuide(): ()
    self:Open("Panel", self.Mode == "Guide" and "Overview" or "Guide", nil)
end

function Window:ShowFailure(Record: any): ()
    self:Folds()[self.Catalog.GroupOf[Record]] = nil
    self:Select(Record)
    self.WantsReveal = true
end

function Window:ShowFirstFailure(): ()
    local Record: any = self.Catalog:FirstFailure()

    if Record then
        self:ShowFailure(Record)
    end
end

function Window:Jump(Distance: number): ()
    local Failed: {any}, Position: number? = self.Catalog:Failures(self.Selected)

    if #Failed == 0 then
        self:Say("No function failed")
        return
    end

    self:ShowFailure(Failed[((Position or (Distance > 0 and 0 or 1)) + Distance - 1) % #Failed + 1])
end

function Window:Step(Distance: number): ()
    local Index: number = (table.find(self.Items, self.Selected) or 0) + Distance

    while self.Items[Index] and (self.Items[Index].Group or self.Items[Index].Title) do
        Index += Distance
    end

    if self.Items[Index] then
        self:Select(self.Items[Index])
        self.WantsReveal = true
    end
end

function Window:Toggle(): ()
    self.IsMinimized = not self.IsMinimized
    self.IsLayoutStale = true
end

function Window:Say(Text: string): ()
    Frame.Say(self, Text)
end

function Window:Copy(Read: () -> string, What: string): ()
    local Success: boolean, Text: any = pcall(Read)

    if not Success then
        self:Say(`Could not make the text: {tostring(Text)}`)
        return
    end

    local Called: boolean, Copied: any = pcall(self.Settings.Copy, Text)

    if Called and Copied == true then
        self:Say(`Copied {What}`)
        return
    end

    local Saved: string = self.SavedPath and ` Open workspace/{self.SavedPath} instead.` or ""

    self:Say(`Not copied, because this executor has no clipboard function that works.{Saved}`)
end

function Window:CopySelected(): ()
    local Record: any = self.Selected

    if not Record then
        return
    end

    self:Copy(function(): string
        return self.Settings.RecordText(Record)
    end, Record.Name)
end

function Window:Rerun(Records: {any}): ()
    local Success: boolean, Started: any = not self.IsRunning, false

    if Success then
        Success, Started = pcall(self.Settings.Rerun, Records)
    end

    if not Success and Started then
        self:Say(`Could not start: {tostring(Started)}`)
    elseif not Started then
        self:Say("Wait until the current run ends")
    end
end

function Window:RunFailures(): ()
    local Failed: {any} = self.Catalog:Failures()

    if #Failed == 0 and not self.IsRunning then
        self:Say("No function failed, so there is nothing to run")
        return
    end

    self:Rerun(Failed)
end

function Window:Update(Record: any): ()
    self.Dirty[Record] = true
end

function Window:Testing(Record: any, Case: any): ()
    self.Dirty[Record], self.Tests[Record], self.Newest = true, Case, Record
end

function Window:DescribeTest(): (string?, string?)
    local Record: any = self.Tests[self.Newest] and self.Newest or next(self.Tests)

    if not Record then
        return nil, nil
    end

    return Record.Name, self.Tests[Record].Name
end

function Window:Progress(Done: number, Total: number): ()
    if not self.IsRunning then
        self.IsRunning, self.Started, self.IsPanelStale = true, os.clock(), true

        for _, v: any in self.Settings.Records do
            self.Dirty[v] = true
        end
    end

    self.Done, self.Total, self.IsHeadStale = Done, Total, true
end

function Window:CloseFinishedGroups(): ()
    local Kept: any = self.Selected and self.Catalog.GroupOf[self.Selected]

    for _, v: any in self.Catalog.Groups do
        self.Closed[v] = self.Catalog:IsPerfect(v) and v ~= Kept or nil
    end
end

function Window:Finish(Summary: any, SavedPath: string?): ()
    if self.IsDead then
        return
    end

    local IsFirst: boolean = self.Summary == nil

    self.IsRunning, self.Summary, self.SavedPath = false, Summary, SavedPath
    table.clear(self.Tests)

    for _, v: any in self.Settings.Records do
        self.Catalog:Settle(v)
        self.Dirty[v] = true
    end

    self.Catalog:Sort()

    if self.IsCompact and self.Page == "List" and not self.Selected then
        self.Selected = self.Catalog:FirstFailure()
        self.Mode = self.Selected and "Details" or "Overview"
    end

    if IsFirst then
        self:CloseFinishedGroups()
    end

    self.IsHeadStale, self.IsListStale, self.IsPanelStale = true, true, true
    self.WantsReveal = true
end

function Window:Notice(Text: string): ()
    table.insert(self.Notices, tostring(Text))
    self.IsLayoutStale = true
end

function Window:Destroy(): ()
    if self.IsDead then
        return
    end

    self.IsDead = true

    for _, v: any in self.Connections do
        v:Disconnect()
    end

    table.clear(self.Connections)
    pcall(function(): ()
        self.Halo:Destroy()
        self.Gui:Destroy()
    end)
end

return Window