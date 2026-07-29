shader_type spatial;

uniform vec3 light_color : source_color = vec3(1.0, 0.75, 0.4); // Тёплый свет окон
uniform float grid_columns = 10.0; // Количество окон по горизонтали
uniform float grid_rows = 30.0;    // Количество окон по вертикали
uniform float light_density : hint_range(0.0, 1.0) = 0.35; // % горящих окон (35%)

// Функция псевдо-случайных чисел
float hash(vec2 p) {
    p = fract(p * vec2(234.34, 435.12));
    p += dot(p, p + 56.23);
    return fract(p.x * p.y);
}

void fragment() {
    // Разбиваем UV-координаты стены на сетку окон
    vec2 window_grid = vec2(grid_columns, grid_rows);
    vec2 cell = floor(UV * window_grid);
    
    // Получаем случайное число для каждого окна
    float rnd = hash(cell);
    
    // Если случайное число меньше плотности — окно горит
    if (rnd < light_density) {
        EMISSION = light_color * 3.0; // Эмиссионное свечение (светится в тумане)
        ALBEDO = light_color * 0.5;
    } else {
        ALBEDO = vec3(0.02); // Темное выключенное стекло
        ROUGHNESS = 0.1;     // Стекло слегка бликует
    }
}