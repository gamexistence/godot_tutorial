extends CharacterBody2D

# ===== CONSTANTES =====
# Velocidad de movimiento del enemigo
const SPEED = 50
# Direcciones: derecha (1), izquierda (-1), sin dirección (0)
const RIGHT = 1
const LEFT = -1
const NO_DIRECTION = 0

# ===== REFERENCIAS A NODOS =====
@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var walk_timer: Timer = $WalkTimer
@onready var wall_ray_cast_2d: RayCast2D = $WallRayCast2D
@onready var floor_ray_cast_2d: RayCast2D = $FloorRayCast2D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var progress_bar: ProgressBar = $ProgressBar

# ===== VARIABLES EXPORTADAS =====
# Distancia a la que el enemigo puede atacar al jugador
@export var attack_range: float = 50.0
# Distancia a la que el enemigo persigue al jugador
@export var chase_range: float = 150.0
# Estadísticas del enemigo (vida, etc.)
@export var stats: Stats 

# ===== VARIABLES INTERNAS =====
# Dirección actual del enemigo (izquierda por defecto)
var direction: int = LEFT
# Estado de inactividad (true = quieto, false = caminando)
var idle: bool = false
# Almacena si la dirección cambió y cuál fue el nuevo valor
var direction_changed = [false, NO_DIRECTION]

# ===== MÉTODOS PREDETERMINADOS =====

func _ready() -> void:
	# Duplica las estadísticas para que cada instancia tenga las suyas propias
	stats = stats.duplicate()
	# Conecta la señal de daño con la función de actualización
	hurtbox.hurt.connect(update_hurt.call_deferred)
	# Configura el valor máximo de la barra de vida
	progress_bar.max_value = stats.max_health

func _physics_process(delta: float) -> void:
	# Obtiene la referencia al jugador
	var player = get_player()
	# Obtiene la animación actual
	var current_animation = animation_player.current_animation
	
	# Actualiza la barra de vida
	progress_bar.value = stats.health
		
	if player:
		# Calcula la distancia al jugador
		var distance_to_player = get_distance_to_player()
		
		# Verifica si el enemigo está muerto
		if stats.health <= 0 and is_on_floor():
			update_dead()
		# Si está en animación de daño o ataque, no hace nada más
		elif (current_animation == "hurt" or current_animation == "attack") and is_on_floor():
			return
		# Si está dentro del rango de ataque, ataca
		elif (distance_to_player <= attack_range) and is_on_floor():
			update_attack()
		# Si está dentro del rango de persecución, persigue
		elif (distance_to_player > attack_range) and (distance_to_player <= chase_range) and is_on_floor():
			update_chase(player)
		# Si no está en ningún rango, se queda quieto
		else:
			update_idle()
	# Si no hay jugador, se queda quieto
	else:
		update_idle()

	# Aplica gravedad
	handle_gravity(delta)
	
	# Mueve al enemigo y maneja colisiones
	move_and_slide()

# ===== FUNCIONES DE UTILIDAD =====

# Obtiene la referencia al jugador (nodo con grupo "Player")
func get_player():
	return get_tree().get_first_node_in_group("Player")
	
# Calcula la distancia desde el enemigo hasta el jugador
func get_distance_to_player():
	var player = get_player()
	return global_position.distance_to(player.global_position)
	
# Hace que el enemigo mire hacia el jugador (voltea el sprite)
func look_at_player() -> void:
	var player = get_player()
	sprite_2d.flip_h = player.global_position.x < global_position.x

# Maneja la orientación del sprite y los raycasts según la dirección del movimiento
func handle_sprite() -> void:
	# Voltea el sprite según la dirección horizontal
	if velocity.x > 0:
		sprite_2d.flip_h = false
	elif velocity.x < 0:
		sprite_2d.flip_h = true
	
	# Ajusta la posición del raycast de pared según la dirección
	wall_ray_cast_2d.target_position.x = -20 if sprite_2d.flip_h else 20
	# Ajusta la posición del raycast de suelo según la dirección
	floor_ray_cast_2d.position.x = -10 if sprite_2d.flip_h else 10
	
