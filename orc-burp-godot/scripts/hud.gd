class_name HUD extends CanvasLayer

@onready var apple_label: Label = $ApplesCollected/appleLabel
@onready var fade_rect: ColorRect = $fade
@onready var score_label: Label = %ScoreLabel
@onready var active_trap_icon: TextureRect = %ActiveTrapIcon
@onready var active_trap_count: Label = %ActiveTrapCount
@onready var key_icon: TextureRect = %KeyIcon
@onready var key_count: Label = %KeyCount
@onready var saved_notification: Label = %SavedNotification
@onready var food_icon: TextureRect = %FoodIcon
@onready var food_count: Label = %FoodCount

#------
# FADE
#------
var _fade_tween: Tween

func _ready() -> void:
	Main.data.changed.connect(_on_data_changed)
	Main.data.saved.connect(_on_data_saved)
	_on_data_changed()
	if saved_notification:
		saved_notification.hide()

func _on_data_changed() -> void:
	apple_label.text = "Apples Collected: %s" % Main.data.applesCollected
	if score_label:
		score_label.text = "Score: %d" % Main.data.get_score()
	if active_trap_count:
		if Main.data.get_trap_count() > 0:
			active_trap_count.show()
			active_trap_icon.show()
			active_trap_count.text = "x %d" % Main.data.get_trap_count()
		else:
			active_trap_count.hide()
			active_trap_icon.hide()
	if key_count:
		if Main.data.get_key_count() > 0:
			key_icon.show()
			key_count.show()
			key_count.text = "x %d" % Main.data.get_key_count()
		else:
			key_icon.hide()
			key_count.hide()
	if food_count:
		if Main.data.get_food_count() > 0:
			food_count.show()
			food_icon.show()
			food_count.text = "x %d" % Main.data.get_food_count()
		else:
			food_count.hide()
			food_icon.hide()


var saved_not_tween: Tween
func _on_data_saved() -> void:
	if not saved_notification:
		return
	if saved_not_tween and saved_not_tween.is_running():
		saved_not_tween.stop()

	saved_notification.modulate = Color.WHITE
	saved_notification.show()

	saved_not_tween = create_tween()
	saved_not_tween.set_ease(Tween.EASE_IN)
	saved_not_tween.set_trans(Tween.TRANS_EXPO)
	saved_not_tween.tween_property(saved_notification, "modulate", Color.TRANSPARENT, 5.0)


## Used to set the screen to e.g. full-black.
## Primary use case is for starting the game scene.
func force_screen_faded() -> void:
	fade_rect.modulate.a = 1.0

## Used to adjust the screen fade transparency. 1.0 for full coverage, 0.0 for totally clear.
func fade_to(alpha: float, seconds = 1.5) -> Tween:
	if _fade_tween:
		_fade_tween.kill()
	
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(fade_rect, "modulate:a", alpha, seconds)
	
	## Return the tween, so we can `await` the `finished` signal. 
	## It's easier to read elsewhere
	## by returning the tween so you actually see the "finished" verbiage
	return _fade_tween

func set_fade_color(c: Color) -> void:
	fade_rect.color = c

func tween_fade_color(c: Color, seconds = 0.5) -> Tween:
	if _fade_tween:
		_fade_tween.kill()
	
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(fade_rect, "color", c, seconds)
	
	## Return the tween, so we can `await` the `finished` signal. 
	## It's easier to read elsewhere
	## by returning the tween so you actually see the "finished" verbiage
	return _fade_tween
