shader_type spatial;
render_mode depth_draw_opaque, cull_disabled;

// --- НАСТРОЙКИ ЦВЕТА ---
uniform vec4 color_bottom : source_color = vec4(0.05, 0.2, 0.05, 1.0); // Цвет у корня (темный)
uniform vec4 color_top : source_color = vec4(0.4, 0.8, 0.2, 1.0);    // Цвет на кончиках (яркий)
uniform float grass_height : hint_range(0.1, 5.0) = 1.0;            // Высота модели для градиента

// --- ТЕКСТУРА (ОПЦИОНАЛЬНО) ---
uniform bool use_texture = false;
uniform sampler2D albedo_texture : source_color, filter_nearest;
uniform float alpha_threshold : hint_range(0.0, 1.0) = 0.5;

// --- НАСТРОЙКИ ВЕТРА ---
uniform float wind_speed : hint_range(0.0, 10.0) = 2.0;       // Скорость ветра
uniform float wind_strength : hint_range(0.0, 2.0) = 0.15;    // Сила наклона
uniform float wind_scale : hint_range(0.01, 1.0) = 0.1;       // Масштаб волн (размер порыва)

// --- TOON-ЗАТЕНЕНИЕ И ПРОСВЕТ ---
uniform float transmission_intensity : hint_range(0.0, 1.0) = 0.35; // Просвечивание на солнце
uniform float toon_threshold : hint_range(-1.0, 1.0) = -0.1;
uniform float toon_smoothness : hint_range(0.0, 1.0) = 0.2;

varying float height_mask;

void vertex() {
	// 1. Получаем мировую позицию, чтобы ветер шел волнами по всему полю
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	// 2. Маска высоты: 0 у земли, 1 на самом кончике
	height_mask = clamp(VERTEX.y / grass_height, 0.0, 1.0);
	
	// Изгиб делает наклоны плавно закругленными (степень 2)
	float bend_factor = pow(height_mask, 2.0);

	// 3. Вычисление волн ветра на основе мировых координат
	float wave_x = sin(TIME * wind_speed + world_pos.x * wind_scale + world_pos.z * wind_scale);
	float wave_z = cos(TIME * (wind_speed * 0.8) + world_pos.x * wind_scale - world_pos.z * wind_scale);

	// 4. Смещение верхушки травы
	VERTEX.x += wave_x * wind_strength * bend_factor;
	VERTEX.z += wave_z * wind_strength * bend_factor;

	// Небольшая усадка по Y при сильном наклоне (чтобы трава не растягивалась)
	VERTEX.y -= (abs(wave_x) + abs(wave_z)) * wind_strength * 0.2 * bend_factor;
}

void fragment() {
	// Проверка альфа-текстуры, если включен флаг use_texture
	if (use_texture) {
		vec4 tex = texture(albedo_texture, UV);
		if (tex.a < alpha_threshold) {
			discard;
		}
	}

	// Градиент цвета от корня к кончику
	vec3 base_color = mix(color_bottom.rgb, color_top.rgb, height_mask);

	ALBEDO = base_color;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
}

void light() {
	// Тонированное (Toon) освещение
	float NdotL = dot(NORMAL, LIGHT);
	float toon_light = smoothstep(toon_threshold - toon_smoothness, toon_threshold + toon_smoothness, NdotL);
	vec3 diffuse = mix(LIGHT_COLOR * 0.15, LIGHT_COLOR, toon_light);
	
	// Эффект просвечивания травы, когда солнце СЗАДИ неё (Backlight / Transmittance)
	float back_light = max(0.0, dot(-NORMAL, LIGHT));
	vec3 transmission = LIGHT_COLOR * back_light * transmission_intensity * ALBEDO;

	DIFFUSE_LIGHT += ALBEDO * (diffuse + transmission) * ATTENUATION;
}