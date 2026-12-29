script:GetAttributeChangedSignal("Input"):Connect(function()
    script:SetAttribute("Output", script:GetAttribute("Input"))
end)
script:SetAttribute("Ran", true)