// Shared code of the stadium shaders.
#ifndef VVBC_STADIUM_COMMON
#define VVBC_STADIUM_COMMON

#include "UnityCG.cginc"

// Seats and spectators: one mesh holds many copies of a figure, a float texture places every copy.
// The transform of a block carries its number: scale.y / scale.x = 1 + block / SLOT_QUANTUM.
#ifndef SLOT_ROW // the grid of the seats; the spectators bring their own (StadiumCrowdData.cginc)
#define SLOT_ROW 16
#define SLOT_PITCH 0.62
#define SLOT_DEPTH 0.86
#define SLOT_RISE 0.50
#define SLOT_QUANTUM 1024
#endif

Texture2D<float4> _SlotTex;

struct SlotData
{
    float3 position;   // inside the block, metres
    float yaw;
    float eUp, eFront; // light on an upward and on a field-facing surface
    float deck;        // 0 premium, 1-2 lower, 3 upper, 4-5 outfield
    float rank;        // seats with a rank below the occupancy are taken
    float team;        // 0 neutral, 1 home, 2 visitors
    float hue;
    float number;
    float cheer;
    float stretch;
};

float3 SlotTemplate(int slot)
{
    int row = slot / SLOT_ROW;
    return float3(-((slot - row * SLOT_ROW) - (SLOT_ROW - 1) * 0.5) * SLOT_PITCH, row * SLOT_RISE, -row * SLOT_DEPTH);
}

bool LoadSlot(int slot, out SlotData s)
{
    float3 cx = float3(unity_ObjectToWorld._m00, unity_ObjectToWorld._m10, unity_ObjectToWorld._m20);
    float3 cy = float3(unity_ObjectToWorld._m01, unity_ObjectToWorld._m11, unity_ObjectToWorld._m21);
    s = (SlotData)0;
    s.stretch = length(cy) / max(length(cx), 1e-6);
    int block = (int)round((s.stretch - 1) * SLOT_QUANTUM);
    float4 a = _SlotTex.Load(int3(slot, block * 3, 0));
    float4 b = _SlotTex.Load(int3(slot, block * 3 + 1, 0));
    float4 c = _SlotTex.Load(int3(slot, block * 3 + 2, 0));
    s.position = a.xyz; s.yaw = a.w;
    s.eUp = b.x; s.eFront = b.y; s.deck = b.z; s.rank = b.w;
    s.team = c.x; s.hue = c.y; s.number = c.z; s.cheer = c.w;
    return a.w > -50;
}

float3 RotateYaw(float3 p, float2 sc) // sc = (sin, cos)
{
    return float3(p.x * sc.y + p.z * sc.x, p.y, p.z * sc.y - p.x * sc.x);
}

float Hash1(float n) { return frac(sin(n * 127.1 + 11.7) * 43758.5453); }

// Light on a normal given in the frame of the seat: x sideways, y up, z towards the field.
half SlotLight(half3 n, half eUp, half eFront)
{
    half3 q = n * n;
    half up = n.y > 0 ? eUp : eUp * 0.22;
    half front = n.z > 0 ? eFront : eUp * 0.42;
    return q.y * up + q.z * front + q.x * lerp(eUp, eFront, 0.5) * 0.72;
}

// From far away skin and hair wash out the colour of a stand: the light of the fans turns towards the colour of their team, most of all in the stands of the supporters.
half3 TeamLight(half3 team, float away, half share)
{
    // a dark team tints less and takes away some light: otherwise brown turns pink, black grey and dark green turquoise
    half dark = clamp(sqrt(dot(team, half3(0.3, 0.59, 0.11)) / 0.12), 0.35, 1), k = saturate((away - 35) / 65) * share * (0.4 + 0.6 * dark);
    half3 c = lerp(half3(1, 1, 1), sqrt(team / max(max(team.r, max(team.g, team.b)), 0.001)), k);
    return c / dot(c, half3(0.3, 0.59, 0.11)) * lerp(1, dark, k);
}

half3 ProbeSpecular(float3 r, half roughness)
{
    half4 e = UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0, r, roughness * 6);
    return DecodeHDR(e, unity_SpecCube0_HDR);
}

#endif
