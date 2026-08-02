shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

// --- 1. АРХИТЕКТУРА (ЭТАЖИ И КОЛОННЫ) ---
uniform float grid_columns = 160.0;
uniform float grid_rows = 300.0;
uniform float window_margin_x : hint_range(0.01, 0.4) = 0.16; // Ширина рамы по бокам
uniform float window_margin_y : hint_range(0.01, 0.4) = 0.20; // Ширина рамы сверху/снизу

uniform float floors_per_slab : hint_range(4.0, 30.0) = 10.0;  // Каждые N этажей — жирный поясок
uniform float windows_per_pillar : hint_range(2.0, 10.0) = 4.0; // Каждые N окон — несущая колонна

// --- 2. ЦВЕТ И ЯРКОСТЬ СВЕЧЕНИЯ (GLOW) ---
uniform vec3 yellow_bright : source_color = vec3(1.0, 0.85, 0.42); // Золотистый яркий свет
uniform vec3 yellow_dim : source_color = vec3(0.85, 0.52, 0.22);  // Янтарный тусклый свет
uniform vec3 concrete_grey : source_color = vec3(0.08, 0.09, 0.11); // Цвет бетона здания
uniform float light_density : hint_range(0.0, 1.0) = 0.38;        // % горящих окон
uniform float emission_brightness : hint_range(1.0, 30.0) = 8.5;  // РЕГУЛЯТОР ЯРКОСТИ СВЕЧЕНИЯ ОКОН

// --- 3. 3D ИЛЛЮЗИЯ (ПАРАЛЛАКС И НОРМАЛИ) ---
uniform float inset_depth : hint_range(0.0, 1.0) = 0.30;      // Глубина утопления стекла внутрь
uniform float top_shadow_amount : hint_range(0.0, 1.0) = 0.35; // Тень под верхним козырьком

// --- 4. МЕДЛЕННАЯ СМЕНА СВЕТА ---
uniform float time_scale : hint_range(0.0001, 0.05) = 0.003;

// Генератор шума
float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

void fragment() {
    vec2 grid_uv = UV * vec2(grid_columns, grid_rows);
    vec2 cell_id = floor(grid_uv);
    vec2 cell_uv = fract(grid_uv);

    // 1. ЧЕТКИЕ АРХИТЕКТУРНЫЕ ЭТАЖИ И КОЛОННЫ
    float floor_slab = step(0.12, fract(cell_id.y / floors_per_slab));
    float pillar = step(0.15, fract(cell_id.x / windows_per_pillar));
    float arch_mask = floor_slab * pillar;

    // 2. ГРУППИРОВКА ОКОН В КВАРТИРЫ (по 2 окна)
    vec2 room_id = vec2(floor(cell_id.x / 2.0), cell_id.y);

    // 3. 3D-ПАРАЛЛАКС (Смещение стекла внутрь стены при взгляде сбоку)
    vec2 view_offset = (VIEW.xy / VIEW.z) * inset_depth * 0.035;
    vec2 offset_uv = cell_uv + view_offset;

    // Вычисляем форму окна
    float win_x = smoothstep(window_margin_x, window_margin_x + 0.02, offset_uv.x) *
                  smoothstep(window_margin_x, window_margin_x + 0.02, 1.0 - offset_uv.x);
    float win_y = smoothstep(window_margin_y, window_margin_y + 0.02, offset_uv.y) *
                  smoothstep(window_margin_y, window_margin_y + 0.02, 1.0 - offset_uv.y);
    float is_window = win_x * win_y * arch_mask;

    // 4. ТЕНЬ ПОД ВЕРХНИМ КОЗЫРЬКОМ
    float top_shadow = smoothstep(1.0 - window_margin_y - 0.25, 1.0 - window_margin_y, offset_uv.y);
    float glass_darkening = mix(1.0, 1.0 - top_shadow_amount, top_shadow);

    // 5. МЕДЛЕННОЕ ВКЛЮЧЕНИЕ / ВЫКЛЮЧЕНИЕ
    float rand_room = hash(room_id * 1.5);
    float time_slot = floor(TIME * time_scale + rand_room * 100.0);
    float state_curr = step(hash(room_id + vec2(time_slot, 0.0)), light_density);
    float state_next = step(hash(room_id + vec2(time_slot + 1.0, 0.0)), light_density);
    float transition = fract(TIME * time_scale + rand_room * 100.0);
    float smooth_light = mix(state_curr, state_next, smoothstep(0.85, 1.0, transition));

    vec3 room_color = mix(yellow_dim, yellow_bright, hash(room_id * 3.7));

    // 6. ВЫВОД СОЧНОГО СВЕЧЕНИЯ И 3D БЕТОНА
    if (smooth_light > 0.01 && is_window > 0.1) {
        // СОЧНОЕ СВЕЧЕНИЕ ГОРЯЩЕГО ОКНА
        vec3 final_glow = room_color * smooth_light * glass_darkening;
        EMISSION = final_glow * emission_brightness; // Яркий неон!
        ALBEDO = room_color * 0.2;
    } else {
        // ТЕМНО-СЕРЫЙ БЕТОННЫЙ ФАСАД И ТЕМНЫЕ ОКНА
        ALBEDO = concrete_grey;
        ROUGHNESS = 0.55;
        METALLIC = 0.2;
    }

    // 7. ПРОЦЕДУРНЫЙ 3D РЕЛЬЕФ РАМ
    vec3 custom_normal = vec3(0.5, 0.5, 1.0);
    if (cell_uv.y > 1.0 - window_margin_y) { custom_normal.y = 0.15; }
    else if (cell_uv.y < window_margin_y) { custom_normal.y = 0.85; }
    if (cell_uv.x < window_margin_x) { custom_normal.x = 0.85; }
    else if (cell_uv.x > 1.0 - window_margin_x) { custom_normal.x = 0.15; }

    NORMAL_MAP = custom_normal;
    NORMAL_MAP_DEPTH = 1.0;
}