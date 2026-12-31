local Types = require("@finalUNC/Types")

export type Filter = "All" | "Failed" | "Broken" | "Partial" | "Missing" | "Skipped" | "Working"
export type Page = "List" | "Panel"
export type Mode = "Overview" | "Details" | "Guide"
export type Weight = "Body" | "Medium" | "Strong" | "Code" | "Icon" | "IconLine"
export type LookName = Types.Status | Types.State | "Notice"
export type Properties = { [string]: any }

export type Look = {
    Color: Color3,
    Back: Color3,
    Fill: "Full" | "Half" | "Ring",
    Icon: string,
}

export type Icon = {
    Object: TextLabel,
    Ring: UIStroke?,
    Half: UIGradient?,
}

export type Bar = {
    Object: Frame,
    Pieces: { Frame },
    Goals: { number },
}

export type Move = (Object: GuiObject, Goal: Properties) -> ()

export type Menu = {
    Object: Frame,
    Texts: { TextLabel },
    Height: number,
}

export type Modes = {
    Strict: TextButton,
    Lenient: TextButton,
    Text: TextLabel,
}

export type Spot = {
    X: number,
    Y: number,
    Width: number,
    Height: number,
}

export type Notice = {
    Text: string,
    Button: string?,
    Action: (() -> ())?,
}

export type Share = {
    Color: Color3,
    Count: number,
}

export type Block = {
    Value: TextLabel,
    Space: UIPadding,
    Caption: TextLabel,
    Sign: TextLabel,
}

export type Check = {
    Object: Frame,
    Space: UIPadding,
    Head: TextButton,
    Edge: UIPadding,
    Icon: Icon,
    Sign: { Frame },
    Tag: TextLabel,
    Copy: TextButton,
    Case: Types.CaseResult?,
    Blocks: { Block },
    IsOpen: boolean,
    Position: number,
}

export type Group = {
    Name: string,
    Section: string?,
    Sorted: { Types.Record },
    Counts: Types.Counts,
}

export type Section = {
    Name: string,
    Groups: { Group },
}

export type Tally = {
    Passed: number,
    Total: number,
}

export type Catalog = {
    Records: { Types.Record },
    Sections: { Section },
    Groups: { Group },
    GroupOf: { [Types.Record]: Group },
    PositionOf: { [Types.Record]: number },
    Known: { [Types.Record]: Types.Status },
    Shelf: { [Types.Record]: Types.Status },
    Tallies: { [Types.Record]: Tally },
    Counts: Types.Counts,

    read Settle: (self: Catalog, Record: Types.Record, KeepsShelf: boolean?) -> boolean,
    read Sort: (self: Catalog) -> (),
    read IsPerfect: (self: Catalog, Group: Group) -> boolean,
    read Matches: (self: Catalog, Record: Types.Record, Filter: Filter, Query: string) -> boolean,
    read Failures: (self: Catalog, Selected: Types.Record?) -> ({ Types.Record }, number?),
    read FirstFailure: (self: Catalog) -> Types.Record?,
}

export type ListItem = {
    Title: string?,
    Group: Group?,
    Record: Types.Record?,
    IsOpen: boolean,
}

export type Row = {
    Object: TextButton,
    Icon: Icon,
    Sign: { Frame },
    Name: TextLabel,
    Count: TextLabel,
    Item: ListItem?,
    Index: number,
    IsHovered: boolean,
}

-- A heading, a card or a row of the overview. Only the ones that are visible have a widget.
export type Place = {
    X: number,
    Y: number,
    Width: number,
    Height: number,
    Title: string?,
    Group: Group?,
    Record: Types.Record?,
}

export type Widget<Parts> = {
    Object: GuiObject,
    Parts: Parts,
    Item: Place?,
}

export type Pool<Parts> = {
    Items: { Place },
    Used: { [Place]: Widget<Parts> },
    Free: { Widget<Parts> },
}

export type CardParts = {
    Name: TextLabel,
    Count: TextLabel,
    Bar: Bar,
}

export type RowParts = {
    Button: TextButton,
    Icon: Icon,
}

