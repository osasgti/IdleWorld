extends Node2D
## Offline slice. No client-issued items will be imported into future online accounts.
const SAVE_FILE := "user://idleworld_save.json"
const GOLD := Color("#ffdb91")
const INK := Color("#101928")
var player := Vector2.ZERO
var health := 100.0
var max_health := 100.0
var xp := 0
var level := 1
var gold := 0
var kills := 0
var blade := 1
var auto_mode := true
var paused := false
var spawn_time := 0.0
var attack_time := 0.0
var save_time := 0.0
var elapsed := 0.0
var notice := "Welcome to Greenhaven"
var notice_time := 3.0
var foes: Array[Dictionary] = []
var sparks: Array[Dictionary] = []
var items: Array[Dictionary] = []
var hud: Dictionary = {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.randomize()
    load_game()
    make_hud()
    get_window().min_size = Vector2i(660, 400)
    for n in range(12):
        spawn_foe()

func _process(delta: float) -> void:
    if paused:
        update_hud()
        queue_redraw()
        return
    var dt := minf(delta, 0.05)
    elapsed += dt
    notice_time -= dt
    save_time += dt
    if save_time >= 15.0:
        save_time = 0.0
        save_game()
    move_hero(dt)
    for foe in foes:
        foe["flash"] = maxf(0.0, foe["flash"] - dt)
        foe["touch"] = maxf(0.0, foe["touch"] - dt)
        var difference: Vector2 = player - foe["pos"]
        if difference.length() > 32.0:
            foe["pos"] += difference.normalized() * (68.0 + foe["kind"] * 12.0) * dt
        elif foe["touch"] <= 0.0:
            health -= 3.0
            foe["touch"] = 0.95
    spawn_time += dt
    if spawn_time > 0.72 and foes.size() < 42:
        spawn_time = 0.0
        spawn_foe()
    attack_time -= dt
    if attack_time <= 0.0:
        var target := closest_foe()
        if not target.is_empty() and player.distance_to(target["pos"]) <= 250.0:
            attack_time = maxf(0.16, 0.58 - 0.011 * blade)
            hit_foe(target)
    for item in items.duplicate():
        item["life"] -= dt
        if player.distance_to(item["pos"]) < 52.0:
            gold += 25 if item["rare"] else 2
            if item["rare"]:
                announce("Rare treasure! +25 gold")
            items.erase(item)
        elif item["life"] <= 0.0:
            items.erase(item)
    for spark in sparks.duplicate():
        spark["life"] -= dt
        spark["pos"].y -= 28.0 * dt
        if spark["life"] <= 0.0:
            sparks.erase(spark)
    if health <= 0.0:
        health = max_health
        player = Vector2.ZERO
        announce("Recovered at camp")
    update_hud()
    queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    match event.keycode:
        KEY_TAB:
            auto_mode = not auto_mode
            announce("Auto ON" if auto_mode else "Manual mode")
        KEY_SPACE:
            paused = not paused
            announce("Paused" if paused else "Resumed")
        KEY_T:
            get_window().always_on_top = not get_window().always_on_top
        KEY_F5:
            save_game()
            announce("Saved")

func move_hero(dt: float) -> void:
    var motion := Vector2.ZERO
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): motion.y -= 1
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): motion.y += 1
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): motion.x -= 1
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): motion.x += 1
    if motion == Vector2.ZERO and auto_mode:
        var target := closest_foe()
        if not target.is_empty():
            var distance := player.distance_to(target["pos"])
            if distance > 125.0:
                motion = player.direction_to(target["pos"])
            elif distance < 63.0:
                motion = target["pos"].direction_to(player)
    player = (player + motion.normalized() * 210.0 * dt).clamp(Vector2(-1100, -740), Vector2(1100, 740))

func spawn_foe() -> void:
    var kind := rng.randi_range(0, 3)
    var pos := player + Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(280.0, 460.0)
    var hp := 18.0 + level * 3.0 + kind * 6.0
    foes.append({"pos":pos, "kind":kind, "hp":hp, "max_hp":hp, "flash":0.0, "touch":0.0})

func closest_foe() -> Dictionary:
    var result: Dictionary = {}
    var minimum := INF
    for foe in foes:
        var dist: float = player.distance_squared_to(foe["pos"])
        if dist < minimum:
            minimum = dist
            result = foe
    return result

func hit_foe(foe: Dictionary) -> void:
    var critical := rng.randf() < 0.18
    var amount := float(10 + blade * 7) * (1.8 if critical else 1.0)
    foe["hp"] -= amount
    foe["flash"] = 0.16
    foe["pos"] += player.direction_to(foe["pos"]) * 19.0
    sparks.append({"pos":foe["pos"], "life":0.6, "text":str(int(amount)) + ("!" if critical else ""), "critical":critical})
    if foe["hp"] <= 0.0:
        var death_pos: Vector2 = foe["pos"]
        foes.erase(foe)
        kills += 1
        xp += 9 + level
        gold += rng.randi_range(1, 3)
        items.append({"pos":death_pos, "life":10.0, "rare":rng.randf() < 0.04})
        if xp >= level * 30:
            xp -= level * 30
            level += 1
            max_health += 8.0
            health = max_health
            announce("LEVEL UP!  %d" % level)

func announce(msg: String) -> void:
    notice = msg
    notice_time = 2.8

func buy_upgrade() -> void:
    if gold < 30 * blade:
        announce("Not enough gold")
        return
    gold -= 30 * blade
    blade += 1
    announce("Blade upgraded!")
    save_game()
    update_hud()

