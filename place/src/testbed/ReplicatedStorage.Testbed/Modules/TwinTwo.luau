local Twin: {[string]: any} = {
    Value = 1200
}

function Twin.Double(): number
    return Twin.Value * 2
end

return Twin