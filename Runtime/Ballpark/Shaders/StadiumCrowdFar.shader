// Far spectators: one quad per person that turns to the camera and shows a picture of the same person in the same pose.
Shader "VVBC/Stadium/Crowd Far"
{
    Properties
    {
        [NoScaleOffset] _MainTex ("Pictures (RGB, A shape)", 2D) = "clear" {}
        [NoScaleOffset] _MaskTex ("Tint (R hair or cap, G cloth, B second colour, A team)", 2D) = "black" {}
        [NoScaleOffset] _BoneTex ("Movements", 2D) = "black" {}
        [NoScaleOffset] _SlotTex ("Seats of the people", 2D) = "black" {}
        _Occupancy ("Occupied share (up to 0.9)", Range(0, 0.9)) = 0.82
        [Header(Clothes of the teams while the world has not handed out their colours)]
        _HomeColor ("Home: cloth", Color) = (0.976, 0.467, 0.035, 1)
        _HomeColor2 ("Home: on the cloth", Color) = (0.118, 0.106, 0.098, 1)
        _HomeDark ("Home: dark cloth", Color) = (0.118, 0.106, 0.098, 1)
        _HomeDark2 ("Home: on the dark cloth", Color) = (0.976, 0.467, 0.035, 1)
        _VisitorColor ("Visitors: cloth", Color) = (0, 0.208, 0.482, 1)
        _VisitorColor2 ("Visitors: on the cloth", Color) = (1, 1, 1, 1)
        _VisitorDark ("Visitors: dark cloth", Color) = (0.059, 0.106, 0.204, 1)
        _VisitorDark2 ("Visitors: on the dark cloth", Color) = (0.553, 0.722, 1, 1)
        _Brightness ("Brightness", Range(0, 3)) = 1
        [Toggle] _Still ("Do not move", Float) = 0
        _Tempo ("Speed of the movements", Range(0, 2)) = 1
        _Excitement ("Excitement", Range(0, 1)) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "TransparentCutout" "Queue" = "AlphaTest" "DisableBatching" = "True" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            AlphaToMask On
            Cull Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment far
            #pragma target 4.5
            #pragma multi_compile_instancing
            #include "StadiumCrowd.cginc"

            sampler2D _MaskTex; float _Still;
            #define FAR_GAIN float2(1.09, 1.2) // sitting, standing: the pictures were taken mostly on the shaded side, with this a stand is as bright as with the 3D people
            struct appdata { float4 vertex : POSITION; float2 corner : TEXCOORD0; float2 slot : TEXCOORD1; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2p
            {
                float4 pos : SV_POSITION; float2 uv : TEXCOORD0;
                nointerpolation half3 hair : TEXCOORD1; nointerpolation half3 cloth : TEXCOORD2; nointerpolation half3 cloth2 : TEXCOORD3; nointerpolation half3 team : TEXCOORD4; nointerpolation half3 light : TEXCOORD5;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            v2p vert(appdata v)
            {
                v2p o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2p, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = float4(0, 0, -2, 1);
                Person q = LoadPerson(v.slot.x); int slot = q.id % 64; SlotData s;
                if (!LoadSlot(slot, s) || s.rank > _Occupancy) return o;
                Stand(s, q);
                int pose = kStill[q.id];
                if (_Still < 0.5)
                {
                    int clip; float frame, chance; Movement(s, q, clip, frame, chance);
                    pose = (int)round(_BoneTex.Load(int3(FAR_POSE_COL + q.persona / 4, clip * CLIP_ROWS + (int)frame, 0))[q.persona % 4]);
                }
                #if defined(USING_STEREO_MATRICES)
                    float3 eye = (unity_StereoWorldSpaceCameraPos[0] + unity_StereoWorldSpaceCameraPos[1]) * 0.5; // the same picture for both eyes
                #else
                    float3 eye = _WorldSpaceCameraPos;
                #endif
                // in the frame of the block, which is only turned about the vertical
                float3 at = s.position; float3 to = mul(eye - mul(unity_ObjectToWorld, float4(at.x, at.y / s.stretch, at.z, 1)).xyz, (float3x3)unity_ObjectToWorld); to.y = 0; float away = length(to); to /= max(away, 0.001);
                float2 look; sincos(s.yaw, look.x, look.y); float ahead = to.x * look.x + to.z * look.y, aside = to.x * look.y - to.z * look.x;
                int view = (int)round(atan2(abs(aside), ahead) * 1.2732395); // steps of 45 degrees
                bool up = q.persona >= STANDING_FROM; float h = up || q.star >= 0 ? FAR_HEIGHT.y : FAR_HEIGHT.x, size = CROWD_SIZE(s); float3 right = float3(-to.z, 0, to.x);
                float3 p = at + (right * (v.corner.x - 0.5) * h * FAR_ASPECT + float3(0, (up ? FAR_BOTTOM.y : FAR_BOTTOM.x) + v.corner.y * h, 0)) * size + to * 0.2 * saturate(ahead); p.y /= s.stretch;
                o.pos = UnityObjectToClipPos(float4(p, 1));
                float2 c = v.corner; if (aside < 0) c.x = 1 - c.x;
                int cell = q.origin % 64 + ((q.origin / 64 * 5 + view) * FAR_POSES + pose) * 64;
                if (q.star >= 0) cell = FAR_STARS + (q.star * 2 + up) * FAR_STAR + kFewAt[view].x + min(kFew[q.persona * FAR_POSES + pose], kFewAt[view].y - 1); // characters have a picture for some of the poses only
                o.uv = (float2(cell % 64, cell / 64) + c) * FAR_CELL;
                o.light = PersonLight(s, 1) * (up ? FAR_GAIN.y : FAR_GAIN.x); o.team = Colours(s, q, KIND_TEAM, 0).a;
                Dress d = Colours(s, q, q.cap ? KIND_CAP : KIND_HAIR, 0); o.hair = q.cap ? d.a : lerp(d.b, d.a, 0.8); // the hair under a cap belongs to the person and is part of the picture
                d = Colours(s, q, q.shirt ? KIND_SHIRT : KIND_TOP, 0); o.cloth = d.a; o.cloth2 = d.b;
                if (q.shirt) { o.cloth2 = s.team > 0.5 && d.dyed ? d.fill : d.a; if (!d.dyed) o.cloth = s.team > 0.5 ? (half3)WHITE_INK : lerp(WHITE_INK, d.a, 0.5); }
                if (q.star >= 0 && s.team > 0.5 && d.dyed) { o.cloth = d.fill; o.cloth2 = d.a; } // the pictures of the characters mark a coloured shirt as B and what stands on it as G
                return o;
            }

            half4 far(v2p i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                float2 dx = ddx(i.uv) * 0.75, dy = ddy(i.uv) * 0.75; half4 t = tex2Dgrad(_MainTex, i.uv, dx, dy);
                half a = saturate((t.a - 0.5) / max(fwidth(t.a), 0.0001) + 0.5); clip(a - 0.05); // sharp edge for alpha to coverage
                half4 m = tex2Dgrad(_MaskTex, i.uv, dx, dy);
                half3 tint = saturate(1 - m.r - m.g - m.b - m.a) + m.r * i.hair + m.g * i.cloth + m.b * i.cloth2 + m.a * i.team;
                return half4(t.rgb * tint * i.light, a);
            }
            ENDCG
        }
    }
}
