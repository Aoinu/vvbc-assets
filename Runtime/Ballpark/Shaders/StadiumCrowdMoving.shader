// Spectators that move. The meshes are skinned with two bones per vertex; the movements come from a texture, so the CPU has nothing to do for them.
Shader "VVBC/Stadium/Crowd Moving"
{
    Properties
    {
        [NoScaleOffset] _MainTex ("Faces, hair and clothes (RGB, A tint code)", 2D) = "white" {}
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
        _Tempo ("Speed of the movements", Range(0, 2)) = 1
        _Excitement ("Excitement", Range(0, 1)) = 0
        [Toggle] _Still ("Do not move (front rows)", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry" "DisableBatching" = "True" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 4.5
            #pragma multi_compile_instancing
            #include "StadiumCrowd.cginc"

            float _Still;
            struct appdata
            {
                float4 vertex : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0;
                float2 slot : TEXCOORD1;  // person + shadow, kind + 16 * picture
                float2 bones : TEXCOORD2; // first + 32 * second bone, share of the first one
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = float4(0, 0, -2, 1);
                Person q = LoadPerson(v.slot.x); int slot = q.id % 64; SlotData s;
                if (!LoadSlot(slot, s) || s.rank > _Occupancy) return o;
                Stand(s, q); int clip; float frame, chance;
                if (_Still > 0.5 && q.id > 127) { int row = kFrontStill[q.id - 128]; clip = row / CLIP_ROWS; frame = row % CLIP_ROWS; chance = Hash1(q.id * 7.1 + 5); }
                else Movement(s, q, clip, frame, chance);
                float3 p = v.vertex.xyz - SlotTemplate(slot), n = v.normal;
                Skin(v.bones, q.figure, clip * CLIP_ROWS + frame, p, n);
                float2 face = Expression(clip, chance);
                if (_Still < 0.5 && frac(_Time.y * 0.21 + s.hue * 7) < 0.03 && fmod(face.x, 2) < 0.5) face.x = 1; // blink
                Finish(s, q, v.slot, v.uv, p, n, face, o);
                return o;
            }
            ENDCG
        }
    }
}
