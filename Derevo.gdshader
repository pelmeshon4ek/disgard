shader_type spatial;
render_mode diffuse_toon, specular_disabled;

// --- НАСТРОЙКИ ЦВЕТА ---
uniform vec4 top_color : source_color = vec4(0.46, 0.31, 0.23, 1.0);    // Цвет ствола у веток (светлый)
uniform vec4 bottom_color : source_color = vec4(0.24, 0.14, 0.10, 1.0); // Цвет ствола у земли (темный)

// --- НАСТРОЙКИ ПЕРЕХОДА ---
uniform float gradient_height_min = -0.5; // Высота, где начинается переход
uniform float gradient_height_max = 3.0;  // Высота, где переход заканчивается
uniform float gradient_curve : hint_range(0.1, 5.0) = 1.0; // Плавность (1.0 - линейный, меньше - резкий переход)

// --- TOON-ЗАТЕНЕНИЕ ---
uniform float toon_threshold : hint_range(-1.0, 1.0) = 0.0;
uniform float toon_smoothness : hint_range(0.0, 1.0) = 0.15;
uniform vec4 shadow_color : source_color = vec4(0.15, 0.08, 0.06, 1.0); // Цвет тени ствола

varying vec3 local_pos;

void vertex() {
    local_pos = VERTEX;
}

void fragment() {
    // Вычисляем фактор градиента по локальной высоте модели
    float factor = clamp((local_pos.y - gradient_height_min) / (gradient_height_max - gradient_height_min), 0.0, 1.0);
    
    // Применяем степень кривой для управления мягкостью перехода
    factor = pow(factor, gradient_curve);

    // Смешиваем цвет основания и верхушки
    vec3 col = mix(bottom_color.rgb, top_color.rgb, factor);

    ALBEDO = col;
    ROUGHNESS = 1.0;
    SPECULAR = 0.0;
}

void light() {
    // Toon-затенение для красивой жесткой тени на стволе и ветках
    float NdotL = dot(NORMAL, LIGHT);
    float toon_light = smoothstep(toon_threshold - toon_smoothness, toon_threshold + toon_smoothness, NdotL);
    vec3 light_blend = mix(shadow_color.rgb * LIGHT_COLOR, LIGHT_COLOR, toon_light);
    
    DIFFUSE_LIGHT += ALBEDO * light_blend * ATTENUATION;
}