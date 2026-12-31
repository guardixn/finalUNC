local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Settings = {}

function Settings.Copy(Given: Types.Options): Types.Options
    local Options: any = {}

    for Key: string, Value: unknown in next, Given :: any do
        Options[Key] = Value
    end

    return Options
end

local function WithEverything(Options: Types.Options): Types.Options
    Options.Crash, Options.Teleport = true, true

    return Options
end

function Settings.For(Choice: Types.Choice, IsLenient: boolean, Given: Types.Options): Types.Options
    local Options: Types.Options = Settings.Copy(Given)

    Options.Standard = Choice == "Standard"
    Options.Lenient = IsLenient and Choice ~= "Everything"
    Options.All = Given.All or Choice == "Everything"

    return Options.All and WithEverything(Options) or Options
end

function Settings.Read(): (Types.Options, { string })
    local Given: any = shared.finalUNC
    local Problems: { string }, Known: { [unknown]: boolean } = {}, {}

    if type(Given) ~= "table" then
        if Given ~= nil then
            table.insert(Problems, "shared.finalUNC must be a table, so the default settings are used")
        end

        Given = {}
    end

    local function Read<T>(Name: string, Default: T): T
        local Value: any = rawget(Given, Name)

        Known[Name] = true

        if Value == nil then
            return Default
        elseif type(Value) ~= type(Default) then
            table.insert(
                Problems,
                `the setting {Name} must be a {type(Default)}, not a {type(Value)}, so its default is used`
            )
            return Default
        end

        return Value
    end

    local Options: Types.Options = {
        Standard = Read("Standard", false),
        Lenient = Read("Lenient", false),
        All = Read("All", false),
        Only = Read("Only", {}),
        Skip = Read("Skip", {}),
        Custom = Read("Custom", Read("Extra", {})),
        Debug = Read("Debug", false),
        Crash = Read("Crash", false),
        Prompt = Read("Prompt", false),
        Teleport = Read("Teleport", false),
        Seed = Read("Seed", 0),
        Save = Read("Save", true),
        Window = Read("Window", true),
        Invite = Read("Invite", true),
    }

    for Key: unknown in next, Given do
        if not Known[Key] then
            table.insert(Problems, `there is no setting with the name {Values.Describe(Key)}`)
        end
    end

    return Options.All and WithEverything(Options) or Options, Problems
end

return Settings