export type Parts = {
    Bar: {
        Object: Frame,
        Brand: Frame,
        Brief: TextLabel,
        About: TextLabel,
        Discord: TextButton,
        Grid: TextButton,
        Help: TextButton,
        Minimize: TextButton,
        MinimizeStroke: Frame?,
    }?,
    Toast: TextLabel?,
    Grip: TextButton?,
    Header: Frame?,
    Score: {
        Object: Frame,
        Value: TextLabel,
        Note: TextLabel,
        Facts: { { Caption: TextLabel, Value: TextLabel } },
    }?,
    Actions: {
        Object: Frame,
        Stack: UIListLayout,
        CopyFix: TextButton,
        Share: TextButton,
        Run: TextButton,
    }?,
    Menus: {
        Cover: TextButton,
        Run: Menu,
        Share: Menu,
        Modes: Modes,
    }?,
    Progress: {
        Total: Bar,
        Brief: TextLabel,
        Now: TextLabel,
        Legend: Frame,
        Items: { [Types.Status]: TextButton },
    }?,
    Strip: {
        Object: Frame,
        Icon: Icon,
        Text: TextLabel,
        Offer: TextButton,
    }?,
    Search: TextBox?,
    Tabs: {
        Object: Frame,
        Items: { [Filter]: { Object: TextButton, Count: TextLabel, Name: TextLabel } },
    }?,
    List: {
        Object: ScrollingFrame,
        Empty: Frame,
        EmptyText: TextLabel,
        Rows: { Row },
    }?,
    Panel: Frame?,
    Tools: {
        Back: TextButton,
        ToOverview: TextButton,
        Heading: TextLabel,
        Previous: TextButton,
        Next: TextButton,
        Where: TextLabel,
        CopyOne: TextButton,
        RunOne: TextButton,
        ToFailure: TextButton,
    }?,
    Overview: {
        Object: ScrollingFrame,
        Headings: Pool<TextLabel>,
        Cards: Pool<CardParts>,
        Rows: Pool<RowParts>,
    }?,
    Details: {
        Object: ScrollingFrame,
        Name: TextLabel,
        Chip: TextLabel,
        ChipIcon: Icon,
        Meta: TextLabel,
        CheckBar: Bar,
        Purpose: TextLabel,
        Signature: TextLabel,
        Reason: Block,
        FoundAs: Block,
        Causes: Block,
        Blind: Block,
        Heads: { TextLabel },
        Checks: { Check },
    }?,
    Guide: {
        Object: ScrollingFrame,
        Note: TextLabel,
    }?,
}

export type Held = {
    Input: InputObject,
    Mode: "Move" | "Resize",
    FromX: number,
    FromY: number,
    X: number,
    Y: number,
    Width: number,
    Height: number,
}

export type Settings = {
    Info: Types.Info,
    Records: { Types.Record },
    Copy: (Text: string) -> boolean,
    FullText: () -> string,
    RecordText: (Record: Types.Record) -> string,
    CaseText: (Record: Types.Record, Case: Types.CaseResult) -> string,
    FixText: () -> string?,
    Link: () -> string?,
    Verify: () -> (string?, string?),
    Rerun: (Records: { Types.Record }) -> boolean,
    Restart: (Choice: Types.Choice, IsLenient: boolean, Spot: Spot?) -> boolean,
    IsLenient: boolean,
    Spot: Spot?,
}

