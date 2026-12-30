local Contents = require("@finalUNC/Window/List/Contents")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type Group = WindowTypes.Group
type View = WindowTypes.View

local Navigation = {}

function Navigation.Refilter(self: View): ()
    table.clear(self.ClosedNow)
    self.IsHeadStale, self.IsListStale = true, true

    if self.Parts.List then
        self.Parts.List.Object.CanvasPosition = Vector2.new(0, 0)
    end

    if self.Parts.Overview then
        self.Parts.Overview.Object.CanvasPosition = Vector2.new(0, 0)
    end
end

function Navigation.SetFilter(self: View, Filter: WindowTypes.Filter): ()
    self.Filter = Filter
    self:Refilter()
end

function Navigation.SetQuery(self: View, Text: string): ()
    self.Query = string.lower(Text)
    self:Refilter()
end

function Navigation.ClearFilter(self: View): ()
    if self.Parts.Search then
        self.Parts.Search.Text = ""
    end

    self:SetQuery("")
    self:SetFilter("All")
end

function Navigation.Fold(self: View, Group: Group, IsClosed: boolean): ()
    self:Folds()[Group] = IsClosed
    self.IsListStale = true
end

function Navigation.Open(self: View, Page: WindowTypes.Page, Mode: WindowTypes.Mode, Record: Types.Record?): ()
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

function Navigation.Select(self: View, Record: Types.Record): ()
    self:Open("Panel", "Details", Record)
end

function Navigation.ShowList(self: View): ()
    self:Open("List", self.Mode, self.Selected)
end

function Navigation.ShowOverview(self: View): ()
    self:Open("Panel", "Overview", nil)
end

function Navigation.ShowGuide(self: View): ()
    if self.Mode == "Guide" then
        self:ShowOverview()
        return
    end

    self:Open("Panel", "Guide", nil)
end

function Navigation.ShowFailure(self: View, Record: Types.Record): ()
    self:Folds()[self.Catalog.GroupOf[Record]] = false
    self:Select(Record)
    self.WantsReveal = true
end

function Navigation.ShowFirstFailure(self: View): ()
    local Record: Types.Record? = self.Catalog:FirstFailure()

    if Record then
        self:ShowFailure(Record)
    end
end

function Navigation.Jump(self: View, Distance: number): ()
    local Failed: { Types.Record }, Position: number? = self.Catalog:Failures(self.Selected)

    if #Failed == 0 then
        self:Say("No function failed")
        return
    end

    self:ShowFailure(Failed[((Position or (Distance > 0 and 0 or 1)) + Distance - 1) % #Failed + 1])
end

function Navigation.Step(self: View, Distance: number): ()
    local Index: number = (Contents.Find(self, self.Selected) or 0) + Distance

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

return Navigation
