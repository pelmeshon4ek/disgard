shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float blur_amount : hint_range(0.0, 0.1) = 0.0;
uniform vec2 blur_direction = vec2(1.0, 0.0);

void fragment() {
    // Если размытия нет — выдаем чистую картинку
    if (blur_amount <= 0.0001) {
        COLOR = texture(screen_texture, SCREEN_UV);
    } else {
        vec4 color = vec4(0.0);
        float total_weight = 0.0;
        int samples = 7; // Количество проходов для мягкости размытия
        
        // Размываем пиксели строго по направлению движения мыши
        for (int i = -samples / 2; i <= samples / 2; i++) {
            float offset = float(i) / float(samples);
            vec2 uv_offset = blur_direction * offset * blur_amount;
            color += texture(screen_texture, SCREEN_UV + uv_offset);
            total_weight += 1.0;
        }
        COLOR = color / total_weight;
    }
}