export type ViewFields = {
    Settings: Settings,
    Catalog: Catalog,
    Parts: Parts,
    Gui: ScreenGui,
    Root: Frame,
    Halo: Frame,
    Connections: { RBXScriptConnection },
    Faults: { [string]: number },

    Items: { ListItem },
    Notices: { Notice },
    Tests: { [Types.Record]: Types.CaseResult },
    Dirty: { [Types.Record]: boolean },
    Closed: { [Group]: boolean },
    ClosedNow: { [Group]: boolean },
    Opened: { [number]: boolean },
    Toggled: number?,
    Selected: Types.Record?,
    Newest: Types.Record?,
    Summary: Types.Summary?,
    SavedPath: string?,

    Filter: Filter,
    Query: string,
    Page: Page,
    Mode: Mode,
    FirstNotice: number,
    Messages: number,
    Done: number,
    Total: number,
    Started: number,
    Ticked: number,
    Finished: number,
    Held: Held?,

    X: number,
    Y: number,
    Width: number,
    Height: number,
    Top: number,
    Side: number,
    RowHeight: number,
    ListWidth: number,
    ListHeight: number,
    PanelWidth: number,
    PanelHeight: number,
    TotalWidth: number,
    TotalHeight: number,

    IsLenient: boolean,
    IsRunning: boolean,
    IsMinimized: boolean,
    IsDead: boolean,
    IsStill: boolean,
    IsTouch: boolean,
    IsHovered: boolean,
    IsPlaced: boolean,
    IsCompact: boolean,
    IsNarrow: boolean,
    IsLayoutStale: boolean,
    IsHeadStale: boolean,
    IsListStale: boolean,
    IsPanelStale: boolean,
    IsFolding: boolean,
    WantsReveal: boolean,
    WantsSlide: boolean,
}

export type View = ViewFields & {
    read Listen: <A...>(self: View, Signal: RBXScriptSignal<A...>, Action: (A...) -> ()) -> (),
    read Guard: <A...>(self: View, Name: string, Action: (View, A...) -> (), A...) -> (),
    read Animate: (self: View, Object: Instance, Seconds: number, Goal: Properties) -> (),
    read IsReady: (self: View) -> boolean,
    read IsLit: (self: View, Status: Types.Status) -> boolean,
    read Shows: (self: View, Page: Page) -> boolean,
    read Matches: (self: View, Record: Types.Record) -> boolean,
    read Folds: (self: View) -> { [Group]: boolean },
    read Arrange: (self: View) -> (),
    read Absorb: (self: View, Records: { [Types.Record]: boolean }) -> { [Group]: boolean },
    read Flush: (self: View) -> (),
    read Refilter: (self: View) -> (),
    read SetFilter: (self: View, Filter: Filter) -> (),
    read SetQuery: (self: View, Text: string) -> (),
    read ClearFilter: (self: View) -> (),
    read Fold: (self: View, Group: Group, IsClosed: boolean) -> (),
    read Open: (self: View, Page: Page, Mode: Mode, Record: Types.Record?) -> (),
    read Select: (self: View, Record: Types.Record) -> (),
    read ShowList: (self: View) -> (),
    read ShowOverview: (self: View) -> (),
    read ShowGuide: (self: View) -> (),
    read ShowFailure: (self: View, Record: Types.Record) -> (),
    read ShowFirstFailure: (self: View) -> (),
    read Jump: (self: View, Distance: number) -> (),
    read Step: (self: View, Distance: number) -> (),
    read Toggle: (self: View) -> (),
    read Say: (self: View, Text: string) -> (),
    read Copy: (self: View, Read: () -> string, What: string) -> (),
    read CopySelected: (self: View) -> (),
    read CopyCase: (self: View, Case: Types.CaseResult) -> (),
    read CopyFix: (self: View) -> (),
    read CopyLink: (self: View) -> (),
    read CopyVerifiedLink: (self: View) -> (),
    read Rerun: (self: View, Records: { Types.Record }) -> (),
    read Restart: (self: View, Choice: Types.Choice) -> (),
    read RunFailures: (self: View) -> (),
    read Update: (self: View, Record: Types.Record) -> (),
    read Testing: (self: View, Record: Types.Record, Case: Types.CaseResult) -> (),
    read DescribeTest: (self: View) -> (string?, string?),
    read Progress: (self: View, Done: number, Total: number) -> (),
    read CloseFinishedGroups: (self: View) -> (),
    read Finish: (self: View, Summary: Types.Summary, SavedPath: string?) -> (),
    read Notice: (self: View, Text: string, Button: string?, Action: (() -> ())?) -> (),
    read Destroy: (self: View) -> (),
}

return {}
