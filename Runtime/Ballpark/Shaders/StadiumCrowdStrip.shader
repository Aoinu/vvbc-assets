// Low tier: a picture strip for every row of spectators and planes across the rows with the people in profile.
// UV1.x: 1 for the supporters who jump to the beat, + 2 for the planes across. Normal: direction in which the people look.
Shader "VVBC/Stadium/Crowd Strip"
{
    Properties
    {
        [NoScaleOffset] _MainTex ("Spectators (8 rows of 32 people from the front, 8 from behind)", 2D) = "clear" {}
        [NoScaleOffset] _SideTex ("People in profile (8 rows of 16)", 2D) = "clear" {}
        _HomeColor ("Home team colour of the far supporters", Color) = (0.955, 0.45, 0.12, 1)
        _VisitorColor ("Visitors team colour of the far supporters", Color) = (0.13, 0.31, 0.74, 1)
        _Brightness ("Brightness", Range(0, 3)) = 1
        _Motion ("Motion", Range(0, 2)) = 1
        _Excitement ("Excitement", Range(0, 1)) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "TransparentCutout" "Queue" = "AlphaTest" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            AlphaToMask On
            Cull Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_instancing
            #include "StadiumCommon.cginc"
            sampler2D _MainTex, _SideTex; half4 _HomeColor, _VisitorColor; half _Brightness, _Motion, _Excitement; float _UdonStadiumExcitement;
            struct appdata { float4 vertex : POSITION; float2 uv : TEXCOORD0; float2 kind : TEXCOORD1; float3 normal : NORMAL; half4 color : COLOR; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; centroid half4 light : TEXCOORD1; float3 view : TEXCOORD2; half4 row : TEXCOORD3; UNITY_VERTEX_OUTPUT_STEREO };
            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex); o.uv = v.uv; o.light.rgb = v.color.rgb * v.color.rgb * 3.4 * _Brightness; // the picture was taken at light 0.8
                o.view = _WorldSpaceCameraPos - mul(unity_ObjectToWorld, v.vertex).xyz; o.row = half4(UnityObjectToWorldNormal(v.normal), step(2, v.kind.x)); v.kind.x -= o.row.w * 2;
                int stand = (int)(v.uv.y * (o.row.w > 0.5 ? 8 : 16)) / 2; // rows of the pictures: first-base side, third-base side, home supporters, visiting supporters
                if (stand > 1) o.light.rgb *= TeamLight(stand == 2 ? _HomeColor.rgb : _VisitorColor.rgb, length(o.view.xz), 0.55);
                o.light.a = saturate(v.kind.x * 0.8 + max(_Excitement, saturate(_UdonStadiumExcitement))) * _Motion;
                return o;
            }
            // jumps of about 5 cm on the common beat
            float Jump(float2 cell, half power) { cell = floor(cell); float r = frac(sin(cell.x * 12.9898 + cell.y * 78.233) * 43758.5); return power * 0.0013 * abs(sin(_Time.y * 3.2987 + r * 1.4)); }
            half4 frag(v2f i, half face : VFACE) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                float2 dx = ddx(i.uv) * 0.75, dy = ddy(i.uv) * 0.75, uv = i.uv; half4 t; half shown;
                half across = abs(dot(normalize(i.view.xz), i.row.xz)); // 1: camera in front of or behind the row, 0: it looks along the row
                if (i.row.w > 0.5)
                {
                    shown = 1 - smoothstep(0.38, 0.52, across); clip(shown - 0.05);
                    uv.y -= Jump(uv * float2(16, 8), i.light.a) * 2; t = tex2Dgrad(_SideTex, uv, dx, dy);
                }
                else
                {
                    shown = smoothstep(0.28, 0.42, across); clip(shown - 0.05);
                    if (face < 0) { uv = float2(-uv.x, uv.y + 0.5); dx.x = -dx.x; dy.x = -dy.x; }
                    uv.y -= Jump(uv * float2(32, 16), i.light.a); t = tex2Dgrad(_MainTex, uv, dx, dy);
                }
                half a = saturate((t.a - 0.5) / max(fwidth(t.a), 0.0001) + 0.5) * shown; // sharp edge for alpha to coverage
                clip(a - 0.05);
                return half4(t.rgb * i.light.rgb, a);
            }
            ENDCG
        }
    }
}
