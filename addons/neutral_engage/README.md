# Neutral engage

One-line install: preload `neutral_engage.gd`, call
`hunts_player(disposition, roll, provoked_until, now)`
where foe policy decides if a rival hunts the player.
Roll once per neutral per act; stamp
`provoked_until(now)` on any player hit attempt.

Neutral rivals engage the player half as often as
enemies (per-act roll, 0.5) and defend at full when
the player attacks them (10s linger after the last
hit attempt, shaping). Friendly never engages.
Remove the preload and call to uninstall.
