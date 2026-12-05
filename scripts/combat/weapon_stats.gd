class_name WeaponStats
extends Resource
## Data for one weapon. Every number the firing code uses comes from here.

@export var display_name := "Vanguard 556"
@export var damage := 30.0
## Seconds between shots.
@export var fire_interval := 0.1
@export var magazine_size := 30
## Seconds a full reload takes.
@export var reload_time := 2.2
## Cone half angle of hip fire spread, in degrees.
@export var spread_degrees := 2.0
## Maximum hit distance, in metres.
@export var max_range := 80.0
@export var head_multiplier := 2.0
@export var body_multiplier := 1.0
@export var limb_multiplier := 0.75