func make_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(16, 16)
    panel.custom_minimum_size = Vector2(274, 0)
    layer.add_child(panel)
    var skin := StyleBoxFlat.new()
    skin.bg_color = Color("#0e1929ea")
    skin.set_corner_radius_all(10)
    skin.set_content_margin_all(14)
    panel.add_theme_stylebox_override("panel", skin)
    var column := VBoxContainer.new()
    panel.add_child(column)
    for key in ["title", "level", "health", "xp", "gold", "kills", "mode"]:
        var label := Label.new()
        label.add_theme_font_size_override("font_size", 22 if key == "title" else 15)
        label.add_theme_color_override("font_color", GOLD if key == "title" else Color.WHITE)
        column.add_child(label)
        hud[key] = label
    var button := Button.new()
    button.pressed.connect(buy_upgrade)
    column.add_child(button)
    hud["upgrade"] = button
    var help := Label.new()
    help.text = "WASD Move  •  Tab Auto\nSpace Pause  •  T Topmost  •  F5 Save"
    help.add_theme_font_size_override("font_size", 12)
    column.add_child(help)
    var banner := Label.new()
    banner.position = Vector2(326, 20)
    banner.add_theme_color_override("font_color", GOLD)
    banner.add_theme_font_size_override("font_size", 21)
    layer.add_child(banner)
    hud["banner"] = banner
    update_hud()

func update_hud() -> void:
    hud["title"].text = "✦ IDLEWORLD"
    hud["level"].text = "Level %d  •  Greenhaven" % level
    hud["health"].text = "HP %d / %d" % [int(health), int(max_health)]
    hud["xp"].text = "XP %d / %d" % [xp, level * 30]
    hud["gold"].text = "Gold: %d" % gold
    hud["kills"].text = "Defeated: %d" % kills
    hud["mode"].text = ("AUTO" if auto_mode else "MANUAL") + ("  • PAUSED" if paused else "")
    hud["upgrade"].text = "Upgrade blade  •  %dg" % (30 * blade)
    hud["banner"].text = notice if notice_time > 0.0 else ""

func _draw() -> void:
    var screen := get_viewport_rect().size
    var center := screen * 0.5
    var origin := center - player
    draw_rect(Rect2(Vector2.ZERO, screen), Color("#17362e"))
    var left := int(floor((player.x - center.x) / 64.0)) - 1
    var right := int(ceil((player.x + center.x) / 64.0)) + 1
    var top := int(floor((player.y - center.y) / 64.0)) - 1
    var bottom := int(ceil((player.y + center.y) / 64.0)) + 1
    for y in range(top, bottom):
        for x in range(left, right):
            var tile := Vector2(x * 64.0, y * 64.0) + origin
            if (x * 19 + y * 13) % 7 == 0:
                draw_rect(Rect2(tile, Vector2(64, 64)), Color("#204536"))
            var pattern := absi(x * 73 + y * 131 + x * y * 17)
            if pattern % 6 == 0:
                draw_circle(tile + Vector2(28, 34), 4, Color("#41765a"))
            if pattern % 17 == 0:
                draw_circle(tile + Vector2(16, 47), 3, Color("#dca2a8"))
    for item in items:
        var pos: Vector2 = item["pos"] + origin
        draw_circle(pos, 8, Color("#70f0ca") if item["rare"] else GOLD)
        draw_circle(pos, 3, Color.WHITE)
    for foe in foes:
        var pos: Vector2 = foe["pos"] + origin
        if not Rect2(Vector2(-30, -30), screen + Vector2(60, 60)).has_point(pos):
            continue
        draw_circle(pos + Vector2(0, 16), 15, Color("#0a1c1a"))
        draw_circle(pos, 18, Color("#ffe2ea") if foe["flash"] > 0 else Color("#b66e99"))
        draw_circle(pos + Vector2(-6, -4), 3, INK)
        draw_circle(pos + Vector2(6, -4), 3, INK)
        draw_arc(pos, 21, -PI * 0.5, -PI * 0.5 + TAU * float(foe["hp"]) / float(foe["max_hp"]), 20, Color("#84e3b3"), 2)
    var bob := sin(elapsed * 9.0) * 2.0
    draw_circle(center + Vector2(0, 21), 18, Color("#0a1b23"))
    draw_rect(Rect2(center + Vector2(-15, 6 + bob), Vector2(30, 26)), Color("#68b6d6"))
    draw_circle(center + Vector2(0, -8 + bob), 20, INK)
    draw_circle(center + Vector2(0, -9 + bob), 16, Color("#e9c18f"))
    draw_circle(center + Vector2(-6, -12 + bob), 2, INK)
    draw_circle(center + Vector2(6, -12 + bob), 2, INK)
    for spark in sparks:
        var pos: Vector2 = spark["pos"] + origin
        draw_string(ThemeDB.fallback_font, pos, spark["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, GOLD if spark["critical"] else Color.WHITE)
    if paused:
        draw_rect(Rect2(Vector2.ZERO, screen), Color("#0b1421aa"))
        draw_string(ThemeDB.fallback_font, center + Vector2(-50, 0), "PAUSED", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)

func save_game() -> void:
    var data := {"level":level, "xp":xp, "gold":gold, "kills":kills, "blade":blade, "health":health, "max_health":max_health}
    var file := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
    if file != null:
        file.store_string(JSON.stringify(data))

func load_game() -> void:
    if not FileAccess.file_exists(SAVE_FILE):
        return
    var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_FILE))
    if not data is Dictionary:
        return
    level = clampi(int(data.get("level", 1)), 1, 10000)
    xp = maxi(0, int(data.get("xp", 0)))
    gold = maxi(0, int(data.get("gold", 0)))
    kills = maxi(0, int(data.get("kills", 0)))
    blade = clampi(int(data.get("blade", 1)), 1, 10000)
    max_health = maxf(100.0, float(data.get("max_health", 100.0)))
    health = clampf(float(data.get("health", max_health)), 1.0, max_health)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST:
        save_game()
