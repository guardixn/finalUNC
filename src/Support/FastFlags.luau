local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

local FastFlags = {}

FastFlags.Names = {
    boolean = {
        "FFlagHandleAltEnterFullscreenManually",
        "FFlagDebugGraphicsPreferD3D11",
        "FFlagDebugGraphicsPreferVulkan",
        "FFlagDebugGraphicsPreferOpenGL",
    },
    number = { "FIntFRMMaxGrassDistance", "FIntFRMMinGrassDistance", "FIntGrassMovementReducedMotionFactor" },
    string = { "FStringDebugGraphicsPreferredGPUName" },
}

function FastFlags.ShortName(Full: string): string
    return string.match(Full, "^D?F%u%l+(.+)$") or Full
end

function FastFlags.Read(GetFlag: any, Kind: string, Name: string): string?
    local Success: boolean, Value: any = pcall(GetFlag, Name)

    if not Success or Value == nil then
        return nil
    end

    if Kind == "string" then
        return type(Value) == "string" and Value or nil
    end

    local Text: string = string.lower(tostring(Value))
    local IsBoolean: boolean = Text == "true" or Text == "false"

    if Kind == "boolean" and IsBoolean or Kind == "number" and tonumber(Text) then
        return Text
    end

    return nil
end

function FastFlags.Find(GetFlag: any, Kind: string, Only: string?): any
    local NeedsFullName: boolean = false

    if Kind == "string" then
        local Known = FastFlags.Find(GetFlag, "boolean")

        NeedsFullName = Known ~= nil and Known.Name == Known.Full
    end

    for _, Full: string in (Only and { Only } or FastFlags.Names[Kind]) do
        for _, Name: string in (NeedsFullName and { Full } or { FastFlags.ShortName(Full), Full }) do
            local Value: string? = FastFlags.Read(GetFlag, Kind, Name)

            if Value then
                return {
                    Name = Name,
                    Full = Full,
                    Value = Value,
                }
            end
        end
    end

    return nil
end

function FastFlags.ReadFromEngine(Test: Types.Test, Full: string): string
    local Game = Witness.Game(Test)
    local Success: boolean, Value: any = pcall(function()
        return Game.settings():GetFVariable(FastFlags.ShortName(Full))
    end)

    if not Success or type(Value) ~= "string" then
        Test:Skip("this thread cannot read settings():GetFVariable, so only the executor says what the value is")
    end

    return string.lower(Value)
end

local function ToNative(Kind: string, Text: string): any
    if Kind == "boolean" then
        return Text == "true"
    elseif Kind == "number" then
        return tonumber(Text)
    end

    return Text
end

function FastFlags.Write(SetFlag: any, Kind: string, Name: string, Text: string): string?
    local Refusal: string?

    for _, Value: any in { Text, ToNative(Kind, Text) } do
        local Success: boolean, Result: any = pcall(SetFlag, Name, Value)

        if Success and Result ~= false then
            return nil
        end

        Refusal = Refusal or Success and "false" or "an error"
    end

    return Refusal
end

return FastFlags
