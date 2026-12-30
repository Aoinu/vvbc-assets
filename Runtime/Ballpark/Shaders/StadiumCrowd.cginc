// Shared code of the spectators: who sits on a seat, what the person does and wears, and the light on it.
// Upgrade NOTE: excluded shader from OpenGL ES 2.0 because it uses non-square matrices
#pragma exclude_renderers gles
#ifndef VVBC_STADIUM_CROWD
#define VVBC_STADIUM_CROWD

#include "StadiumCrowdData.cginc"
#include "StadiumCommon.cginc"
#include "StadiumTeamColors.cginc"

sampler2D _MainTex;
Texture2D<float4> _BoneTex;
SamplerState sampler_CrowdLinearClamp;
half4 _HomeColor, _HomeColor2, _HomeDark, _HomeDark2, _VisitorColor, _VisitorColor2, _VisitorDark, _VisitorDark2; // only while the world has not handed out the colours of the teams
float _Occupancy, _Excitement, _Tempo;
half _Brightness;
float _UdonStadiumExcitement; // optional global, set with VRCShader.SetGlobalFloat

#ifndef CROWD_SIZE
#define CROWD_SIZE(s) (0.96 + 0.08 * Hash1(s.hue * 23.9 + 6)) // height of a person
#endif
#ifndef CROWD_VIEW
#define CROWD_VIEW(world) (_WorldSpaceCameraPos - world)
#endif

// Kinds of surfaces (UV1.y of the meshes = kind + 16 * number of the picture), numbered as in people.py
#define KIND_FACE 0
#define KIND_HAIR 1
#define KIND_TOP 2
#define KIND_BOTTOM 3
#define KIND_ACCENT 4
#define KIND_LEGS 5
#define KIND_SHOES 6
#define KIND_TEAM 7
#define KIND_TWIN 8       // things with a picture for the home team, the visitors and people without a team
#define KIND_SHIRT 9
#define KIND_LINE 10      // outlines: the surface turned inside out and moved outwards
#define KIND_LINE_HAIR 11
#define KIND_CAP 12
#define KIND_MARK 13
#define KIND_LINE_SKIN 14
#define KIND_HAIR2 15     // second colour of the hair, only characters have one

// Columns of kStarColour
#define STAR_SKIN 0
#define STAR_SKIN_LINE 1
#define STAR_HAIR 2
#define STAR_SHINE 3
#define STAR_HAIR_LINE 4
#define STAR_HAIR2 5
#define STAR_SHINE2 6
#define STAR_EYES 7
#define STAR_BOTTOM 8
#define STAR_BOTTOM2 9
#define STAR_ACCENT 10
#define STAR_SHOES 11
#define STAR_SOCKS 12

// How the picture of a surface is used
#define PAINT_TINT 0      // alpha 1: first colour, 0.5: as painted, 0: second colour
#define PAINT_HAIR 1      // alpha blends from the shine to the colour of the hair
#define PAINT_MARK 2      // alpha is the distance to the edge of a letter
#define PAINT_PRINT 3     // as 0, with a print on the chest and a number on the back
#define PAINT_LINE 4      // one colour

struct Person
{
    int id;      // 0-255, the same in every block; from 192 on the people 128-191 (front rows), standing
    int origin;  // whose hair and far pictures the person has
    int star;    // number of the character, -1 for everybody else
    int persona; // what the person does
    int figure;  // 0 woman, 1 young man, 2 grown-up man
    int look;    // packed colours
    bool shirt;  // wears the shirt of the team on a seat of its fans
    bool cap;
};

// slot: number of the person, in its fraction the shadow of the vertex
Person LoadPerson(float slot)
{
    Person q; q.id = (int)(slot + 0.001); int who = kWho[q.id]; q.look = kLook[q.id];
    int from = q.id < 128 ? q.id : kFront[q.id - 128]; q.star = from - 1000; q.origin = from; if (q.star < 0) q.star = -1; else q.origin = q.id;
    q.persona = who % 16; q.figure = who / 16 % 4; q.shirt = who / 64 % 2 == 1; q.cap = who >= 128;
    return q;
}

// The people of the front rows stand in the outfield like the supporters around them.
void Stand(SlotData s, inout Person q) { if (q.id > 127 && q.id < 192 && s.deck > 3.5) q = LoadPerson(q.id + 64); }

