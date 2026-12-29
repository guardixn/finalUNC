--!strict
export type Face = {
    Model: string,
    Neck: Vector3,
    Eyes: {Vector3},
    EyeSize: Vector3,
    Mouth: Vector3,
    MouthSize: Vector3,
    Slope: number,
    Skin: Color3,
    Beak: Color3?
}

local Faces: {[string]: Face} = {
    Juniper = {
        Model = "Elf",
        Neck = Vector3.new(0, 0.1, 0.1),
        Eyes = {Vector3.new(-0.42, 0.838, -1.331), Vector3.new(0.419, 0.831, -1.333)},
        EyeSize = Vector3.new(0.34, 0.42, 0.1),
        Mouth = Vector3.new(0.006, 0.4, -1.21),
        MouthSize = Vector3.new(0.34, 0.27, 0.2),
        Slope = 0.6,
        Skin = Color3.fromRGB(240, 156, 134)
    },
    Magnus = {
        Model = "Bear",
        Neck = Vector3.new(0, 0.5, 0.1),
        Eyes = {Vector3.new(-0.624, 2.005, -1.3), Vector3.new(0.643, 2.004, -1.307)},
        EyeSize = Vector3.new(0.32, 0.4, 0.12),
        Mouth = Vector3.new(0.006, 1.24, -1.755),
        MouthSize = Vector3.new(0.5, 0.36, 0.26),
        Slope = 0.62,
        Skin = Color3.fromRGB(236, 230, 226)
    },
    Pip = {
        Model = "Penguin",
        Neck = Vector3.new(0, -2.2, 0),
        Eyes = {Vector3.new(-0.763, 0.665, -1.64), Vector3.new(0.801, 0.665, -1.644)},
        EyeSize = Vector3.new(0.52, 0.56, 0.12),
        Mouth = Vector3.new(-0.006, 0.15, -1.78),
        MouthSize = Vector3.new(0.6, 0.3, 0.44),
        Slope = 0.1,
        Skin = Color3.fromRGB(240, 232, 230),
        Beak = Color3.fromRGB(222, 84, 34)
    },
    Carl = {
        Model = "Snowman",
        Neck = Vector3.new(-0.2, 0.1, -0.1),
        Eyes = {Vector3.new(-0.489, 0.989, -0.797), Vector3.new(0.179, 1.038, -0.76)},
        EyeSize = Vector3.new(0.4, 0.4, 0.14),
        Mouth = Vector3.new(-0.116, 0.62, -0.86),
        MouthSize = Vector3.new(0.4, 0.28, 0.2),
        Slope = 0.15,
        Skin = Color3.fromRGB(238, 238, 244)
    }
}

return Faces