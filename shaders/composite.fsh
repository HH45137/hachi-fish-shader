#version 120

// This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

uniform sampler2D colortex0;
uniform sampler2D colortex2;

varying vec4 color;
varying vec2 coord0;

const bool colortex2Clear = false;

// ---------------------- Shadow ----------------------
#include "settings.glsl"

uniform sampler2D depthtex0;
uniform sampler2D shadowtex0;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;

const int shadowMapResolution = 8192;

float in_shadow(float depth) {
#if SHADOWS == 0
    return 1.0f;
#endif

    vec3 clip_space = vec3(coord0, depth) * 2.0f - 1.0f;
    vec4 view_w = gbufferProjectionInverse * vec4(clip_space, 1.0f);
    vec3 view = view_w.xyz / view_w.w;
    vec4 world = gbufferModelViewInverse * vec4(view, 1.0f);
    vec4 shadow_space = shadowProjection * shadowModelView * world;
    vec3 sample_coords = shadow_space.xyz * 0.5f + 0.5f;

    // Only shadow maping
    // float final = step(sample_coords.z - 0.0001f, texture2D(shadowtex0, sample_coords.xy).r);

    // PCF soft shadow
    float final = 0.0;
    float radius = 1.5 / float(shadowMapResolution);
    for(int x = -1; x <= 1; x++) {
        for(int y = -1; y <= 1; y++) {
            vec2 offset = vec2(x, y) * radius;
            float mapDepth = texture2D(shadowtex0, sample_coords.xy + offset).r;
            final += step(sample_coords.z - 0.0001f, mapDepth);
        }
    }
    final /= 9.0;

    return final;
}
// ----------------------------------------------------

void main()
{
    float temporalData = 0.0;
    vec3 temporalColor = texture2D(colortex2, coord0).rgb;
    float depth = texture2D(depthtex0, coord0).r;
    vec3 albedo = texture2D(colortex0, coord0).rgb;
    vec3 diffuse = albedo;

    if (depth != 1.0f && in_shadow(depth) == 0.0f) {
        diffuse = albedo * 0.7f;
    }

    /*DRAWBUFFERS:12*/
    gl_FragData[0] = vec4(diffuse, 1.0f);
    gl_FragData[1] = vec4(temporalColor, temporalData);
}
