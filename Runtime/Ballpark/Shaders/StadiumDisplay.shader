// LED screens, ribbon displays and lit advertising boards. Swap the picture by replacing the texture of the material.
Shader "VVBC/Stadium/Display"
{
    Properties
    {
        _MainTex ("Picture", 2D) = "black" {}
        _Color ("Tint", Color) = (1, 1, 1, 1)
        _Emission ("Brightness", Range(0, 6)) = 1
        _Scroll ("Scroll per second (x, y)", Vector) = (0, 0, 0, 0)
        _Steps ("Scroll steps (0 = smooth)", Float) = 0
        _LedCount ("LED dots over the picture (x, y), 0 = none", Vector) = (0, 0, 0, 0)
        _Gloss ("Reflection of the front", Range(0, 1)) = 0.25
        [Toggle] _AlphaClip ("Transparent ground (blend values as in MT_OutfieldAd_L1)", Float) = 0
        _Src ("Source blend (1 = solid, 5 = alpha)", Float) = 1
        _Dst ("Target blend (0 = solid, 10 = 1 - alpha)", Float) = 0
        _ZWrite ("Depth write (1 = solid, 0 = transparent ground)", Float) = 1
        [Enum(UnityEngine.Rendering.CullMode)] _Cull ("Cull", Float) = 2
        _Offset ("Depth offset", Float) = -1
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry+5" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            Cull [_Cull]
            Offset [_Offset], [_Offset]
            Blend [_Src] [_Dst], One OneMinusSrcAlpha
            ZWrite [_ZWrite]
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #include "StadiumCommon.cginc"

            sampler2D _MainTex; float4 _MainTex_ST, _MainTex_TexelSize, _Scroll, _LedCount;
            half4 _Color; half _Emission, _Gloss, _AlphaClip; float _Steps;

            struct appdata { float4 vertex : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; float3 world : TEXCOORD1; half3 normal : TEXCOORD2; UNITY_VERTEX_OUTPUT_STEREO };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.world = mul(unity_ObjectToWorld, v.vertex).xyz; o.pos = mul(UNITY_MATRIX_P, float4(UnityWorldToViewPos(o.world), 1)); /* exact depth far from the origin (clubhouse) */ o.normal = UnityObjectToWorldNormal(v.normal);
                float2 s = _Scroll.xy * _Time.y;
                if (_Steps > 0) s = floor(s * _Steps) / _Steps;
                o.uv = TRANSFORM_TEX(v.uv, _MainTex) + frac(s);
                return o;
            }

            half4 frag(v2f i, bool front : SV_IsFrontFace) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half4 t = tex2D(_MainTex, i.uv) * _Color;
                half3 c = t.rgb * _Emission;
                if (_LedCount.x > 0)
                {
                    // round dots close to the screen, fading to a plain picture before they would flicker
                    float2 g = i.uv * _LedCount.xy; float w = max(max(fwidth(g.x), fwidth(g.y)), 1e-5);
                    float k = saturate(1.6 - w * 4);
                    if (k > 0)
                    {
                        half3 cell = tex2Dlod(_MainTex, float4((floor(g) + 0.5) / _LedCount.xy, 0, 0)).rgb * _Color.rgb * _Emission;
                        float r = length(frac(g) - 0.5); half dot_ = smoothstep(0.46, 0.46 - max(w, 0.08), r);
                        c = lerp(c, cell * dot_ * 1.75 + 0.004, k);
                    }
                }
                half3 n = normalize(i.normal) * (front ? 1 : -1); float3 V = normalize(_WorldSpaceCameraPos - i.world);
                half f = 0.03 + 0.5 * pow(1 - saturate(dot(n, V)), 5);
                c += ProbeSpecular(reflect(-V, n), 0.35) * f * _Gloss;
                half a = 1;
                if (_AlphaClip > 0.5)
                {
                    // letters: a sharp edge of one pixel close to the picture, the filtered picture itself far away
                    float2 q = i.uv * _MainTex_TexelSize.zw; float texels = max(length(ddx(q)), length(ddy(q)));
                    a = lerp(saturate((t.a - 0.5) / max(fwidth(t.a), 1e-3) + 0.5), t.a, saturate(texels * 1.5 - 0.75));
                }
                return half4(c, a);
            }
            ENDCG
        }
    }
}
