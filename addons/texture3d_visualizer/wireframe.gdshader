// SPDX-FileCopyrightText: 2025, 2026 1hue
// SPDX-License-Identifier: MIT

shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, wireframe;

uniform bool enabled = true;
// One enabled toggle for all, but different nodes may want different colour
instance uniform vec4 wireframe_color: source_color = vec4(0.07, 0.85, 0.55, 1);

void vertex() {
	COLOR = wireframe_color;
}

void fragment() {
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	discard;
	#else
	if (!enabled) {
		ALPHA = 0.0;
		discard;
	} else {
		ALBEDO = COLOR.rgb;
		ALPHA = COLOR.a;
	}
	#endif
}
