// Low tier: a picture strip for every row of spectators and planes across the rows with the people in profile.
// UV1.x: 1 for the supporters who jump to the beat, + 2 for the planes across. Normal: direction in which the people look.
Shader "VVBC/Stadium/Crowd Strip"
{
    Properties
    {
        [NoScaleOffset] _MainTex ("Spectators (8 rows of 32 people from the front, 8 from behind)", 2D) = "clear" {}
        [NoScaleOffset] _SideTex ("People in profile (8 rows of 16)", 2D) = "clear" {}
        [NoScaleOffset] _WearTex ("Clothes of the teams (R cloth, G on it, B dark cloth, A home team)", 2D) = "black" {}
        [NoScaleOffset] _SideWearTex ("The same in profile", 2D) = "black" {}
        [Header(Clothes of the teams while the world has not handed out their colours)]
        _HomeColor ("Home: cloth", Color) = (0.976, 0.467, 0.035, 1)
        _HomeColor2 ("Home: on the cloth", Color) = (0.118, 0.106, 0.098, 1)
        _HomeDark ("Home: dark cloth", Color) = (0.118, 0.106, 0.098, 1)
        _VisitorColor ("Visitors: cloth", Color) = (0, 0.208, 0.482, 1)
        _VisitorColor2 ("Visitors: on the cloth", Color) = (1, 1, 1, 1)
        _VisitorDark ("Visitors: dark cloth", Color) = (0.059, 0.106, 0.204, 1)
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
            #include "StadiumTeamColors.cginc"
            sampler2D _MainTex, _SideTex, _WearTex, _SideWearTex; half4 _HomeColor, _HomeColor2, _HomeDark, _VisitorColor, _VisitorColor2, _VisitorDark; half _Brightness, _Motion, _Excitement; float _UdonStadiumExcitement;
            struct appdata { float4 vertex : POSITION; float2 uv : TEXCOORD0; float2 kind : TEXCOORD1; float3 normal : NORMAL; half4 color : COLOR; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; centroid half4 light : TEXCOORD1; float3 view : TEXCOORD2; half4 row : TEXCOORD3; UNITY_VERTEX_OUTPUT_STEREO };
            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex); o.uv = v.uv; o.light.rgb = v.color.rgb * v.color.rgb * 3.4 * _Brightness; // the picture was taken at light 0.8
            #if defined(USING_STEREO_MATRICES)
                float3 eye = (unity_StereoWorldSpaceCameraPos[0] + unity_StereoWorldSpaceCameraPos[1]) * 0.5; // the same people for both eyes
            #else
                float3 eye = _WorldSpaceCameraPos;
            #endif
                o.view = eye - mul(unity_ObjectToWorld, v.vertex).xyz; o.row = half4(UnityObjectToWorldNormal(v.normal), step(2, v.kind.x)); v.kind.x -= o.row.w * 2;
                int stand = (int)(v.uv.y * (o.row.w > 0.5 ? 8 : 16)) / 2; // rows of the pictures: first-base side, third-base side, home supporters, visiting supporters
                if (stand > 1) o.light.rgb *= TeamLight(stand == 2 ? StadiumTeamColor(1, TEAM_CLOTH, _HomeColor.rgb) : StadiumTeamColor(0, TEAM_CLOTH, _VisitorColor.rgb), length(o.view.xz), 0.55);
                o.light.a = saturate(v.kind.x * 0.8 + max(_Excitement, saturate(_UdonStadiumExcitement))) * _Motion;
                return o;
            }
            // jumps of about 5 cm on the common beat. person: whole numbers are the middles of the people. Between them the height changes smoothly, so that a towel in front of two people is not cut
            float Beat(float person, float row) { return frac(sin(person * 12.9898 + row * 78.233) * 43758.5); }
            float Jump(float person, float row, half power) { float k = floor(person), f = person - k; row = floor(row); return power * 0.0013 * abs(sin(_Time.y * 3.2987 + lerp(Beat(k, row), Beat(k + 1, row), f * f * (3 - 2 * f)) * 1.4)); }
            half4 frag(v2f i, half face : VFACE) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                float2 dx = ddx(i.uv) * 0.75, dy = ddy(i.uv) * 0.75, uv = i.uv; half4 t, w; bool plane = i.row.w > 0.5;
                // the person at this place (planes: from the feet to the back) and the direction to the middle of this person: the whole person comes and goes, not the feet alone
                float u = uv.x * (plane ? 16 : 32), q = u + (plane ? 0.15 : 0), who = floor(q); q -= who; who += 0.5 * (smoothstep(0.9, 1, q) + smoothstep(0, 0.1, q) - 1);
                float rows = plane ? 8 : 16, h = frac(uv.y * rows) * 2.3; float2 view = i.view.xz, vx = ddx(view), vy = ddy(view), du = float2(ddx(u), ddy(u)), dh = float2(ddx(uv.y), ddy(uv.y)) * rows * 2.3;
                float det = du.x * dh.y - du.y * dh.x; det = abs(det) < 1e-12 ? 1e-12 : det; // the view changes from one person to the next and, as the rows lean back a little, with the height h above the step
                float2 to = view + ((vx * dh.y - vy * dh.x) * (who + 0.5 - u) + (vy * du.x - vx * du.y) * (0.9 - h)) / det; float away = length(to), high = i.view.y + h; // high: camera above the feet
                half shown = smoothstep(0.54, 0.56, length(float2(away, max(max(high - 1.9, -high), 0)))); // nobody stands inside the camera
                // camera in front of or behind the row: the picture from the front, along the row: the one in profile. Both change at the same angle, so that nobody has two heads
                float turn = smoothstep(0.49, 0.51, abs(dot(to, i.row.xz)) / max(away, 0.001)); shown *= plane ? 1 - turn : turn;
                clip(shown - 0.05);
                if (plane) { uv.y -= Jump(who, uv.y * 8, i.light.a) * 2; t = tex2Dgrad(_SideTex, uv, dx, dy); w = tex2Dgrad(_SideWearTex, uv, dx, dy); }
                else
                {
                    if (face < 0) { uv = float2(-uv.x, uv.y + 0.5); dx.x = -dx.x; dy.x = -dy.x; }
                    uv.y -= Jump(uv.x * 32 - 0.5, uv.y * 16, i.light.a); t = tex2Dgrad(_MainTex, uv, dx, dy); w = tex2Dgrad(_WearTex, uv, dx, dy);
                }
                half a = saturate((t.a - 0.5) / max(fwidth(t.a), 0.0001) + 0.5) * shown; // sharp edge for alpha to coverage
                clip(a - 0.05);
                half3 homes = w.r * StadiumTeamColor(1, TEAM_CLOTH, _HomeColor.rgb) + w.g * StadiumTeamColor(1, TEAM_ON_CLOTH, _HomeColor2.rgb) + w.b * StadiumTeamColor(1, TEAM_DARK_CLOTH, _HomeDark.rgb);
                half3 guests = w.r * StadiumTeamColor(0, TEAM_CLOTH, _VisitorColor.rgb) + w.g * StadiumTeamColor(0, TEAM_ON_CLOTH, _VisitorColor2.rgb) + w.b * StadiumTeamColor(0, TEAM_DARK_CLOTH, _VisitorDark.rgb);
                return half4(t.rgb * (saturate(1 - w.r - w.g - w.b) + lerp(guests, homes, w.a)) * i.light.rgb, a);
            }
            ENDCG
        }
    }
}
