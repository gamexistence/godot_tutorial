extends Node2D

# Referencia al nodo Label (etiqueta) hijo para acceso rápido
@onready var label: Label = $Label

# Texto a mostrar en la etiqueta
@export var text: String = ""
# Tamaño mínimo horizontal de la etiqueta
@export var min_size: float = 100.0
# Color de fondo de la etiqueta
@export var bg_color: Color = Color.WHITE

# Referencia al Tween activo para controlar animaciones
var tween: Tween


func _ready() -> void:
	# Inicializar la etiqueta como completamente transparente
	label.modulate.a = 0


# Muestra el texto con animación de fade-in
func show_textbox() -> void:
	# Configurar el texto y tamaño mínimo
	label.text = text
	label.custom_minimum_size.x = min_size
	# Aplicar el color de fondo al StyleBox
	_update_label_bg_color()
	
	# Detener cualquier animación previa
	_kill_tween()
	# Crear nueva animación de fade-in (0.5 segundos)
	tween = create_tween()
	tween.tween_property(label, "modulate:a", 1, 0.5)


# Oculta el texto con animación de fade-out
func hide_textbox() -> void:
	# Detener animaciones previas
	_kill_tween()
	# Crear nueva animación de fade-out (0.5 segundos)
	tween = create_tween()
	tween.tween_property(label, "modulate:a", 0, 0.5)


# Aplica el color de fondo al StyleBox de la etiqueta
func _update_label_bg_color() -> void:
	# Obtener el StyleBox existente o crear uno nuevo si no existe
	var stylebox = label.get_theme_stylebox("normal")
	if not stylebox:
		stylebox = StyleBoxFlat.new()
	
	# Asignar el color de fondo y aplicar el override
	stylebox.bg_color = bg_color
	label.add_theme_stylebox_override("normal", stylebox)


# Detiene y limpia el Tween actual de forma segura
func _kill_tween() -> void:
	# Verificar si el Tween existe y es válido antes de matarlo
	if tween and tween.is_valid():
		tween.kill()
