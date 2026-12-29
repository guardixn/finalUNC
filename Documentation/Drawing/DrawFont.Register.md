# DrawFont.Register

Loads a font from the bytes of a font file. A script uses it to draw text in its own font, or to measure a text before it draws it.

**Extended** | Drawing

## Syntax

```luau
DrawFont.Register(Data: string, Options: {PixelSize: number, Glyphs: {{number}}?}): DrawFont?
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | The bytes of a TrueType file, for example from `readfile` |
| `Options.PixelSize` | `number` | The size at which the letters are rendered |
| `Options.Glyphs` | `{{number}}?` | Lists of Unicode code points to load. Without it, the executor chooses. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Font` | `DrawFont?` | The font, or nil if the data is not a font. Its method `GetTextBounds(Size: number, Text: string): Vector2` measures a text. |

## Behavior

- The call can wait some frames, because the executor rebuilds its font atlas.
- The font works in `Text.Font` and in the text functions of `DrawingImmediate`.
- `GetTextBounds` takes the size of the text. It can differ from `PixelSize`, which is only the quality of the letters.
- A font cannot be unloaded, so register each file one time.
- Some executors measure exactly, others estimate from the number of letters.

## Errors

| When | What happens |
| --- | --- |
| `Data` is not a font file | No error. The result is nil. |
| `Options.PixelSize` is missing | An error |

## Example

```luau
local Font = DrawFont.Register(readfile("MyFont.ttf"), {PixelSize = 24})

if not Font then
    error("MyFont.ttf is not a font")
end

local Label = Drawing.new("Text")

Label.Font = Font
Label.Size = 24
Label.Text = "My own font"
Label.Visible = true

print(Font:GetTextBounds(24, "My own font")) --> the width and height in pixels
```

## Notes for executor developers

1. Read `Data` with its length. A TrueType file starts with the bytes 0, 1, 0, 0.
2. Check the table directory of the file and return nil when it is wrong. `AddFontFromMemoryTTF` of ImGui can end the process with an assert.
3. Give ImGui a copy of the bytes, or set `FontDataOwnedByAtlas` to `false`. If not, ImGui frees memory that belongs to Luau.
4. Turn `Glyphs` into glyph ranges. Yield the thread, rebuild the atlas between two frames, then resume the thread with the font.

Common mistakes:

- `Text.Font` accepts only numbers.
- The font is collected while a `Text` still uses it. Keep a reference.

> [!NOTE]
> The checks use a font of 628 bytes that is part of finalUNC. Its letter A is a white box, so no file is needed. With `Prompt = true`, you count the boxes on the screen, which proves that the text has this font. Without an answer, the result counts only if `DrawFont.Register` is a C function.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| makes a font from valid data | Core | a small TrueType font gives a font object | Pass the bytes and their length to the font loader. A font file contains zero bytes, so luaL_checkstring without the length cuts it |
| gives nil for data that is not a font | Core | plain text gives nil and raises no error | Check the table directory of the file before you add it. ImGui can stop the process with an assert when the font data is invalid |
| GetTextBounds measures text | Core | GetTextBounds gives a Vector2, and 20 letters are wider than one letter | Add the advance width of each glyph, scaled by Size / PixelSize, and return the sum as X |
| GetTextBounds follows the size | Strict | the same letters are wider and higher at size 36 than at size 18 | Multiply the measured width and height by Size / PixelSize. The first argument is the size of the text, not the PixelSize of the font |
| takes a list of glyphs | Strict | Options.Glyphs with the code point of A gives a font that measures the letter A | Read Glyphs as a list of lists of code points. Turn them into the glyph ranges of your font loader, which end with a 0 |
| a missing PixelSize raises an error | Strict | an options table without PixelSize raises an error | Read PixelSize with lua_getfield and luaL_checknumber before you start to load. A size of 0 gives an empty font atlas |
| a Text accepts the font | Strict | a Text takes the font object in Font, and TextBounds then has a width above 0 | Let the Font setter accept a number and a DrawFont. Keep a reference to the font while a Text uses it |
| you can see the letters of the font | Core | you count the boxes on the screen, because the letter A of this font is a white box | Render the glyphs of the file into the font atlas and upload the new atlas texture. With the old texture, the text is invisible or has the letters of another font |
<!-- checks:end -->

## See also

- [Drawing.Fonts](Drawing.Fonts.md): the built-in fonts
- [Drawing.new](Drawing.new.md): the `Text` type
- [DrawingImmediate.GetPaint](DrawingImmediate.GetPaint.md): text for one frame
