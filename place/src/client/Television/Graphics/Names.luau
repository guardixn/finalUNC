--!strict
local Kit = require(script.Parent.Parent.Kit)

export type Names = {
    Group: Frame,
    Name: TextLabel,
    Role: TextLabel
}

local Top: number = 404

local Names = {}

function Names.New(Parent: Instance): Names
    local Group: Frame = Kit.Frame(Parent, 0, Top, 700, 116, nil, 3)
    local Role: TextLabel = Kit.Pill(Group, 0, 66, 48, 36, Kit.Colors.Navy, Kit.Colors.Ice, 1)
    Role.FontFace = Kit.Fonts.Body

    return {
        Group = Group,
        Name = Kit.Pill(Group, 0, 0, 66, 50, Kit.Colors.White, Kit.Colors.Navy, 2),
        Role = Role
    }
end

function Names.Draw(Self: Names, Shown: number, Name: string, Role: string): ()
    if not Kit.Show(Self.Group, Shown > 0.01) then
        return
    end

    Kit.Move(Self.Group, 48 - (1 - Shown) * 760, Top)
    Kit.Write(Self.Name, Name)
    Kit.Write(Self.Role, Role)
end

return Names