# Aplica gravedad al enemigo cuando no está en el suelo
func handle_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

# ===== MANEJADORES DE EVENTOS =====

# Se ejecuta cuando el temporizador de caminata se acaba
func _on_walk_timer_timeout() -> void:
	# Alterna entre estado activo e inactivo
	idle = !idle
	# Establece un tiempo de espera aleatorio entre 2 y 3 segundos
	walk_timer.wait_time = randi_range(2, 3)
	# Si la dirección cambió, la restaura; si no, elige una dirección aleatoria
	if direction_changed[0]:
		direction_changed[0] = false
		direction = direction_changed[1]
	else:
		direction = RIGHT if (randi() % 2 == 0) else LEFT

# ===== ACTUALIZACIÓN DE ESTADOS =====

# Estado de inactividad: el enemigo está quieto o caminando sin objetivo
func update_idle() -> void:
	# Oculta la barra de vida cuando no está persiguiendo
	progress_bar.hide()
	
	# Inicia el temporizador si está detenido
	if walk_timer.is_stopped():
		walk_timer.start()
	
	# Si está en modo inactivo, se queda quieto
	if idle:
		direction = NO_DIRECTION
		animation_player.play("idle")
	elif is_on_floor():
		# Si choca con pared o no hay suelo, cambia de dirección
		if wall_ray_cast_2d.is_colliding() or !floor_ray_cast_2d.is_colliding():
			direction *= -1
			idle = true
			direction_changed = [true, direction]
		animation_player.play("walk")
	
	# Aplica el movimiento horizontal
	velocity.x = direction * SPEED
	handle_sprite()	

# Estado de ataque: el enemigo ataca al jugador
func update_attack() -> void:
	# Mira al jugador y se detiene
	look_at_player()
	velocity = Vector2.ZERO
	animation_player.play("attack")
	
# Estado de persecución: el enemigo persigue al jugador
func update_chase(player: Node) -> void:
	# Calcula distancias horizontales y verticales
	var x_distance = abs(global_position.x - player.global_position.x)
	var y_distance = abs(global_position.y - player.global_position.y)
	# Verifica si el jugador está inaccesible (muy arriba/abajo pero cerca horizontalmente)
	var inaccessible = x_distance < attack_range and y_distance > attack_range
	
	# Muestra la barra de vida al perseguir
	progress_bar.show()
	
	# Mira hacia el jugador
	look_at_player()
	
	# Se mueve hacia el jugador
	direction = RIGHT if global_position.x < player.global_position.x else LEFT
	
	# Si es inaccesible, se queda quieto; si no, persigue
	if inaccessible:
		velocity = Vector2.ZERO
		animation_player.play("idle")
	else:	
		velocity.x = SPEED * direction
		animation_player.play("walk")	

# Actualiza el estado cuando el enemigo recibe daño
func update_hurt(hitbox: Hitbox) -> void:
	# Desactiva temporalmente el hurtbox para evitar daño múltiple
	hurtbox.set_deferred("monitoring", false)
	if stats.health > 0:
		# Reduce la vida según el daño recibido
		stats.health -= hitbox.damage
		animation_player.play("hurt")
		velocity = Vector2.ZERO
	# Espera a que termine la animación de daño
	await animation_player.animation_finished
	# Reactiva el hurtbox
	hurtbox.set_deferred("monitoring", true)
	
# Actualiza el estado cuando el enemigo muere
func update_dead() -> void:
	# Reproduce la animación de muerte y se detiene
	animation_player.play("die")
	velocity = Vector2.ZERO
	# Inicia el temporizador para eliminar el nodo (si existe)
	$DieTimer.start()
	# Desactiva el procesamiento físico
	set_physics_process(false)
