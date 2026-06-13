class_name Levels
extends Object

# Уровни: одна большая карта, нарезанная сегментами спавн→финиш.
# thresholds: [ACE, ЗОЛОТО, СЕРЕБРО], дальше БРОНЗА.

const DEFS := [
	{
		"name": "ПУТЬ К ТРОНУ",
		"spawn": Vector3(0, 1.2, 5),
		"finish_pos": Vector3(0, 11.2, -181),
		"finish_size": Vector3(4.4, 2.6, 4.4),
		"pad": Vector3.INF,  # золотой пьедестал уже стоит на башне
		"thresholds": [75.0, 105.0, 160.0],
		"preview": "res://assets/previews/level1.png",
	},
]

const TOTAL_CARDS := 6  # сетка 3x2, лишние карточки: «СКОРО»


static func count() -> int:
	return DEFS.size()


static func get_best(i: int) -> float:
	var cfg := ConfigFile.new()
	if cfg.load("user://progress.cfg") != OK:
		return -1.0
	return cfg.get_value("level_%d" % i, "best", -1.0)


static func save_best(i: int, t: float) -> float:
	# Возвращает актуальный рекорд
	var prev := get_best(i)
	if prev >= 0.0 and t >= prev:
		return prev
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")
	cfg.set_value("level_%d" % i, "best", t)
	cfg.save("user://progress.cfg")
	return t


static func unlocked(i: int) -> bool:
	if OS.get_environment("ANGER_UNLOCK") == "1":
		return true
	return i == 0 or get_best(i - 1) >= 0.0


static func medal_for(i: int, t: float) -> String:
	var th: Array = DEFS[i]["thresholds"]
	if t < th[0]:
		return "ACE"
	if t < th[1]:
		return "ЗОЛОТО"
	if t < th[2]:
		return "СЕРЕБРО"
	return "БРОНЗА"
