shader_type spatial;
render_mode depth_draw_opaque, cull_disabled;

// --- НАСТРОЙКИ ЦВЕТА И ТЕКСТУРЫ ---
uniform sampler2D albedo_texture : source_color, filter_nearest;

uniform vec4 base_color : source_color = vec4(1.0, 0.85, 0.88, 1.0); 
uniform vec4 shadow_color : source_color = vec4(0.55, 0.25, 0.4, 1.0); 

uniform float alpha_threshold : hint_range(0.0, 1.0) = 0.35;
uniform bool use_uv2_for_leaves = true;
uniform float leaf_scale : hint_range(0.1, 5.0) = 1.0;

// Скругление нормалей
uniform float sphere_normals_mix : hint_range(0.0, 1.0) = 0.8;
uniform vec3 normal_offset = vec3(0.0, 2.3, 0.0); 

// --- НАСТРОЙКИ АНИМАЦИИ ВЕТРА ---
uniform float wind_speed : hint_range(0.0, 5.0) = 1.5;        // Скорость покачивания
uniform float wind_strength : hint_range(0.0, 1.0) = 0.15;    // Сила наклона веток
uniform float wind_breathe : hint_range(0.0, 0.5) = 0.04;     // Сила расширения/сжатия листвы (дыхание)

// --- TOON-ЗАТЕНЕНИЕ ---
uniform float transmission_intensity : hint_range(0.0, 1.0) = 0.15;
uniform float toon_threshold : hint_range(-1.0, 1.0) = -0.15;
uniform float toon_smoothness : hint_range(0.0, 1.0) = 0.25;

varying vec3 local_pos;

void vertex() {
    // 1. Сохраняем оригинальные координаты для градиента цвета до деформации ветром
    local_pos = VERTEX;

    // Маска высоты (ветер сильнее на верхушке, а у корней равен нулю)
    float wind_mask = clamp(VERTEX.y * 0.4, 0.0, 1.0);

    // 2. Горизонтальное покачивание всей кроны (из твоего примера)
    float wave = sin(TIME * wind_speed + VERTEX.x * 2.0 + VERTEX.z * 2.0) * wind_strength;
    VERTEX.x += wave * wind_mask;
    VERTEX.z += wave * wind_mask;

    // 3. Процедурное "дыхание" (листва расширяется и уменьшается по вектору нормалей)
    float breathe = sin(TIME * (wind_speed * 0.8) + VERTEX.x + VERTEX.z) * wind_breathe;
    VERTEX += NORMAL * breathe * wind_mask;

    // 4. Сглаживание нормалей (сферические нормали)
    vec3 sphere_normal = normalize(VERTEX - normal_offset);
    NORMAL = mix(NORMAL, sphere_normal, sphere_normals_mix);
}

void fragment() {
    vec2 target_uv = use_uv2_for_leaves ? UV2 : UV;
    vec2 scaled_uv = target_uv * leaf_scale;
    
    vec4 tex = texture(albedo_texture, scaled_uv);
    
    float alpha = tex.r; 
    if (alpha < alpha_threshold) {
        discard;
    }

    float height_gradient = smoothstep(-0.5, 2.5, local_pos.y);
    vec3 col = mix(shadow_color.rgb, base_color.rgb, height_gradient);

    ALBEDO = col * tex.rgb; 
    ROUGHNESS = 1.0; 
    SPECULAR = 0.0;  
}

void light() {
    float NdotL = dot(NORMAL, LIGHT);
    float toon_light = smoothstep(toon_threshold - toon_smoothness, toon_threshold + toon_smoothness, NdotL);
    vec3 diffuse = mix(LIGHT_COLOR * 0.15, LIGHT_COLOR, toon_light);
    
    float back_light = max(0.0, dot(-NORMAL, LIGHT));
    vec3 transmission = LIGHT_COLOR * back_light * transmission_intensity * base_color.rgb;

    DIFFUSE_LIGHT += ALBEDO * (diffuse + transmission) * ATTENUATION;
}