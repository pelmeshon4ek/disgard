shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 laser_color : source_color = vec4(0.0, 0.75, 1.0, 1.0); // Синий цвет лазера
uniform float scan_speed : hint_range(0.1, 20.0) = 6.0; // Скорость движения лучей
uniform float laser_sharpness : hint_range(1.0, 80.0) = 35.0; // Четкость/резкость лучей
uniform float flicker_speed : hint_range(1.0, 50.0) = 20.0; // Скорость мерцания сканера

// Простой генератор шума для мерцания
float hash(float n) {
    return fract(sin(n) * 43758.5453123);
}

void fragment() {
    // Центрируем UV по горизонтали (-1.0 до 1.0)
    float x_centered = (UV.x - 0.5) * 2.0;

    float t = TIME * scan_speed;

    // 1. Создаем тонкие, четкие лазерные лучи (pow делает их резкими как настоящие лазеры)
    float ray1 = pow(abs(sin(x_centered * 14.0 + sin(t * 1.7) * 9.0)), laser_sharpness);
    float ray2 = pow(abs(sin(x_centered * 28.0 - cos(t * 2.4) * 15.0)), laser_sharpness);
    float ray3 = pow(abs(cos(x_centered * 8.0 + sin(t * 4.1) * 7.0)), laser_sharpness * 0.6);

    // Объединяем сканирующие лучи
    float combined_rays = ray1 + ray2 + ray3 * 0.5;

    // 2. Эффект мерцания реального лазерного сканера
    float flicker = mix(0.75, 1.0, hash(floor(TIME * flicker_speed)));

    // 3. Градиент: возле подставки (внизу) лучи самые яркие и плотные
    float vertical_fade = pow(1.0 - UV.y, 0.4);

    // 4. Маска веера (сглаживаем крайние боковые лучи)
    float cone_mask = smoothstep(1.0, 0.3, abs(x_centered));

    // Итоговый цвет сияющих электрических лазеров
    vec3 final_color = laser_color.rgb * combined_rays * 3.0 * flicker;
    float final_alpha = combined_rays * cone_mask * vertical_fade * laser_color.a;

    ALBEDO = final_color;
    EMISSION = final_color * 2.0; // Мощное лазерное свечение в 3D
    ALPHA = clamp(final_alpha, 0.0, 1.0);
}