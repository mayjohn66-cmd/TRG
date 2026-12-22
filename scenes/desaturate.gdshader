// HANDOFF-096 UX-11: 허브 위쪽 보조 버튼의 채도만 한 톤 낮춘다 (주연인 모드 카드가 먼저 보이게).
shader_type canvas_item;
uniform float amount : hint_range(0.0, 1.0) = 0.4;

void fragment() {
	float grey = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(COLOR.rgb, vec3(grey), amount);
}
