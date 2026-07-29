shader_type spatial;

// Этот параметр появится в инспекторе, и вы сможете крутить цвет визуально
uniform vec3 ground_color : source_color = vec3(0.2, 0.8, 0.2); 

void fragment() {
    ALBEDO = ground_color; // Назначаем цвет пикселям
    ROUGHNESS = 0.9;       // Делаем землю матовой, чтобы она не бликовала как зеркало
}