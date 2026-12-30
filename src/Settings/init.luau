local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Settings = {}

function Settings.WithEverything(Options: Types.Options): Types.Options
    return {
        All = true,
        Only = Options.Only,
        Skip = Options.Skip,
        Extra = Options.Extra,
        Debug = Options.Debug,
        Crash = true,
        Prompt = true,
        Teleport = true,
        Seed = Options.Seed,
        Save = Options.Save,
        Window = Options.Window,
    }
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
        All = Read("All", false),
        Only = Read("Only", {}),
        Skip = Read("Skip", {}),
        Extra = Read("Extra", {}),
        Debug = Read("Debug", false),
        Crash = Read("Crash", false),
        Prompt = Read("Prompt", false),
        Teleport = Read("Teleport", false),
        Seed = Read("Seed", 0),
        Save = Read("Save", true),
        Window = Read("Window", true),
    }

    if Options.All then
        Options = Settings.WithEverything(Options)
    end

    for Key: unknown in next, Given do
        if not Known[Key] then
            table.insert(Problems, `there is no setting with the name {Values.Describe(Key)}`)
        end
    end

    return Options, Problems
end

return Settings
