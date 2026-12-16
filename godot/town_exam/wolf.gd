## Wolf: IDLE -> CHASE -> FLEE (after damage) -> DESPAWNED (beyond UPDATE_RANGE) -> respawn after RESPAWN_DELAY.
## Despawned wolf is REMOVED from the scene tree (not drawn, no physics) and its shape is disabled.
## Damage while despawned is REJECTED (apply_damage returns false, counted in rejected_hits).
extends Node3D

enum S { IDLE, CHASE, FLEE, DESPAWNED }
const MAX_HP := 100.0
const AGGRO := 25.0
const BITE := 1.6
const CHASE_SPEED := 7.0
const FLEE_SPEED := 8.0
const FLEE_HP_FRAC := 0.5
const UPDATE_RANGE := 120.0
const RESPAWN_DELAY := 30.0

var state: int = S.IDLE
var hp: float = MAX_HP
var spawn_point: Vector3
var world: Node
var player_ref: Callable
var t: float = 0.0
var despawn_t: float = -1.0
var rejected_hits: int = 0
var update_steps: int = 0
var max_step: float = 0.0
var transitions: Array = []
var mesh: MeshInstance3D
var body: StaticBody3D
var shape: CollisionShape3D

func setup(w: Node, spawn: Vector3, pref: Callable) -> void:
	name = "Wolf"
	world = w; spawn_point = spawn; player_ref = pref
	mesh = MeshInstance3D.new(); mesh.mesh = BoxMesh.new(); add_child(mesh)
	body = StaticBody3D.new(); add_child(body)
	shape = CollisionShape3D.new(); shape.shape = BoxShape3D.new(); body.add_child(shape)
	world.add_child(self)
	position = spawn
	add_to_group(&"town_wolf_active")

func _go(s: int, reason: String) -> void:
	transitions.append([snappedf(t, 0.001), S.keys()[state], S.keys()[s], reason, snappedf(hp, 0.01)])
	state = s

func apply_damage(amount: float) -> bool:
	if state == S.DESPAWNED:
		rejected_hits += 1
		return false
	hp = maxf(0.0, hp - amount)
	if hp <= MAX_HP * FLEE_HP_FRAC and state != S.FLEE:
		_go(S.FLEE, "hurt")
	return true

func _despawn() -> void:
	_go(S.DESPAWNED, "out_of_update_range")
	despawn_t = t
	shape.disabled = true
	visible = false
	remove_from_group(&"town_wolf_active")
	world.remove_child(self)

func _respawn() -> void:
	hp = MAX_HP
	world.add_child(self)
	position = spawn_point
	shape.disabled = false
	visible = true
	add_to_group(&"town_wolf_active")
	_go(S.IDLE, "respawn")

## Driven by the owner's fixed step even while despawned (the owner keeps the pool object).
func sim_step(dt: float) -> void:
	t += dt
	if state == S.DESPAWNED:
		if t - despawn_t >= RESPAWN_DELAY:
			_respawn()
		return
	update_steps += 1
	var p: Vector3 = player_ref.call()
	var d := position.distance_to(p)
	var prev := position
	match state:
		S.IDLE:
			if d <= AGGRO: _go(S.CHASE, "aggro")
		S.CHASE:
			if d > BITE:
				position += (p - position).normalized() * minf(CHASE_SPEED * dt, d - BITE)
		S.FLEE:
			var away := (position - p); away.y = 0.0
			if away.length() < 0.001: away = Vector3.RIGHT
			position += away.normalized() * FLEE_SPEED * dt
	max_step = maxf(max_step, prev.distance_to(position))
	if position.distance_to(p) > UPDATE_RANGE:
		_despawn()