// What a person does now: number of the movement and time inside it (0 to 64). Everything follows from the chance value of the seat, therefore near and far versions agree.
void Movement(SlotData s, Person q, out int clip, out float frame, out float chance)
{
    bool squad = q.persona >= SQUAD_FROM; // people with cheering bats or towels and the supporters keep the common beat
    float own = Hash1(s.hue * 57.3 + 2), x = _Time.y * 0.2625 * _Tempo + own * (squad ? 0.012 : 1), turn = floor(x); // 8 beats at 126 per minute
    frame = (x - turn) * CLIP_FRAMES;
    chance = Hash1(s.hue * 31.7 + turn * 0.173);
    float pick = squad && Hash1(s.hue * 11.9 + turn * 0.37) < 0.7 ? Hash1(turn * 0.731 + s.team * 5.3 + q.persona) : Hash1(s.hue * 77.7 + turn * 0.519);
    float excite = max(_Excitement, saturate(_UdonStadiumExcitement));
    int i = (int)(pick * 5.999);
    clip = chance < excite * (0.6 + 0.5 * s.cheer) ? kLively[q.persona * 3 + i / 2] : kCalm[q.persona * 6 + i];
}

// Pictures of the eyes (x) and of the mouth (y) during a movement: 0 calm, 1 smile with closed eyes, 2 cheering, 3 laughing with closed eyes. Most people keep their eyes open when they smile or laugh.
float2 Expression(int clip, float chance)
{
    int f = kFace[clip];
    if (f == 0) return chance > 0.95 ? float2(3, 3) : chance > 0.90 ? float2(1, 1) : chance > 0.80 ? float2(2, 3) : chance > 0.60 ? float2(0, 1) : float2(0, 0);
    if (f == 1) return chance > 0.72 ? float2(1, 1) : float2(0, 1);
    if (f == 3) return chance > 0.60 ? float2(3, 3) : float2(2, 3);
    return f;
}

float3x4 BoneMatrix(int bone, float row)
{
    float2 d = float2(1.0 / BONE_COLS, 1.0 / BONE_LINES), uv = float2((bone * 3 + 0.5) * d.x, (row + 0.5) * d.y);
    return float3x4(_BoneTex.SampleLevel(sampler_CrowdLinearClamp, uv, 0), _BoneTex.SampleLevel(sampler_CrowdLinearClamp, uv + float2(d.x, 0), 0), _BoneTex.SampleLevel(sampler_CrowdLinearClamp, uv + float2(2 * d.x, 0), 0));
}

// bones: x = first + 32 * second bone, y = share of the first one
void Skin(float2 bones, int figure, float row, inout float3 p, inout float3 n)
{
    int code = (int)round(bones.x), base = figure * BONES;
    float3x4 m = BoneMatrix(base + code % 32, row);
    if (bones.y < 0.998) m = m * bones.y + BoneMatrix(base + code / 32, row) * (1 - bones.y);
    p = mul(m, float4(p, 1)); n = mul((float3x3)m, n);
}

int Pick(float seed, int count) { return (int)(Hash1(seed) * (count - 0.001)); }

// Colours of a surface and how its picture is used
struct Dress { int paint, picture, print, digits; half3 a, b, fill, edge; bool dyed; }; // dyed: the cloth of the shirt has the first colour, otherwise it is white

// The clothes of a team: cloth in its main colour, what stands on it, dark cloth, what stands on that.
struct Wear { half3 cloth, on, dark, ondark; bool bright; }; // bright: dark letters on the cloth (a yellow, orange, sky or white team)

Wear TeamWear(bool home)
{
    Wear w; int t = home ? 1 : 0;
    w.cloth = StadiumTeamColor(t, TEAM_CLOTH, home ? _HomeColor.rgb : _VisitorColor.rgb); w.on = StadiumTeamColor(t, TEAM_ON_CLOTH, home ? _HomeColor2.rgb : _VisitorColor2.rgb);
    w.dark = StadiumTeamColor(t, TEAM_DARK_CLOTH, home ? _HomeDark.rgb : _VisitorDark.rgb); w.ondark = StadiumTeamColor(t, TEAM_ON_DARK_CLOTH, home ? _HomeDark2.rgb : _VisitorDark2.rgb);
    w.bright = dot(w.on, half3(0.3, 0.59, 0.11)) < 0.2; return w;
}

// 5: letters on white, 6: their outline
half3 Ink(int code, Wear w)
{
    return code == 0 || code == 6 ? w.cloth : code == 1 ? w.on : code == 2 ? (half3)WHITE_INK : code == 3 ? w.dark : code == 4 ? w.ondark : w.bright ? w.dark : w.cloth;
}

