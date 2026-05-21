extends Node2D

@onready var player = $PLAYER
@onready var spawn_start = $Spawn_Start
@onready var spawn_stairs = $Spawn_Stairs

func _ready():

	if Global.spawn_point == "stairs":
		player.position = spawn_stairs.position
	else:
		player.position = spawn_start.position

	Global.spawn_point = "start"
