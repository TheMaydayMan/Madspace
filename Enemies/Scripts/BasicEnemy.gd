extends TravellerCharacterBody3D

@export var hand: Hand ## The enemy's hand node.

@onready var nav_agent: NavigationAgent3D = get_node("NavigationAgent3D")

func _ready() -> void:
	super()
	while true:
		if G.player: nav_agent.set_target_position(G.player.global_position)
		await get_tree().create_timer(1).timeout

func _physics_process(delta: float) -> void:
	if not G.player:
		super(delta)
		return
	
	hand.fire_held_gun(G.player.head.global_position)
	
	if not nav_agent.is_target_reached():
		var dir = global_position.direction_to(nav_agent.get_next_path_position())
		world_move_input = dir
	else:
		world_move_input = Vector3.ZERO
	
	look_at_target(G.player.global_position)
	
	super(delta)
