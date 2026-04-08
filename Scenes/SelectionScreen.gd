extends Control

var selected_hero_data : CharacterData = null
var selected_slot_name : String = ""

func _ready():
    # If PlayerTeam empty, set with starter heroes 
    if PlayerTeam.team_setup.is_empty():
        PlayerTeam.initialize_starter_team()
    # Set buttons on Slot and Bench
    setup_grid_slots($PlayerGrid)
    setup_bench_slots($BenchContainer)
        
    refresh_all_visuals()
    update_hero_counter()

func setup_grid_slots(container: Node):
    for marker in container.get_children():
        var btn = marker.get_node_or_null("Button")
            
        if btn:
            # If the signal is already connected (to prevent errors on reload)
            if btn.pressed.is_connected(_on_slot_pressed):
                btn.pressed.disconnect(_on_slot_pressed)
                
            btn.pressed.connect(_on_slot_pressed.bind(marker.name))
        else:
            print("Warning: No button found for ", marker.name)

func setup_bench_slots(container: Node):
    for btn in container.get_children():
        if btn:
            # If the signal is already connected (to prevent errors on reload)
            if btn.pressed.is_connected(_on_slot_pressed):
                btn.pressed.disconnect(_on_slot_pressed)
                
            btn.pressed.connect(_on_slot_pressed.bind(btn.name))
        else:
            print("Warning: No button found for ", btn.name)
#

func _on_slot_pressed(slot_name: String):
    if selected_slot_name == "":
        if PlayerTeam.team_setup.has(slot_name):
            selected_slot_name = slot_name
            print("Picked up hero from: ", slot_name)
    else:
        # If clicking the SAME slot, deselect
        if selected_slot_name == slot_name:
            selected_slot_name = ""
        else:
            _move_or_swap_hero(selected_slot_name, slot_name)
            selected_slot_name = ""
        
        refresh_all_visuals()
        update_hero_counter()

func _move_or_swap_hero(from_slot: String, to_slot: String):
    var hero_to_move = PlayerTeam.team_setup[from_slot]
    
    if PlayerTeam.team_setup.has(to_slot):
        # SWAP: Put the target occupant into the source slot
        var target_occupant = PlayerTeam.team_setup[to_slot]
        PlayerTeam.team_setup[from_slot] = target_occupant
        PlayerTeam.team_setup[to_slot] = hero_to_move
    else:
        # MOVE: Target is empty
        PlayerTeam.team_setup[to_slot] = hero_to_move
        PlayerTeam.team_setup.erase(from_slot)

func _on_hero_selected(data: CharacterData):
    selected_hero_data = data
    print("Ready to place: ", data.name)
func refresh_all_visuals():
    var containers = [$PlayerGrid, $BenchContainer]
    
    for container in containers:
        for marker in container.get_children():
            # 1. Clear current visuals (either type)
            for child in marker.get_children():
                if child is TextureRect or child is Sprite2D:
                    child.queue_free()
            
            # 2. Draw hero if they exist in this slot
            if PlayerTeam.team_setup.has(marker.name):
                var data = PlayerTeam.team_setup[marker.name]
                
                # PlayerGrid uses Marker2D → use Sprite2D
                if marker is Marker2D:
                    var sprite = Sprite2D.new()
                    sprite.texture = data.texture
                    sprite.scale = Vector2(0.7, 0.7)
                    # Sprite2D centers on its own position (0,0) = center of Marker2D
                    marker.add_child(sprite)
                    
                    if marker.name == selected_slot_name:
                        sprite.modulate.a = 0.5
                
                # BenchContainer uses Control nodes → use TextureRect
                else:
                    var tex_rect = TextureRect.new()
                    tex_rect.texture = data.texture
                    tex_rect.anchor_right = 1.0
                    tex_rect.anchor_bottom = 1.0
                    tex_rect.offset_left = 0
                    tex_rect.offset_top = 0
                    tex_rect.offset_right = 0
                    tex_rect.offset_bottom = 0
                    tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                    tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                    marker.add_child(tex_rect)
                    
                    if marker.name == selected_slot_name:
                        tex_rect.modulate.a = 0.5

func get_heroes_on_grid_count() -> int:
    var count = 0
    for slot_name in PlayerTeam.team_setup.keys():
        # If the slot name DOES NOT contain "Bench", it's on the battlefield
        if not slot_name.begins_with("Bench"):
            count += 1
    return count

func update_hero_counter():
    var heroes_on_field = get_heroes_on_grid_count()
    
    # Update the label text
    $CounterLabel.text = "Heroes Deployed: " + str(heroes_on_field) + "/5"
    
    # Enable button ONLY if exactly 5 heroes are on the grid
    if heroes_on_field == 5:
        $FightButton.disabled = false
        $FightButton.modulate = Color.WHITE # Optional: Make it pop
    else:
        $FightButton.disabled = true
        $FightButton.modulate = Color(0.5, 0.5, 0.5) # Look grayed out

func _on_fight_button_pressed():
    get_tree().change_scene_to_file("res://Scenes/BattleField.tscn")
