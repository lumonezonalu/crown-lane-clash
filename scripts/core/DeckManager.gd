class_name DeckManager
extends RefCounted

## Fair 6-card Clash Royale deck cycle (4 hand slots + next_card + 1-card queue)
## and 0..10 Elixir pool shared identically by Player (Blue) and AI (Red).

var team: int = GameConfig.TEAM_BLUE
var elixir: float = GameConfig.START_ELIXIR
var hand: Array[String] = []
var next_card: String = ""
var queue: Array[String] = []

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func init_deck(p_team: int, rng_seed: int = -1) -> void:
	team = p_team
	elixir = GameConfig.START_ELIXIR

	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()

	var cards: Array[String] = []
	for cid: String in GameConfig.CARD_ORDER:
		cards.append(cid)

	# Deterministic Fisher-Yates shuffle using internal RNG.
	for i: int in range(cards.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: String = cards[i]
		cards[i] = cards[j]
		cards[j] = tmp

	hand.clear()
	for idx: int in range(mini(4, cards.size())):
		hand.append(cards[idx])

	next_card = cards[4] if cards.size() > 4 else ""
	queue.clear()
	for idx: int in range(5, cards.size()):
		queue.append(cards[idx])


func tick_elixir(dt: float, is_double_elixir: bool) -> bool:
	if dt <= 0.0:
		return false
	var prev_whole: int = int(floor(elixir))
	var rate: float = GameConfig.ELIXIR_REGEN_DOUBLE if is_double_elixir else GameConfig.ELIXIR_REGEN_NORMAL
	elixir = minf(GameConfig.MAX_ELIXIR, elixir + rate * dt)
	return int(floor(elixir)) > prev_whole


func step_elixir(dt: float, is_double_elixir: bool) -> bool:
	return tick_elixir(dt, is_double_elixir)


func can_afford(card_id: String) -> bool:
	var cfg: Dictionary = GameConfig.get_card(card_id)
	if cfg.is_empty():
		return false
	return elixir + 0.0001 >= float(cfg.get("cost", 99))


func can_play_slot(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= hand.size():
		return false
	return can_afford(hand[slot_idx])


func play_slot(slot_idx: int) -> String:
	if not can_play_slot(slot_idx):
		return ""

	var played_id: String = hand[slot_idx]
	var cost: float = float(GameConfig.get_card(played_id).get("cost", 0))
	elixir = maxf(0.0, elixir - cost)

	# Rotate: next_card enters played slot, front of queue becomes next_card, played card goes to back.
	hand[slot_idx] = next_card
	if not queue.is_empty():
		next_card = queue.pop_front()
	else:
		next_card = played_id
		return played_id
	queue.append(played_id)
	return played_id


func play_card(slot_idx: int) -> String:
	return play_slot(slot_idx)


func get_slot_index(card_id: String) -> int:
	return hand.find(card_id)
