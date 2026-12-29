--!strict
local function Make<Object>(New: Object & Instance, Parent: Instance?, Properties: {[string]: any}): Object
    if New:IsA("GuiObject") then
        New.BorderSizePixel = 0
    end

    for Name: string, Value: any in Properties do
        (New :: any)[Name] = Value
    end

    New.Parent = Parent

    return New
end

return Make