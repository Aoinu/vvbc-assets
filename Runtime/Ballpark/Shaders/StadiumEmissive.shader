// Lamps, lit doorways and lenses: plain light colour from the vertex colours (stored divided by 4).
Shader "VVBC/Stadium/Emissive"
{
    Properties
    {
        _Strength ("Strength", Range(0, 20)) = 1
        [NoScaleOffset] _MainTex ("Pattern", 2D) = "white" {}
        _Beam ("Narrow beam (0 = same from every side)", Range(0, 1)) = 0
        _MinWidth ("Smallest width of a lamp strip (pixels)", Range(0, 3)) = 1
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" }
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"
            half _Strength, _Beam; float _MinWidth; sampler2D _MainTex;
            struct appdata { float4 vertex : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; float2 across : TEXCOORD1; half4 color : COLOR; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; half3 c : TEXCOORD1; UNITY_VERTEX_OUTPUT_STEREO };

            // Far lamp strips are thinner than a pixel and would break up into flickering dots.
            // They are drawn wider and darker in the same measure. across = way from the middle line of the strip to this corner.
            float Widen(inout float4 p, float2 across)
            {
                float3 o = float3(-across.x, 0, -across.y), m = p.xyz - o;
                float4 c = UnityObjectToClipPos(m), a = UnityObjectToClipPos(p.xyz), l = UnityObjectToClipPos(m + float3(o.z, 0, -o.x));
                if (dot(o, o) < 1e-8 || min(c.w, min(a.w, l.w)) < 0.5) return 1;
                float2 size = _ScreenParams.xy * 0.5, side = (a.xy / a.w - c.xy / c.w) * size, along = (l.xy / l.w - c.xy / c.w) * size;
                float pixels = 2 * abs(side.x * along.y - side.y * along.x) / max(length(along), 1e-5);
                float k = clamp(_MinWidth / max(pixels, 1e-4), 1, 8);
                p.xyz = m + o * k; return 1 / k;
            }

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                float dim = Widen(v.vertex, v.across);
                o.pos = UnityObjectToClipPos(v.vertex); o.uv = v.uv;
                half facing = saturate(dot(UnityObjectToWorldNormal(v.normal), normalize(UnityWorldSpaceViewDir(mul(unity_ObjectToWorld, v.vertex).xyz))));
                o.c = v.color.rgb * 4 * _Strength * dim * lerp(1, 0.18 + 1.3 * facing * facing * facing, _Beam);
                return o;
            }
            half4 frag(v2f i) : SV_Target { return half4(i.c * tex2D(_MainTex, i.uv).rgb, 1); }
            ENDCG
        }
    }
}
