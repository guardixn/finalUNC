local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

export type Kind = "boolean" | "number" | "string"

export type Flag = {
    Name: string,
    Full: string,
    Value: string,
}

type GetFlag = ExecutorTypes.Of<"getfflag">
type SetFlag = ExecutorTypes.Of<"setfflag">

local FastFlags = {}

local Changeable: { [Kind]: { string } } = {
    boolean = {
        "FFlagHandleAltEnterFullscreenManually",
        "FFlagDebugGraphicsPreferD3D11",
        "FFlagDebugGraphicsPreferVulkan",
        "FFlagDebugGraphicsPreferOpenGL",
    },
    number = { "FIntFRMMaxGrassDistance", "FIntFRMMinGrassDistance", "FIntGrassMovementReducedMotionFactor" },
    string = { "FStringDebugGraphicsPreferredGPUName" },
}

local Known: { [Kind]: string } = {
    boolean = [[
        FFlagHandleAltEnterFullscreenManually FFlagDebugGraphicsPreferD3D11 FFlagDebugGraphicsPreferVulkan
        FFlagDebugGraphicsPreferOpenGL FFlagDebugGraphicsPreferMetal FFlagDebugGraphicsDisableDirect3D11
        FFlagDebugSkyGray FFlagDebugDisplayFPS FFlagDebugCheckRenderThreading FFlagDebugCodegenOptSize
        FFlagUserCameraToggle FFlagUserFixGamepadSensitivity FFlagUserRaycastUpdateAPI FFlagUserShowGuiHideToggles
    ]],
    number = [[
        FIntFRMMaxGrassDistance FIntFRMMinGrassDistance FIntGrassMovementReducedMotionFactor FIntCameraFarZPlane
        FIntCameraMaxZoomDistance FIntDebugForceMSAASamples FIntDefaultMeshCacheSizeMB FIntFMODSoundChannels
        FIntIndexBufferAlignment FIntLongPressThresholdMs FIntRobloxGuiBlurIntensity FIntTerrainArraySliceSize
    ]],
    string = [[
        FStringDebugGraphicsPreferredGPUName FStringDebugShowFlagState FStringDRSConfigString
        FStringErrorUploadToBacktraceBaseUrl FStringGameLaunchLinkURL FStringLuaOTATag FStringPrivateServerLinkURL
        FStringTerrainColorTable FStringTerrainMaterialTable2022 FStringTerrainMaterialTablePre2022
        FStringTextureFormatFilterString
    ]],
}

FastFlags.Changeable = Changeable

function FastFlags.ShortName(Full: string): string
    return string.match(Full, "^D?F%u%l+(.+)$") or Full
end

local function HasKind(Game: DataModel, Name: string, Kind: Kind): boolean
    if Kind == "boolean" then
        return (pcall(Game.GetFastFlag, Game, Name))
    elseif Kind == "number" then
        return (pcall(Game.GetFastInt, Game, Name))
    end

    return (pcall(Game.GetFastString, Game, Name))
end

function FastFlags.Choose(Test: Types.TestBase, Kind: Kind, Count: number): { string }
    local Game: DataModel, Names: { string } = Witness.Game(Test).game, {}

    for v: string in string.gmatch(Known[Kind], "%S+") do
        table.insert(Names, v)
    end

    local Chosen = Identity.Elevated(Test, function(): { string }
        local Found: { string } = {}

        for _, v: string in Values.Shuffle(Names) do
            if #Found < Count and HasKind(Game, FastFlags.ShortName(v), Kind) then
                table.insert(Found, v)
            end
        end

        return Found
    end)

    if #Chosen < Count then
        Test:Skip(
            "this thread cannot call game:GetFastFlag, GetFastInt and GetFastString, so Roblox does not confirm the type of a flag"
        )
    end

    return Chosen
end

local function ToText(Kind: Kind, Value: unknown): string?
    if Kind == "string" then
        return type(Value) == "string" and Value or nil
    end

    local Text: string = string.lower(tostring(Value))

    if Kind == "boolean" then
        return (Text == "true" or Text == "false") and Text or nil
    end

    return tonumber(Text) and Text or nil
end

function FastFlags.Read(GetFlag: GetFlag, Kind: Kind, Name: string): string?
    local Success: boolean, Value: unknown = pcall(GetFlag, Name)

    return Success and ToText(Kind, Value) or nil
end

local function NeedsFullName(GetFlag: GetFlag): boolean
    local Flag: Flag? = FastFlags.Find(GetFlag, "boolean", Changeable.boolean)

    return Flag ~= nil and Flag.Name == Flag.Full
end

function FastFlags.Find(GetFlag: GetFlag, Kind: Kind, Names: { string }): Flag?
    local OnlyFull: boolean = Kind == "string" and NeedsFullName(GetFlag)

    for _, Full: string in Names do
        for _, Name: string in (OnlyFull and { Full } or { FastFlags.ShortName(Full), Full }) do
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

function FastFlags.ReadFromEngine(Test: Types.TestBase, Full: string): string
    local Game: Witness.Globals = Witness.Game(Test)
    local Value: unknown = Identity.Elevated(Test, function(): unknown
        local Success: boolean, Result: unknown = pcall(function(): unknown
            return Game.settings():GetFVariable(FastFlags.ShortName(Full))
        end)

        return Success and Result or nil
    end)

    if type(Value) ~= "string" then
        return Test:Skip("this thread cannot read settings():GetFVariable, so only the executor says what the value is")
    end

    return string.lower(Value)
end

function FastFlags.NeedEngine(Test: Types.TestBase): ()
    FastFlags.ReadFromEngine(Test, Changeable.number[1])
end

local function ToNative(Kind: Kind, Text: string): string | number | boolean
    if Kind == "boolean" then
        return Text == "true"
    elseif Kind == "number" then
        return tonumber(Text) or 0
    end

    return Text
end

function FastFlags.Write(SetFlag: SetFlag, Kind: Kind, Name: string, Text: string): string?
    local Refusal: string? = nil

    for _, Value: string | number | boolean in { Text, ToNative(Kind, Text) } do
        local Success: boolean, Result: unknown = pcall(SetFlag, Name, Value)

        if Success and Result ~= false then
            return nil
        end

        Refusal = Refusal or Success and "false" or "an error"
    end

    return Refusal
end

return FastFlags
