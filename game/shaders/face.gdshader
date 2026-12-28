shader_type spatial;
uniform float flesh = 0.0;
#define MOUTH
varying vec3 was; varying vec3 is_;
#include "res://shaders/face.gdshaderinc"
#include "res://shaders/skin.gdshaderinc"
void vertex() { was = VERTEX; VERTEX = pull(VERTEX, COLOR); is_ = VERTEX; }
void light() {
	float d = dot(NORMAL, LIGHT), w = mix(0.0, 0.30, flesh), l = clamp((d + w) / (1.0 + w), 0.0, 1.0);
	vec3 soft = mix(vec3(l), vec3(l * 0.95 + 0.02) + vec3(0.060, 0.012, 0.004) * smoothstep(0.0, 0.25, l) * smoothstep(0.75, 0.25, l), flesh);
	float along = 1.0 - clamp(dot(VIEW,NORMAL),0.0,1.0);
	float rim = along*along*smoothstep(-0.64,0.17,d);
	soft += vec3(1.,0.79,0.60)*rim*fuzz*1.2;
	DIFFUSE_LIGHT += soft * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); float g = mix(70.0, 8.0, ROUGHNESS); SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), g) * (1.0 - ROUGHNESS) * 0.10 * SPECULAR_AMOUNT * ATTENUATION * LIGHT_COLOR * step(0.0, d);
}
