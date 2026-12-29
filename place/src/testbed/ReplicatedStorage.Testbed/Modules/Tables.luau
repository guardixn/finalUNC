local Class: {[string]: any} = {}

Class.__index = Class

function Class.GetName(Object: any): string
    return Object.Name
end

function Class.__tostring(Object: any): string
    return `Testbed {Object.Name}`
end

return {
    Object = setmetatable({
        Name = "lantern"
    }, Class),
    Class = Class,
    Frozen = table.freeze({
        Name = "icicle"
    }),
    Locked = setmetatable({}, {
        __index = {
            Name = "chest"
        },
        __metatable = "locked"
    })
}