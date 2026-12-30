local Types = require("@finalUNC/Types")

local Causes = {}

function Causes.Find(Records: { Types.Record }): ()
    for _, v: Types.Record in Records do
        local Uses: { [string]: boolean }, Names: { string } = {}, {}

        for _, Case: Types.CaseResult in v.Cases do
            for Name: string in Case.State == "Failed" and Case.Uses or {} do
                Uses[Name] = true
            end
        end

        for _, Other: Types.Record in Records do
            if Uses[Other.Name] and Other.Name ~= v.Name and Other.Status == "Broken" then
                table.insert(Names, Other.Name)
            end
        end

        v.Causes = #Names > 0 and Names or nil
    end
end

function Causes.Describe(Record: Types.Record): string?
    local Names: { string }? = Record.Causes

    if not Names then
        return nil
    end

    return `{table.concat(Names, ", ")}. The failed checks use {#Names == 1 and "it, and it is" or "them, and they are"} broken too`
end

return Causes
