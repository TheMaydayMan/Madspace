extends Resource
class_name AudioEvent

@export var start: Array[AudioStream]
@export var start_db: float = 0.0
@export var continued: Array[AudioStream]
@export var continued_db: float = 0.0
@export var loop: Array[AudioStream]
@export var loop_db: float = 0.0
@export var last: Array[AudioStream]
@export var last_db: float = 0.0
@export var over: Array[AudioStream]
@export var over_db: float = 0.0
@export var play_over_concurrently: bool = false

@export var loop_silently: bool = false
@export var pitch_min: float = 1.0
@export var pitch_max: float = 1.0
@export var speed: float = 1.0
