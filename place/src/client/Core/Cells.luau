--!strict
export type Cell = {
    Center: Vector3,
    Radius: number,
    Parts: {BasePart}
}

local Cells = {}

local function Measure(Cell: Cell): ()
    local Low: Vector3 = Cell.Parts[1].Position
    local High: Vector3 = Low
    for _, v: BasePart in Cell.Parts do
        Low = Low:Min(v.Position)
        High = High:Max(v.Position)
    end

    Cell.Center = (Low + High) / 2
    for _, v: BasePart in Cell.Parts do
        Cell.Radius = math.max(Cell.Radius, (v.Position - Cell.Center).Magnitude + v.Size.Magnitude / 2)
    end
end

function Cells.Split(Parts: {BasePart}, Size: number): {Cell}
    local Found: {[Vector3]: Cell} = {}
    local List: {Cell} = {}
    for _, v: BasePart in Parts do
        local Key: Vector3 = (v.Position / Size):Floor()
        local Cell: Cell = Found[Key] or {Center = Key, Radius = 0, Parts = {}}
        if not Found[Key] then
            Found[Key] = Cell
            table.insert(List, Cell)
        end

        table.insert(Cell.Parts, v)
    end

    for _, v: Cell in List do
        Measure(v)
    end

    return List
end

return Cells