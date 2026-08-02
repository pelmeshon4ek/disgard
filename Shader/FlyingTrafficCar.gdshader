shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never;

// Переменная для передачи случайного числа из vertex() во fragment()
varying float particle_seed;

// Функция псевдо-случайных чисел
float hash(float n) {
    return fract(sin(n) * 43758.5453123);
}

void vertex() {
	// В Godot 4 INSTANCE_CUSTOM доступен внутри функции vertex()
	particle_seed = INSTANCE_CUSTOM.x;
}

void fragment() {
    // Получаем уникальное случайное число для КАЖДОЙ пролетающей машины!
    float rand_val = hash(particle_seed * 123.45 + 0.678);

    // 🎨 ПАЛИТРА СЛУЧАЙНЫХ ЦВЕТОВ МАШИН
    vec3 car_color = vec3(0.0, 0.85, 1.0); // 1. Бирюзовый
    if (rand_val > 0.8) {
        car_color = vec3(1.0, 0.35, 0.08); // 2. Янтарно-оранжевый
    } else if (rand_val > 0.6) {
        car_color = vec3(0.9, 0.95, 1.0);  // 3. Белый (Офисный)
    } else if (rand_val > 0.4) {
        car_color = vec3(1.0, 0.1, 0.25);  // 4. Красный (Аварийный)
    } else if (rand_val > 0.2) {
        car_color = vec3(0.7, 0.2, 1.0);   // 5. Фиолетовый
    }

    // Вытянутый светящийся шлейф (фара спереди яркая, хвост плавно гаснет)
    float head_glow = pow(UV.x, 2.5);
    float vertical_soft = sin(UV.y * 3.14159); // Сглаживание краев полоски

    vec3 final_color = car_color * head_glow * 4.0;
    float alpha = head_glow * vertical_soft;

    ALBEDO = final_color;
    EMISSION = final_color * 2.5; // Яркое неоновое свечение фары
    ALPHA = clamp(alpha, 0.0, 1.0);
}