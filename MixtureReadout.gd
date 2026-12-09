extends Control

const COMPONENT_A := Color("70d8c4")
const COMPONENT_B := Color("f1b36e")
const TRACK := Color("283e49")
const TEXT := Color("dfebe9")
var inlet_percent := 50.0
var tank_percent := 0.0
var has_fuel := false
var sensor_available := false
var flow := 0.0

func update_readings(inlet: float, tank: float, volume: float, measured_flow: float, sensor: bool) -> void:
	inlet_percent = inlet
	tank_percent = tank
	has_fuel = volume > 0.0
	flow = measured_flow
	sensor_available = sensor
	queue_redraw()

func _draw() -> void:
	var inlet_title := "Entrada · %.1f UF/s" % flow if flow > 0.0 else "Entrada · sem fluxo"
	draw_reading(0.0, inlet_title, inlet_percent, true, "")
	var status := "Vazio" if not has_fuel else "Requer sensor"
	draw_reading(35.0, "No tanque", tank_percent, has_fuel and sensor_available, status)

func draw_reading(top: float, title: String, percent: float, available: bool, status: String) -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, top + 16), title, HORIZONTAL_ALIGNMENT_LEFT, size.x, 15, TEXT)
	var value := "A %.1f%%  /  B %.1f%%" % [percent, 100.0 - percent] if available else status
	draw_string(font, Vector2(0, top + 16), value, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 15, TEXT)
	draw_rect(Rect2(0, top + 21, size.x, 6), COMPONENT_B if available else TRACK)
	if available and percent > 0.0:
		draw_rect(Rect2(0, top + 21, size.x * percent / 100.0, 6), COMPONENT_A)
