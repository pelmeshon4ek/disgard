shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

// --- 🎨 ЦВЕТ И СВЕЧЕНИЕ ---
uniform sampler2D gui_texture : source_color, filter_linear_mipmap;
uniform vec4 holo_color : source_color = vec4(0.0, 0.8, 1.0, 1.0); // Основной цвет голограммы
uniform float color_tint_amount : hint_range(0.0, 1.0) = 0.65; // Сила подкрашивания текста и кнопок
uniform float emission_strength : hint_range(0.0, 5.0) = 1.8; // Яркость неонового свечения в темноте
uniform float holo_alpha : hint_range(0.0, 1.0) = 0.9; // Прозрачность экрана

// --- 📏 ВЕРТИКАЛЬНЫЕ ПОЛОСЫ (SCANLINES) ---
uniform float scanline_speed : hint_range(-20.0, 20.0) = 5.0; // Скорость движения полос (минус = в другую сторону)
uniform float scanline_count : hint_range(10.0, 500.0) = 220.0; // Плотность вертикальных полос
uniform float scanline_contrast : hint_range(0.0, 0.5) = 0.25; // Контрастность/глубина полос

// --- ⚡ ЛАЗЕРНЫЕ ВОЛНЫ И МЕРЦАНИЕ ---
uniform float sweep_speed : hint_range(0.0, 30.0) = 8.0; // Скорость бегающих лазерных волн
uniform float sweep_density : hint_range(1.0, 100.0) = 25.0; // Плотность быстрой лазерной прорисовки
uniform float flicker_amount : hint_range(0.0, 0.5) = 0.08; // Сила технологичного мерцания лазера

void fragment() {
    // Получаем текстуру 2D интерфейса из SubViewport
    vec4 tex = texture(gui_texture, UV);

    // 1. Вертикальные полосы (UV.x)
    float scanline = sin(UV.x * scanline_count + TIME * scanline_speed) * scanline_contrast + (1.0 - scanline_contrast);

    // 2. Быстрые лазерные волны прорисовки
    float laser_sweep = sin(UV.x * sweep_density - TIME * sweep_speed) * flicker_amount + (1.0 - flicker_amount);

    // 3. Подкрашивание UI в бирюзово-голубой цвет голограммы
    vec3 tinted_rgb = mix(tex.rgb, tex.rgb * holo_color.rgb * 1.5, color_tint_amount);

    // 4. Итоговый цвет с учетом всех эффектов
    vec3 final_color = tinted_rgb * scanline * laser_sweep;

    ALBEDO = final_color;
    EMISSION = final_color * emission_strength;
    ALPHA = tex.a * holo_alpha * scanline;
}