half3 StarColour(half3 c, half3 team) { return c.r < 0 ? team : c; } // a character wears it in the cloth of the team

// Hair, eyes and clothes depend on the seat; skin, trousers, socks and shoes belong to the person.
Dress Colours(SlotData s, Person q, int kind, int picture)
{
    Dress d; d.paint = PAINT_TINT; d.picture = picture; d.print = d.digits = -1; d.a = d.b = d.fill = d.edge = 1; d.dyed = true;
    int side = (int)(s.team + 0.5), skin = q.look % 8, eyes = q.look / 64 % 4, bottom = q.look / 256 % 16, wardrobe = eyes == 2 ? 16 : 0; // side: 0 no team, 1 home, 2 visitors
    int hair = q.look / 8 % 8 * 16 + Pick(q.cap ? q.origin * 1.73 + 4 : s.hue * 173.3 + 4, 16);
    int c = Pick(s.hue * 13.1 + 1, 16); half3 cloth = kCloth[wardrobe + c], cloth2 = kCloth[wardrobe + (c + 1 + Pick(s.hue * 91.9 + 3, 15)) % 16];
    Wear w = TeamWear(side == 1); half3 team = side == 0 ? kAccent[Pick(s.hue * 29.7 + 5, 8)] : w.cloth, second = side == 0 ? cloth2 : w.on;
    if (kind == KIND_FACE) { d.a = kSkin[skin]; d.b = kEyes[eyes * 8 + Pick(s.hue * 211.1 + 9, 8)]; }
    else if (kind == KIND_LEGS) { d.a = kSkin[skin]; d.b = kSocks[q.look / 524288 % 8]; }
    else if (kind == KIND_HAIR) { d.paint = PAINT_HAIR; d.a = kHair[hair]; d.b = kHairShine[hair]; }
    else if (kind == KIND_BOTTOM) { d.a = kBottom[bottom]; d.b = kBottom[(bottom + 5) % 16]; }
    else if (kind == KIND_ACCENT) d.a = kAccent[q.look / 4096 % 16];
    else if (kind == KIND_SHOES) d.a = kShoes[q.look / 65536 % 8];
    else if (kind == KIND_TEAM) { d.a = team; d.b = second; }
    else if (kind == KIND_TWIN) { d.a = team; d.b = second; d.picture += side == 0; }
    else if (kind == KIND_CAP || kind == KIND_MARK) // caps in the main colour, on their front a white ball with seams in the colour of the cap; on a bright cap the seams and a rim are dark
    {
        d.a = side == 0 ? cloth : team; d.b = side == 0 ? team : second;
        if (kind == KIND_MARK) { bool pale = side == 0 ? dot(cloth, half3(0.3, 0.59, 0.11)) > 0.25 : w.bright; d.paint = PAINT_MARK; d.b = pale ? (half3)BLACK_INK : d.a; d.edge = d.b; }
    }
    else if (kind == KIND_SHIRT && side > 0)
    {
        float r = Hash1(s.hue * 41.3 + 8); int k = 0; [unroll] for (int j = 0; j < SHIRTS - 1; j++) k += r > kShirtUpTo[j];
        if (q.star >= 0) k = kStar[q.star].x;
        int4 v = kShirt[k]; d.paint = PAINT_PRINT; d.dyed = v.w > 0; d.picture = v.x; d.print = v.y; d.digits = q.star < 0 ? (int)round(s.number) : kStar[q.star].y;
        d.a = Ink(v.z % 8, w); d.b = Ink(v.z / 8 % 8, w); d.fill = Ink(v.z / 64 % 8, w); d.edge = Ink(v.z / 512 % 8, w);
    }
    else if (kind == KIND_SHIRT || kind == KIND_TOP)
    {
        d.a = cloth; d.b = cloth2; if (kind == KIND_SHIRT) { d.picture = kFreeShirt[Pick(s.hue * 41.3 + 8, 5)]; d.dyed = d.picture == PICTURE_TEE; }
        if (d.picture == PICTURE_TEE) { d.paint = PAINT_PRINT; d.print = kFreePrint[Pick(s.hue * 67.1 + 2, 4)]; d.fill = d.edge = cloth2; }
    }
    else { d.paint = PAINT_LINE; d.a = kind == KIND_LINE_HAIR ? kHairLine[hair] : kind == KIND_LINE_SKIN ? kSkinLine[skin] : (half3)LINE_COLOUR; }
    if (q.star >= 0) // the colours of a character are its own
    {
        int k = q.star * STAR_COLOURS;
        if (kind == KIND_FACE) { d.a = kStarColour[k + STAR_SKIN]; d.b = kStarColour[k + STAR_EYES]; }
        else if (kind == KIND_LEGS) { d.a = kStarColour[k + STAR_SKIN]; d.b = StarColour(kStarColour[k + STAR_SOCKS], team); }
        else if (kind == KIND_HAIR) { d.a = kStarColour[k + STAR_HAIR]; d.b = kStarColour[k + STAR_SHINE]; }
        else if (kind == KIND_HAIR2) { d.paint = PAINT_HAIR; d.a = kStarColour[k + STAR_HAIR2]; d.b = kStarColour[k + STAR_SHINE2]; }
        else if (kind == KIND_BOTTOM) { d.a = kStarColour[k + STAR_BOTTOM]; d.b = StarColour(kStarColour[k + STAR_BOTTOM2], team); }
        else if (kind == KIND_ACCENT) d.a = StarColour(kStarColour[k + STAR_ACCENT], team);
        else if (kind == KIND_SHOES) d.a = StarColour(kStarColour[k + STAR_SHOES], team);
        else if (kind == KIND_LINE_HAIR) d.a = kStarColour[k + STAR_HAIR_LINE];
        else if (kind == KIND_LINE_SKIN) d.a = kStarColour[k + STAR_SKIN_LINE];
    }
    return d;
}

