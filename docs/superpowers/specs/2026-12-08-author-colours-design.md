# Colour to separate areas: the Author area

## Why

The owner uses colour to compartmentalise things. In the Author area every column and box
looks the same: three columns on one background with faint lines between them, and an editor
that is one long run of fields.

## Goals

- Areas that do different jobs look different at a glance.
- A written rule, so later screens follow it.

## Not in this change

- Learner screens (they can use the same pieces later).
- Dialogs, menus, new themes, or any change to what the Author area does.

Failure would be: text or fields harder to read, or a group colour that looks like a result
or a warning.

## Approaches

| Approach | Trade-off |
|---|---|
| A. Shades only | Calm, but groups still look alike |
| B. A colour stripe and heading for each group | Clear, fields stay easy to read |
| C. Each group's box fully tinted in its colour | Strongest separation, busier |

**The owner picked C**, having seen all three drawn.

## Design

**Columns** (no colour, only shade): banks, questions, editor and phone preview. Neighbouring
columns never share a shade; the banks column is the most shaded and the editor is the plain
background.

**Editor groups**, each a box with a heading, washed in its colour with a border in it:

| Group | Colour | Holds |
|---|---|---|
| Question and answers | violet | question, image, answers, keep answer order |
| Help for the learner | pink | hint, explanation |
| Source | coral | reference, regulation text, further learning |
| Filing | slate | difficulty, section, tags, labels, Mark checked |

The title, save status, problems and Save buttons stay outside the groups, so the red
problem box never sits on a tint. Fields inside a box have a solid fill.

**Other Author screens** (bank settings, mock test papers, question coverage, publishing
settings, publish): each separate block gets the same kind of box. Neighbouring boxes never
share a colour.

**Colours.** Green, red, amber and blue keep meaning right, wrong, flag and hint, so group
colours are violet, pink, coral and slate. They are the same hues in every theme, with a light
and a dark version, held in `AppPalette`. Washes and column shades are worked out from each
theme's own colours, and the text colours are adjusted where needed to stay readable.

**Shared piece.** One widget in `lib/core/widgets/` draws a group box (heading, colour,
content), so screens never mix their own tints.

## The rule (for `AGENTS.md`)

> Use colour and tone to separate things. Areas that do different jobs must differ in shade,
> and a group of related things sits in its own tinted box with a heading. Neighbouring boxes
> never share a colour. Colour is never the only clue. Green, red, amber and blue are kept for
> right, wrong, flag and hint.

## Tests

- In every theme, light and dark: text on each wash and shade is at least 4.5:1, and icons
  at least 3:1.
- The four group colours differ from each other and from the four status colours, and the
  column shades differ from each other.
- The editor has its four boxes in four colours, and the columns have different shades.

Tests can't judge whether a new screen needs separating; the written rule covers that.

## Left to the builder

Exact strengths of the washes and shades, the exact hues for light and dark, and where the
boxes fall on the other Author screens. If coral reads as a warning on screen, use a brown
instead.
