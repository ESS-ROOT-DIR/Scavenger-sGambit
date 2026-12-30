# talk_bubble

Speech bubbles for nearby non-fighting characters:
runic and unintelligible, with noticeable ? and !
and mood emoji (surprise, confusion, laugh). No
floating words; nothing inside is readable.

- `TalkBubbleToolkit.build(host, height = 2.55)`:
  one hidden billboard bubble above the head.
- `roll_content(rng)` returns `{kind, text}`; kinds
  runic/question/exclaim/surprise/confusion/laugh,
  weighted so runic talk dominates.
- `show_content(bubble, content, now)` pops it in;
  `tick(bubble, now)` per frame holds then fades it
  out over `LIFE_SEC`. Caller clock seconds.
- Shape texture is drawn in code and cached; emoji
  keep their colors, runes/symbols render dark.

Install: copy the folder, one preload line.
Tested by `tests/test_talk_bubble.gd`.

Junk is inert, never a script error: null rng reads
a shipped runic line, null/freed host builds null,
junk height reads shipped/clamps, junk or empty
text never shows, text trims and caps, junk clock
or shown meta hides instead of sticking visible.

Round 141: talk bubble junk values are inert
(Variant entry points, bool/string is not a
height or a clock, content keys normalize,
StringName text lands, junk content hides).

Round 180: talk junk second pass is inert
(string/container height, host, content,
text, clock, and shown meta land, exact
text key first, junk clock still hides).
