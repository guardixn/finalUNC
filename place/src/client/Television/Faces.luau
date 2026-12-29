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
    Whole: boolean?,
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
        Whole = true,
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
    },
    Hoot = {
        Model = "Hoot",
        Neck = Vector3.new(0, 0.1, 0),
        Eyes = {Vector3.new(0.64, 1.13, -0.86), Vector3.new(-0.66, 1.13, -0.86)},
        EyeSize = Vector3.new(0.98, 1, 0.2),
        Mouth = Vector3.new(0, 0.6, -1.36),
        MouthSize = Vector3.new(0.5, 0.3, 0.5),
        Slope = 0.1,
        Skin = Color3.fromRGB(150, 104, 74),
        Beak = Color3.fromRGB(226, 148, 44)
    },
    Byte = {
        Model = "Byte",
        Neck = Vector3.new(0, -0.5, 0),
        Eyes = {Vector3.new(0.67, 0.64, -1.2), Vector3.new(-0.64, 0.64, -1.2)},
        EyeSize = Vector3.new(0.8, 0.8, 0.2),
        Mouth = Vector3.new(0, 0.02, -0.95),
        MouthSize = Vector3.new(0.6, 0.34, 0.14),
        Slope = 0.1,
        Skin = Color3.fromRGB(196, 190, 190)
    },
    Crumb = {
        Model = "Crumb",
        Neck = Vector3.new(0, 0.2, 0),
        Eyes = {Vector3.new(0.38, 0.9, -0.785), Vector3.new(-0.37, 0.9, -0.785)},
        EyeSize = Vector3.new(0.46, 0.4, 0.1),
        Mouth = Vector3.new(0, 0.46, -0.62),
        MouthSize = Vector3.new(0.62, 0.34, 0.16),
        Slope = 0.08,
        Skin = Color3.fromRGB(196, 126, 64),
        Whole = true
    },
    Dash = {
        Model = "Dash",
        Neck = Vector3.new(0, -0.5, 0),
        Eyes = {Vector3.new(0.72, 0.58, -1.28), Vector3.new(-0.72, 0.58, -1.28)},
        EyeSize = Vector3.new(0.42, 0.44, 0.12),
        Mouth = Vector3.new(0, -0.06, -1.34),
        MouthSize = Vector3.new(0.42, 0.3, 0.2),
        Slope = 0.6,
        Skin = Color3.fromRGB(44, 42, 48)
    },
    Nibble = {
        Model = "Nibble",
        Neck = Vector3.new(0, -0.4, 0),
        Eyes = {Vector3.new(0.4, 0.51, -1.068), Vector3.new(-0.355, 0.51, -1.075)},
        EyeSize = Vector3.new(0.36, 0.48, 0.12),
        Mouth = Vector3.new(0, -0.05, -1.07),
        MouthSize = Vector3.new(0.36, 0.26, 0.18),
        Slope = 0.5,
        Skin = Color3.fromRGB(104, 102, 108)
    },
    Shell = {
        Model = "Shell",
        Neck = Vector3.new(0, -0.1, -0.4),
        Eyes = {Vector3.new(0.43, 0.45, -1.56), Vector3.new(-0.44, 0.45, -1.56)},
        EyeSize = Vector3.new(0.56, 0.34, 0.14),
        Mouth = Vector3.new(0.02, 0.22, -1.74),
        MouthSize = Vector3.new(0.36, 0.24, 0.18),
        Slope = -0.2,
        Skin = Color3.fromRGB(214, 184, 150)
    },
    Thimble = {
        Model = "Thimble",
        Neck = Vector3.new(0, -0.3, 0),
        Eyes = {Vector3.new(0.41, 0.79, -1.29), Vector3.new(-0.4, 0.79, -1.29)},
        EyeSize = Vector3.new(0.42, 0.52, 0.14),
        Mouth = Vector3.new(0, 0.13, -1.47),
        MouthSize = Vector3.new(0.5, 0.34, 0.2),
        Slope = 0.5,
        Skin = Color3.fromRGB(232, 156, 120)
    },
    Yeti = {
        Model = "Yeti",
        Neck = Vector3.new(0, -1.8, 0),
        Eyes = {Vector3.new(0.27, 0.89, -0.785), Vector3.new(-0.28, 0.89, -0.783)},
        EyeSize = Vector3.new(0.3, 0.26, 0.12),
        Mouth = Vector3.new(0, 0.42, -0.7),
        MouthSize = Vector3.new(0.6, 0.36, 0.2),
        Slope = 0.2,
        Skin = Color3.fromRGB(92, 160, 214),
        Whole = true
    },
    Goose = {
        Model = "Goose",
        Neck = Vector3.new(0, -1.7, 0),
        Eyes = {Vector3.new(0.25, 1.08, -1), Vector3.new(-0.27, 1.08, -1)},
        EyeSize = Vector3.new(0.26, 0.28, 0.12),
        Mouth = Vector3.new(0, 0.74, -1.2),
        MouthSize = Vector3.new(0.34, 0.2, 0.4),
        Slope = 0.3,
        Skin = Color3.fromRGB(228, 224, 220),
        Whole = true,
        Beak = Color3.fromRGB(214, 112, 38)
    },
    Turbo = {
        Model = "Snail",
        Neck = Vector3.new(0, -1.2, 0),
        Eyes = {Vector3.new(0.46, 0.14, -1.9), Vector3.new(-0.47, 0.14, -1.9)},
        EyeSize = Vector3.new(0.5, 0.42, 0.12),
        Mouth = Vector3.new(0, -0.47, -1.96),
        MouthSize = Vector3.new(0.4, 0.26, 0.16),
        Slope = 0.1,
        Skin = Color3.fromRGB(92, 112, 190),
        Whole = true
    },
    Whiskerton = {
        Model = "Cat",
        Neck = Vector3.new(0, -1.7, 0),
        Eyes = {Vector3.new(0.3, 0.83, -0.96), Vector3.new(-0.47, 0.83, -0.96)},
        EyeSize = Vector3.new(0.38, 0.32, 0.12),
        Mouth = Vector3.new(-0.09, 0.5, -1.02),
        MouthSize = Vector3.new(0.32, 0.22, 0.16),
        Slope = 0.1,
        Skin = Color3.fromRGB(140, 134, 140),
        Whole = true
    },
    Hazel = {
        Model = "Squirrel",
        Neck = Vector3.new(0, -1.7, 0),
        Eyes = {Vector3.new(0.43, 0.79, -1.22), Vector3.new(-0.47, 0.79, -1.22)},
        EyeSize = Vector3.new(0.44, 0.36, 0.14),
        Mouth = Vector3.new(0, 0.3, -1.36),
        MouthSize = Vector3.new(0.36, 0.26, 0.18),
        Slope = 0.6,
        Skin = Color3.fromRGB(214, 92, 66),
        Whole = true
    },
    Comet = {
        Model = "Reindeer",
        Neck = Vector3.new(0, -1.7, 0),
        Eyes = {Vector3.new(0.53, 0.44, -1.29), Vector3.new(-0.53, 0.44, -1.29)},
        EyeSize = Vector3.new(0.5, 0.5, 0.12),
        Mouth = Vector3.new(0, -0.04, -1.54),
        MouthSize = Vector3.new(0.36, 0.26, 0.18),
        Slope = 0.5,
        Skin = Color3.fromRGB(176, 120, 82),
        Whole = true
    },
    Moose = {
        Model = "Moose",
        Neck = Vector3.new(0, -1.8, 0),
        Eyes = {Vector3.new(0.33, 0.73, -0.24), Vector3.new(-0.33, 0.73, -0.24)},
        EyeSize = Vector3.new(0.42, 0.24, 0.14),
        Mouth = Vector3.new(0, 0.1, -0.7),
        MouthSize = Vector3.new(0.34, 0.24, 0.2),
        Slope = 0.8,
        Skin = Color3.fromRGB(176, 100, 74),
        Whole = true
    },
    Baker = {
        Model = "Robot",
        Neck = Vector3.new(0, -1.6, 0),
        Eyes = {Vector3.new(0.37, 0.05, -0.57), Vector3.new(-0.37, 0.05, -0.57)},
        EyeSize = Vector3.new(0.34, 0.36, 0.12),
        Mouth = Vector3.new(0, -0.22, -0.48),
        MouthSize = Vector3.new(0.4, 0.16, 0.1),
        Slope = 0.2,
        Skin = Color3.fromRGB(40, 42, 66),
        Whole = true
    }
}

return Faces