float2 PictureUV(int picture, float2 uv) { float4 r = kPicture[picture]; return r.xy + uv * r.zw; }

half3 Tint(half4 t, half3 a, half3 b) { return t.rgb * (t.a > 0.5 ? lerp(half3(1, 1, 1), a, t.a * 2 - 1) : lerp(b, half3(1, 1, 1), t.a * 2)); }

// A letter from its distance picture: x = the letter, y = the letter with its outline. w: change of the distance from one pixel to the next.
half2 Letter(half d, half w) { return saturate((d - half2(0.75, 0.35)) / w + 0.5); }

// Prints on the shirt: uv on its picture, box = place of the print, cell = its picture in the atlas.
half2 PrintAt(float2 uv, float2 dx, float2 dy, float4 box, float4 cell)
{
    float2 q = (uv - box.xy) / box.zw, k = cell.zw / box.zw; half2 r = 0;
    [branch] if (all(q == saturate(q))) r = Letter(tex2Dgrad(_MainTex, cell.xy + q * cell.zw, dx * k, dy * k).a, max(4 * (length(dx) + length(dy)) / box.w, 0.04));
    return r;
}

// info: x = print on the chest (-1 none), y = back number (-1 none), z = figure
half2 Prints(float2 uv, float2 dx, float2 dy, half3 info)
{
    half2 r = 0; int n = (int)round(info.y);
    if (info.x > -0.5) r = PrintAt(uv, dx, dy, kChest[(int)round(info.z)], kPicture[(int)round(info.x)]);
    if (n >= 0)
    {
        float4 c = kPicture[PICTURE_DIGITS]; c.z /= 11; float4 tens = c, units = c; tens.x += (n > 9 ? n / 10 : 10) * c.z; units.x += n % 10 * c.z;
        r = max(r, max(PrintAt(uv, dx, dy, TENS_BOX, tens), PrintAt(uv, dx, dy, UNITS_BOX, units)));
    }
    return r;
}

// Soft toon light with a coloured shade and a tint at the edge of the form, as on most avatars. n and v in the frame of the person: y up, z forwards. what: 0 skin, 1 hair, 2 cloth.
half3 Toon(half3 n, half3 v, half dark, int what)
{
    half lit = smoothstep(kRange[what].x, kRange[what].y, dot(n, TOON_LIGHT)) * (1 - smoothstep(0.15, 0.85, dark)), rim = 1 - smoothstep(RIM_AT.x, RIM_AT.y, saturate(dot(n, v)));
    return lerp(kShade[what], half3(1, 1, 1), lit) * lerp(half3(1, 1, 1), kRim[what], rim * (RIM_SHADE + (1 - RIM_SHADE) * lit));
}

// Light on a person: the baked light of the seat, darker between the rows. The gain keeps white cloth and skin clear under a filmic tone curve.
#ifndef CROWD_GAIN
    #define CROWD_GAIN 1.65
#endif
half PersonLight(SlotData s, float height) { return lerp(s.eUp, s.eFront, 0.6) * lerp(0.62, 1, saturate(height * 1.7)) * CROWD_GAIN * _Brightness; }

