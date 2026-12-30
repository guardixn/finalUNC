local Catalog = require("@finalUNC/Window/Catalog")
local WindowTypes = require("@finalUNC/Window/Types")

local Fields = {}

local Nowhere: WindowTypes.Spot = {
    X = 0,
    Y = 0,
    Width = 0,
    Height = 0,
}

function Fields.New(Settings: WindowTypes.Settings, Gui: ScreenGui, Root: Frame, Halo: Frame): WindowTypes.ViewFields
    local Spot: WindowTypes.Spot = Settings.Spot or Nowhere

    return {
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
        X = Spot.X,
        Y = Spot.Y,
        Width = Spot.Width,
        Height = Spot.Height,
        Top = 0,
        Side = 0,
        RowHeight = 32,
        ListWidth = 0,
        ListHeight = 0,
        PanelWidth = 0,
        PanelHeight = 0,
        TotalWidth = 0,
        TotalHeight = 0,
        IsLenient = Settings.IsLenient,
        IsRunning = true,
        IsMinimized = false,
        IsDead = false,
        IsStill = false,
        IsTouch = false,
        IsHovered = false,
        IsPlaced = Settings.Spot ~= nil,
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
end

return Fields
