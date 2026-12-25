// Membrane roof seen from inside. Vertex colours hold the baked light; UV counts cable panels.
Shader "VVBC/Stadium/Roof"
{
    Properties
    {
        _Color ("Membrane", Color) = (0.80, 0.81, 0.82, 1)
        _Brightness ("Brightness", Range(0, 3)) = 1
        _Welds ("Weld seams per panel", Float) = 5
        _CableDark ("Cable shadow", Range(0, 1)) = 0.45
        _Glow ("Light through the membrane (day)", Color) = (0, 0, 0, 1)
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            Cull Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_instancing
            #include "StadiumCommon.cginc"
            half4 _Color, _Glow; half _Brightness, _Welds, _CableDark;
            struct appdata { float4 vertex : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; half4 color : COLOR; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; centroid half3 light : TEXCOORD1; UNITY_VERTEX_OUTPUT_STEREO };
            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex); o.uv = v.uv; o.light = v.color.rgb;
                return o;
            }
            // line of the given half width (in UV) that keeps its average when it gets thinner than a pixel
            half Line(float x, float w)
            {
                float f = max(fwidth(x), 1e-5), d = abs(frac(x + 0.5) - 0.5), k = max(w, f * 0.75);
                return (1 - smoothstep(k * 0.5, k * 0.5 + f, d)) * saturate(w / k);
            }
            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half3 l = i.light * i.light * 2 * _Brightness;
                float2 id = floor(i.uv); half tone = 0.965 + 0.07 * frac(sin(dot(id, float2(12.9898, 78.233))) * 43758.5);
                bool turn = frac((id.x + id.y) * 0.5) > 0.25; float s = turn ? i.uv.x : i.uv.y;
                half weld = Line(s * _Welds, 0.05);
                half cable = max(Line(i.uv.x, 0.022), Line(i.uv.y, 0.022));
                float2 e = min(frac(i.uv), 1 - frac(i.uv)); half edge = exp(-min(e.x, e.y) * 14);
                half3 c = _Color.rgb * tone * (1 - weld * 0.14) * (1 - edge * 0.16);
                c = lerp(c, c * (1 - _CableDark), cable);
                return half4(c * l + _Glow.rgb * c, 1);
            }
            ENDCG
        }
    }
}