struct v2f
{
    float4 pos : SV_POSITION; float4 uv : TEXCOORD0; // in the atlas, on the picture of the surface
    centroid half4 normal : TEXCOORD1; centroid float4 view : TEXCOORD2; // w: shadow of the vertex, light of the seat
    nointerpolation half4 a : TEXCOORD3; nointerpolation half4 b : TEXCOORD4; // w: use of the picture, light model
    nointerpolation half4 fill : TEXCOORD5; nointerpolation half4 edge : TEXCOORD6; nointerpolation half figure : TEXCOORD7; // w: print, back number
    UNITY_VERTEX_OUTPUT_STEREO
};

// Everything after the pose: size, place, colours. p and n in the frame of the person, face: pictures of the eyes and of the mouth.
void Finish(SlotData s, Person q, float2 code, float2 uv, float3 p, float3 n, float2 face, inout v2f o)
{
    int c = (int)round(code.y), kind = c % 16, picture = c / 16; float extra = max(code.x + 0.001 - q.id, 0);
    float2 yaw; sincos(s.yaw, yaw.x, yaw.y);
    p *= CROWD_SIZE(s); float3 at = RotateYaw(p, yaw) + s.position; at.y /= s.stretch;
    float3 world = mul(unity_ObjectToWorld, float4(at, 1)).xyz, v = CROWD_VIEW(world);
    Dress d = Colours(s, q, kind, picture);
    if (d.paint == PAINT_LINE)
    {
        float3 off = RotateYaw(n, yaw) * LINE_WIDTH * extra / LINE_UNIT * clamp(length(v), 1, 3); at += float3(off.x, off.y / s.stretch, off.z);
        world = mul(unity_ObjectToWorld, float4(at, 1)).xyz; extra = 0;
    }
    o.pos = mul(UNITY_MATRIX_VP, float4(world, 1));
    v = mul(v, (float3x3)unity_ObjectToWorld);
    o.view = float4(RotateYaw(v, float2(-yaw.x, yaw.y)), PersonLight(s, p.y)); o.normal = half4(n, extra / SHADE_UNIT);
    if (picture < FACE_PICTURES) uv.x += (picture < EYE_PICTURES ? face.x : face.y) * 0.25;
    o.uv = float4(PictureUV(d.picture, uv), uv); o.a = half4(d.a, d.paint); o.b = half4(d.b, kind == KIND_FACE ? 0 : kind == KIND_LEGS ? 3 : kind == KIND_HAIR || kind == KIND_HAIR2 ? 1 : 2);
    o.fill = half4(d.fill, d.print); o.edge = half4(d.edge, d.digits); o.figure = q.figure;
}

// Colour of a surface before the light. letters: cover of the print and of the print with its outline.
half3 Surface(v2f i, half4 t, out half2 letters)
{
    int paint = (int)round(i.a.w); half3 c; letters = 0;
    float2 dx = ddx(i.uv.zw), dy = ddy(i.uv.zw); half w = max(fwidth(t.a), 0.04);
    if (paint == PAINT_LINE) c = i.a.rgb;
    else if (paint == PAINT_HAIR) c = t.rgb * lerp(i.b.rgb, i.a.rgb, t.a);
    else if (paint == PAINT_MARK) { letters = Letter(t.a, w); c = lerp(i.a.rgb, i.edge.rgb, saturate((t.a - 0.10) / w + 0.5)); c = lerp(lerp(c, WHITE_INK, letters.y), i.b.rgb, letters.x); } // rim, ball, seams
    else
    {
        c = Tint(t, i.a.rgb, i.b.rgb);
        [branch] if (paint == PAINT_PRINT) { letters = Prints(i.uv.zw, dx, dy, half3(i.fill.w, i.edge.w, i.figure)); c = lerp(lerp(c, i.edge.rgb, letters.y), i.fill.rgb, letters.x); }
    }
    return c;
}

half3 Light(v2f i, half4 t)
{
    if (i.a.w > PAINT_LINE - 0.5) return i.view.w;
    int what = (int)round(i.b.w); if (what == 3) what = t.a > 0.5 ? 0 : 2; // legs: skin or socks
    return Toon(normalize(i.normal.xyz), normalize(i.view.xyz), i.normal.w, what) * i.view.w;
}

half4 frag(v2f i) : SV_Target
{
    UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
    half4 t = tex2D(_MainTex, i.uv.xy); half2 letters; half3 c = Surface(i, t, letters);
    return half4(c * Light(i, t), 1);
}

#endif
