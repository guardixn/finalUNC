local Bytes = require("@finalUNC/Support/Files/Bytes")
local Types = require("@finalUNC/Types")

export type Vector = {
    Key: string,
    IV: string,
    Plain: string,
    Text: string,
}

type Cipher = (Data: string, Key: string, IV: string, Mode: string?) -> ...string

local Crypt = {}

local AllModes: { string } = { "CBC", "ECB", "CTR", "CFB", "OFB", "GCM" }

Crypt.Key = "YD3rEBXKcb4rc67whX13gR81LAc7YQjXLZgQowkU3/Q="
Crypt.IV = "AAECAwQFBgcICQoLDA0ODw=="
Crypt.Counter = "8PHy8/T19vf4+fr7/P3+/w=="
Crypt.Plain = Bytes.FromHex(table.concat({
    "6bc1bee22e409f96e93d7e117393172a",
    "ae2d8a571e03ac9c9eb76fac45af8e51",
    "30c81c46a35ce411e5fbc1191a0a52ef",
    "f69f2445df4f9b17ad2b417be66c3710",
}))
Crypt.First = string.sub(Crypt.Plain, 1, 16)
Crypt.NarrowCFB = "3B8ahSCmTbVfzIrFVIROiA=="

local function NewVector(IV: string, Text: string): Vector
    return {
        Key = Crypt.Key,
        IV = IV,
        Plain = Crypt.Plain,
        Text = Text,
    }
end

local Tagged: { Vector } = {
    {
        Key = "tSxQWjfXjtpd008gwiVA6htYljz45b+P+oX58kklBbQ=",
        IV = "UWwzkp31oyhP9GPX",
        Plain = "",
        Text = "vcGsiE0zJFeh0mZPFox28A==",
    },
    {
        Key = "gsTxLu7DstPRV7D5ktKSsjdHjSzswdXxYTibl/mZBXo=",
        IV = "e0CyD185cXeZDvLR",
        Plain = Bytes.FromHex("982a296ee1cd7086afad976945"),
        Text = "7I4FoEcda0OlnKUzXxE93q/GI3PKwvWVG7kWUkk=",
    },
    {
        Key = "Mb2t2WaYwgSqnOFEjqlK4ftKmgs8nXc7UbsYImZrjyI=",
        IV = "DRjgbHxyWsnjYuHO",
        Plain = Bytes.FromHex("2db5168e932556f8089a0622981d017d"),
        Text = "+kNiGJZh0WP81qVti/BAWtY2rBu+3VzD7nJ9wqtKlIk=",
    },
    {
        Key = "H97TLVmZ3kp24PgIIQiCOu9gQX4Yls9CGKL6kPYy7Io=",
        IV = "Hzr6RxHpR08y5wRi",
        Plain = Bytes.FromHex(table.concat({
            "06b2c75853df9aeb17befd33cea81c630b0fc53667ff45",
            "199c629c8e15dce41e530aa792f796b8138eeab2e86c7b7bee1d40b0",
        })),
        Text = "kfvQYd3Fp/zJUT/N/cnDp8XU1kzt9qnCSrinfDbu+/HF3AC8UBIblkVsjNi2/x+LPkgPMAltNA89XELYKm9HXe8j6w==",
    },
}

local Modes: { [string]: Vector } = {
    ECB = NewVector(
        Crypt.IV,
        "8+7RvbXSoDwGS1p+PbGB+FkcyxDUEO0m3FunSjE2KHC27SG5nKb0+fFT57G+r+0dIzBLejn58/8GfY2PniTsx0xF37OztITsNbBRLcjBxNY="
    ),
    CBC = NewVector(
        Crypt.IV,
        "9YxMBNbl8bp3nqv7X3v71pz8TpZ+24CNZ593e8ZwLH058jNpqdm6z6Uw4mMEIxRhsusF4sOb6fzabBkHjGqdGz9GF5bWsNay4MKnK02A5kQ="
    ),
    CFB = NewVector(
        Crypt.IV,
        "3H6Ev9p5Fkt+zYSGmF04YDn/7RQ7KLHIMhE8YzHlQHvfEBMkFeVLkqE+0KgmeuL5daOFdBq5zvggMWI9VbHkcQ=="
    ),
    OFB = NewVector(
        Crypt.IV,
        "3H6Ev9p5Fkt+zYSGmF04YE/r3GdA0gs6yI9q2CpPsI1xq0eghuhu7fOdHFu6l8QIASYUHWfze+hTj1qL50DkhA=="
    ),
    CTR = NewVector(
        Crypt.Counter,
        "YB7DE3dXiaW3p/UEu/PSKPRD48pNYrWayoTpkMrK9cUrCTDaoj3pTOhwF7othJiN38nFjbZ6raYTwt0IRXlBpg=="
    ),
    GCM = Tagged[3],
}

Crypt.Tagged, Crypt.Modes = Tagged, Modes

local function HasMode(Action: Cipher, Field: "Plain" | "Text", Mode: string): boolean
    local Vector: Vector = Modes[Mode]
    local Input: string = Field == "Plain" and Vector.Plain or Vector.Text
    local Success: boolean, Result: unknown = pcall(Action, Input, Vector.Key, Vector.IV, Mode)

    return Success and Result ~= nil
end

function Crypt.CheckModes(Test: Types.Test, Field: "Plain" | "Text"): ()
    local Refused: { string } = {}

    for _, Mode: string in AllModes do
        if not HasMode(Test.Target, Field, Mode) then
            table.insert(Refused, Mode)
        end
    end

    Test:Equal(table.concat(Refused, ", "), "", `the modes that {Test.TargetName} refuses`)
end

function Crypt.NeedMode(Test: Types.Test, Field: "Plain" | "Text", Mode: string): ()
    if not HasMode(Test.Target, Field, Mode) then
        Test:Skip(`{Test.TargetName} refuses the mode {Mode}. The check "accepts the six modes of UNC" counts this`)
    end
end

function Crypt.Spell(Algorithm: string, Action: (Name: string) -> unknown): string
    local Joined: string = string.gsub(Algorithm, "-", "_")

    for _, v: string in { Algorithm, string.upper(Algorithm), Joined, string.upper(Joined) } do
        local Success: boolean, Result: unknown = pcall(Action, v)

        if Success and type(Result) == "string" then
            return v
        end
    end

    return Algorithm
end

local function Run(
    Test: Types.TestBase,
    Name: string,
    Action: Cipher,
    Text: string,
    Key: string,
    IV: string,
    Mode: string?
): ...string
    if Mode then
        return Test:Runs(`{Name} in {Mode} mode`, Action, Text, Key, IV, Mode)
    end

    return Test:Runs(`{Name} without a mode`, Action, Text, Key, IV)
end

function Crypt.Decrypt(
    Test: Types.TestBase,
    Action: Cipher,
    Text: string,
    Key: string,
    IV: string,
    Mode: string?
): string
    return Test:Type((Run(Test, "crypt.decrypt", Action, Text, Key, IV, Mode)), "string", "the decrypted text")
end

function Crypt.Encrypt(
    Test: Types.TestBase,
    Action: Cipher,
    Text: string,
    Key: string,
    IV: string,
    Mode: string?
): (string, string)
    local Cipher: string, Used: string? = Run(Test, "crypt.encrypt", Action, Text, Key, IV, Mode)

    return Test:Type(Cipher, "string", "the ciphertext"), Used or IV
end

return Crypt
