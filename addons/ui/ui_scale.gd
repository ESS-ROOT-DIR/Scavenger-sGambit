extends "res://addons/ui_scale/ui_scale.gd"
## Compatibility shim: the rule moved to the ui_scale leaf addon
## (gap closure row 5) so addons outside ui stop coupling to the
## whole ui folder for one function. New code preloads
## res://addons/ui_scale/ui_scale.gd; UiScale.factor is unchanged.
