extends GutTest

const GAUGE_SCENE := preload("res://scenes/ui/fuel_gauge.tscn")

var _was_enabled: bool
var _fuel: FuelComponent
var _gauge: FuelGauge


func before_each() -> void:
	_was_enabled = Contract.enabled
	Contract.enabled = true
	_fuel = FuelComponent.new()
	_fuel.tank_size = 4.0
	_fuel.burn_rate = 2.0
	_fuel.set_physics_process(false)
	add_child_autofree(_fuel)
	_gauge = GAUGE_SCENE.instantiate()
	_gauge.fuel = _fuel
	_gauge.set_process(false)
	add_child_autofree(_gauge)


func after_each() -> void:
	Contract.enabled = _was_enabled


func test_full_tank_fills_the_whole_bar() -> void:
	_gauge.refresh(0.0)
	assert_eq(_gauge.fraction, 1.0)
	assert_almost_eq(_gauge.fill_width(), _gauge.bar_width() - 1.0, 1.0e-4)
	assert_false(_gauge.warning)
	assert_eq(_gauge.bar_colour(), _gauge.colour)


func test_fraction_is_fuel_over_tank_size() -> void:
	_fuel.draw(1.0)
	_gauge.refresh(0.0)
	assert_almost_eq(_gauge.fraction, 0.75, 1.0e-6)
	var whole := _gauge.bar_width() - 1.0
	assert_almost_eq(_gauge.fill_width(), 0.75 * whole, 1.0e-4)


func test_warns_below_the_low_fuel_fraction() -> void:
	_fuel.draw(3.5)
	_gauge.refresh(0.0)
	assert_true(_gauge.warning)
	var shown := _gauge.bar_colour()
	assert_eq(Color(shown, 1.0), Color(_gauge.low_colour, 1.0))
	assert_between(shown.a, 0.5, 1.0)


func test_scanlines_take_the_bar_colour_when_not_warning() -> void:
	_gauge.refresh(0.0)
	assert_eq(Color(_gauge.scanline_tint(), 1.0), Color(_gauge.colour, 1.0))


func test_scanlines_turn_the_low_colour_while_warning() -> void:
	_fuel.draw(3.9)
	_gauge.refresh(0.0)
	var tint := Color(_gauge.scanline_tint(), 1.0)
	assert_eq(tint, Color(_gauge.low_colour, 1.0))


func test_scanlines_recover_their_colour_and_keep_their_opacity() -> void:
	var opacity := _gauge.scanline_tint().a
	_fuel.draw(3.9)
	_gauge.refresh(0.0)
	_fuel._physics_process(0.0)
	_fuel._physics_process(_fuel.refill_time)
	_gauge.refresh(0.0)
	assert_false(_gauge.warning)
	assert_eq(Color(_gauge.scanline_tint(), 1.0), Color(_gauge.colour, 1.0))
	assert_almost_eq(_gauge.scanline_tint().a, opacity, 1.0e-6)


func test_missing_scanlines_are_reported() -> void:
	_gauge.scanlines = null
	_gauge.refresh(0.0)
	assert_push_error("[Contract] Pre-condition broken: scanlines must be set")


func test_warning_flashes_over_time() -> void:
	_fuel.draw(3.9)
	var alphas: Array[float] = []
	for step in 8:
		_gauge.refresh(0.07)
		alphas.append(_gauge.bar_colour().a)
	assert_gt(alphas.max() - alphas.min(), 0.2)


func test_empty_tank_fills_nothing() -> void:
	_fuel.draw(4.0)
	_gauge.refresh(0.0)
	assert_eq(_gauge.fraction, 0.0)
	assert_eq(_gauge.fill_width(), 0.0)


func test_missing_fuel_is_reported() -> void:
	_gauge.fuel = null
	_gauge.refresh(0.0)
	assert_push_error("[Contract] Pre-condition broken: fuel must be set")
