local Strings = require("@finalUNC/Window/Widgets/Strings")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type Group = WindowTypes.Group
type ListItem = WindowTypes.ListItem
type View = WindowTypes.View

local Contents = {}

local function CollectGroup(View: View, Items: { ListItem }, Group: Group, Title: string?): boolean
    local IsOpen: boolean, HasAny: boolean = not View:Folds()[Group], false

    for _, v: Types.Record in Group.Sorted do
        if not View:Matches(v) then
            continue
        end

        if not HasAny then
            if Title then
                table.insert(Items, {
                    Title = Title,
                    IsOpen = false,
                })
            end

            table.insert(Items, {
                Group = Group,
                IsOpen = IsOpen,
            })
        end

        HasAny = true

        if IsOpen then
            table.insert(Items, {
                Record = v,
                IsOpen = false,
            })
        end
    end

    return HasAny
end

function Contents.Collect(View: View): ()
    local Parts: WindowTypes.Parts, Items: { ListItem } = View.Parts, {}

    for _, Section: WindowTypes.Section in View.Catalog.Sections do
        local Title: string? = Section.Name

        for _, v: Group in Section.Groups do
            if CollectGroup(View, Items, v, Title) then
                Title = nil
            end
        end
    end

    View.Items = Items

    if not Parts.List then
        return
    end

    Parts.List.Object.CanvasSize = UDim2.fromOffset(0, #Items * View.RowHeight)
    Parts.List.Object.Visible = #Items > 0 and View:Shows("List")
    Parts.List.Empty.Visible = #Items == 0 and View:Shows("List")
    Parts.List.EmptyText.Text = `There are no {string.lower(View.Filter)} functions.`

    if View.Query ~= "" and Parts.Search then
        local Where: string = View.Filter == "All" and "" or ` in {View.Filter}`

        Parts.List.EmptyText.Text = `No function matches "{Strings.Line(Parts.Search.Text)}"{Where}.`
    end
end

function Contents.Find(View: View, Record: Types.Record?): number?
    for Index: number, v: ListItem in View.Items do
        if Record and v.Record == Record then
            return Index
        end
    end

    return nil
end

function Contents.Reveal(View: View): ()
    local Built, Index: number? = View.Parts.List, Contents.Find(View, View.Selected)

    if not Built or not Index then
        return
    end

    local Top: number, Bottom: number = (Index - 1) * View.RowHeight, Index * View.RowHeight
    local Scroll: number = Built.Object.CanvasPosition.Y

    if Top < Scroll + View.RowHeight or Bottom > Scroll + View.ListHeight - View.RowHeight then
        local Limit: number = math.max(#View.Items * View.RowHeight - View.ListHeight, 0)

        Built.Object.CanvasPosition = Vector2.new(0, math.clamp(math.floor(Top - View.ListHeight / 3), 0, Limit))
    end
end

return Contents
