// Camera wells, dugouts, the corridors behind them and the bullpen doors. One material draws everything: a texture array holds the
// surfaces, the vertex colour is the colour of the part and a texture on the second UV set holds the baked light, so the scene's
// lightmap is not used.
// UV0: tiles of the surface. UV1: baked light. UV2: x = slice of the array, y = metallic. Colour: RGB = square root of the albedo,
// A = smoothness factor / 2.
Shader "VVBC/Stadium/Fittings"
{
    Properties
    {
        [NoScaleOffset] _SurfaceTex ("Normal (RG), detail (B), smoothness (A)", 2DArray) = "" {}
        [NoScaleOffset] _LightTex ("Baked light (second UV set)", 2D) = "white" {}
        _LightRange ("Range of the baked light", Float) = 4
        _Brightness ("Brightness", Range(0, 3)) = 1
        _NormalStrength ("Normal strength", Range(0, 2)) = 1
        _Reflection ("Reflection strength", Range(0, 2)) = 1
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma require 2darray
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"

            UNITY_DECLARE_TEX2DARRAY(_SurfaceTex);
            sampler2D _LightTex;
            half _LightRange, _Brightness, _NormalStrength, _Reflection;

            // Slices 12, 13, 16 and 17 are pictures (signs, faces of the electrical boxes): values above the colour of the part turn white.
            #define IS_PICTURE(slice) (abs(abs((slice) - 14.5) - 2) < 1)

            struct appdata
            {
                float4 vertex : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; float2 uv1 : TEXCOORD1; float2 surface : TEXCOORD2; half4 color : COLOR;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct v2f
            {
                float4 pos : SV_POSITION; float2 uv : TEXCOORD0; centroid float2 uv1 : TEXCOORD1; float3 world : TEXCOORD2; half3 normal : TEXCOORD3;
                nointerpolation half4 color : TEXCOORD4; nointerpolation half2 surface : TEXCOORD5;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex);
                o.world = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.normal = UnityObjectToWorldNormal(v.normal);
                o.uv = v.uv; o.uv1 = v.uv1;
                o.color = half4(v.color.rgb * v.color.rgb, v.color.a * 2);
                o.surface = half2(round(v.surface.x), v.surface.y);
                return o;
            }

            // Reflection probe; the probes of the dugouts are corrected for their box.
            half3 Probe(float3 r, float3 world, half roughness)
            {
                if (unity_SpecCube0_ProbePosition.w > 0)
                {
                    float3 t = (r > 0 ? unity_SpecCube0_BoxMax.xyz - world : unity_SpecCube0_BoxMin.xyz - world) / (abs(r) < 1e-4 ? 1e-4 : r);
                    r = world - unity_SpecCube0_ProbePosition.xyz + r * max(min(min(t.x, t.y), t.z), 0);
                }
                half4 e = UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0, r, roughness * (1.7 - 0.7 * roughness) * 6);
                return DecodeHDR(e, unity_SpecCube0_HDR);
            }

            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half4 t = UNITY_SAMPLE_TEX2DARRAY(_SurfaceTex, float3(i.uv, i.surface.x));
                half3 light = tex2D(_LightTex, i.uv1).rgb * (_LightRange * _Brightness);

                half detail = 2 * t.b * t.b;
                half picture = IS_PICTURE(i.surface.x);
                half3 albedo = i.color.rgb * lerp(detail, min(detail, 1), picture) + picture * max(detail - 1, 0) * 0.8;
                half metallic = i.surface.y;
                half smooth = saturate(t.a * i.color.a);

                // tangent frame from the screen derivatives of the UV
                half3 n = normalize(i.normal);
                float3 dp1 = ddx(i.world), dp2 = ddy(i.world); float2 du1 = ddx(i.uv), du2 = ddy(i.uv);
                float3 p1 = cross(dp2, n), p2 = cross(n, dp1);
                float3 T = p1 * du1.x + p2 * du2.x, B = p1 * du1.y + p2 * du2.y;
                float im = rsqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
                half2 xy = (t.xy * 2 - 1) * _NormalStrength;
                half3 nm = normalize(T * im * xy.x + B * im * xy.y + n);

                // The baked light has no direction: most of it comes from above and from the field.
                half3 toField = normalize(float3(-i.world.x, 14, -46 - i.world.z));
                half3 L = normalize(n + half3(0, 0.75, 0) + toField * (0.7 * saturate(dot(n, toField) + 0.4)));
                half shade = saturate(dot(nm, L)) / max(dot(n, L), 0.3);

                float3 V = normalize(_WorldSpaceCameraPos - i.world);
                half nv = saturate(dot(nm, V));
                half3 f0 = lerp(half3(0.04, 0.04, 0.04), albedo, metallic);
                half rough = 1 - smooth;
                // environment BRDF (Karis)
                half4 k = rough * half4(-1, -0.0275, -0.572, 0.022) + half4(1, 0.0425, 1.04, -0.04);
                half a = min(k.x * k.x, exp2(-9.28 * nv)) * k.x + k.y;
                half3 spec = f0 * (a * -1.04 + k.z) + (a * 1.04 + k.w);
                half open = saturate(dot(light, half3(0.45, 0.9, 0.3))); // no reflections in dark corners
                half3 c = albedo * (1 - metallic) * light * shade;
                // A probe misses what stands next to a part: rough metal mirrors the light around it as well.
                half3 mirror = lerp(Probe(reflect(-V, nm), i.world, rough) * open, light, 0.25 + 0.5 * rough);
                c += mirror * spec * _Reflection;
                return half4(c, 1);
            }
            ENDCG
        }
    }
    Fallback "VertexLit"
}
