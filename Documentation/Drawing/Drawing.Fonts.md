# Drawing.Fonts

A table with the numbers of the built-in fonts. Scripts put one of them into the `Font` property of a `Text`.

**Standard** | Drawing | Alias: `Drawing.Font`

## Syntax

```luau
Drawing.Fonts: {UI: number, System: number, Plex: number, Monospace: number}
```

## Parameters

This is a table, not a function.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `UI` | `number` | 0 |
| `System` | `number` | 1 |
| `Plex` | `number` | 2 |
| `Monospace` | `number` | 3 |

## Behavior

- The four numbers are the same in every executor, so many scripts write `Font = 2` without this table.
- The look of each font differs between executors. Only the numbers are fixed, and `Monospace` gives each letter the same width.
- More fonts are allowed. Lynx adds `Montserrat` with the number 4.
- Do not write to the table.

## Errors

A read of the table raises no error. A number that belongs to no font is not defined for `Text.Font`.

## Example

```luau
for Name, Number in Drawing.Fonts do
    local Label = Drawing.new("Text")

    Label.Font = Number
    Label.Size = 24
    Label.Text = Name
    Label.Position = Vector2.new(100, 100 + Number * 30)
    Label.Visible = true
    task.delay(3, Label.Destroy, Label)
end

print(Drawing.Fonts.Monospace) --> 3
```

## Notes for executor developers

1. Load four font files before the first frame, in the order `UI`, `System`, `Plex`, `Monospace`.
2. Put the numbers 0 to 3 into the table and freeze it with `table.freeze`.
3. Store the number that `Font` receives without a change, so a script can read it back.

Common mistakes:

- The list starts at 1. Scripts with fixed numbers then get the next font.
- A font file is missing, and its number measures a width of 0.
- One file is used for all four numbers, so a table in `Monospace` does not line up.

> [!NOTE]
> A script cannot see a drawing. So these checks count only with `Prompt = true`, after you read a number on the screen, see [Drawing.new](Drawing.new.md).

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| has the four font numbers | Core | UI is 0, System is 1, Plex is 2 and Monospace is 3 | Set the four fields to 0, 1, 2 and 3. Scripts write these numbers directly, so a list that starts at 1 gives them the wrong font |
| a Text accepts each font | Core | Font of a Text gives back each of the four numbers after it was written | Let the Font setter accept 0 to 3 and store the number. A setter that limits the value to the fonts that did load gives back 0 |
| Monospace gives each letter the same width | Strict | WWWWWWWW and iiiiiiii have the same width in TextBounds with font 3 | Load a font such as Consolas or JetBrains Mono as number 3. Scripts use it for tables, and with another font the columns do not line up |
| each font can draw a Text | Strict | a Text with each of the four fonts has a width above 0 in TextBounds | Load a font file for each of the four numbers before the first frame. A number without a loaded font measures 0 and draws nothing |
| you can see the shapes | Core | you read a number that the seven types of Drawing.new form. No destroyed shape, no hidden shape and no shape with a lower ZIndex covers it | Draw each object of the list in each frame, in the order of ZIndex, and skip it when Visible is false. Destroy must take the object out of this list |
<!-- checks:end -->

## See also

- [Drawing.new](Drawing.new.md): the `Text` type
- [DrawFont.Register](DrawFont.Register.md): loads a font of your own
