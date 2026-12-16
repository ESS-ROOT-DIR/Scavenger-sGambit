extends RefCounted
## Hub/title panel readability as pure data. Micheal asked buttons
## slightly more opaque/readable without obscuring artwork,
## especially the second hub panel.
##
## Shipped today (pinned read-only): title buttons, hub head
## panel, hub buttons all Color(0.05,0.03,0.12,0.82), gold border
## alpha 0.9. No reduced-transparency setting exists in
## settings_state.gd (only reduced_motion); flagged, helper
## accepts the flag so wiring is one field later.
##
## Call sites for schema (no rendering edits here):
## title.gd button StyleBoxFlat, hub.gd head panel pst,
## hub.gd button st. Replace hardcoded bg_color with
## PanelReadability.panel_color(kind, reduced_transparency)
## and font color with text_color(kind).

const SHIPPED_ALPHA := 0.82
const PANEL_RGB := Color(0.05, 0.03, 0.12)
const BORDER := Color(0.85, 0.65, 0.2, 0.9)
const CONTRAST_FLOOR := 7.0 ## WCAG AAA body text
const WORST_ARTWORK := Color(1, 1, 1) ## brightest art behind panel

## Slightly more opaque than shipped 0.82; secondary hub panel
## (button stack over busy art) most opaque. Artwork still shows
## through every tier: alpha stays under 0.96.
const PANELS := {
	"title": {"panel_alpha": 0.88, "button_alpha": 0.88,
		"text": Color(1, 1, 1)},
	"hub_primary": {"panel_alpha": 0.88, "button_alpha": 0.88,
		"text": Color(1, 1, 1)},
	"hub_secondary": {"panel_alpha": 0.94, "button_alpha": 0.94,
		"text": Color(1, 1, 1)},
}
const REDUCED_ALPHA := 0.98

static func alpha_for(kind: String, reduced_transparency: bool = false) -> float:
	if reduced_transparency:
		return REDUCED_ALPHA
	return float(PANELS.get(kind, PANELS["title"])["panel_alpha"])

static func panel_color(kind: String,
		reduced_transparency: bool = false) -> Color:
	var c := PANEL_RGB
	c.a = alpha_for(kind, reduced_transparency)
	return c

static func text_color(kind: String) -> Color:
	return PANELS.get(kind, PANELS["title"])["text"]

## WCAG relative luminance + contrast ratio.
static func luminance(c: Color) -> float:
	var f := func(v: float) -> float:
		return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)

static func contrast(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

## Panel color composited over artwork color.
static func composite(panel: Color, artwork: Color) -> Color:
	return Color(
		panel.r * panel.a + artwork.r * (1.0 - panel.a),
		panel.g * panel.a + artwork.g * (1.0 - panel.a),
		panel.b * panel.a + artwork.b * (1.0 - panel.a))

## Worst-case text contrast: brightest possible artwork behind.
static func worst_contrast(kind: String,
		reduced_transparency: bool = false) -> float:
	return contrast(text_color(kind),
		composite(panel_color(kind, reduced_transparency), WORST_ARTWORK))

static func passes(kind: String, reduced_transparency: bool = false) -> bool:
	return worst_contrast(kind, reduced_transparency) >= CONTRAST_FLOOR
