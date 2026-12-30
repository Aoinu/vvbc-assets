// The LED bands of the stands, the outfield fence and the backstop. Between plays a band shows its picture; an event of the match (_UdonStadiumEvent, written once when a
// movie starts on the screens in centre field: org.vvbc.core, docs/development/back-screen-movies.md) moves over it as a function of the time since it started.
// Colours: the teams' table (StadiumTeamColors.cginc). Lengths are in heights of the band, one picture is 16 long; the picture and every event repeat along the band.
Shader "VVBC/Stadium/Led Band"
{
    Properties
    {
        [Enum(Stands, 0, Fence, 1, Backstop, 2)] _Band ("Band", Float) = 0
        _MainTex ("Usual picture (stands: masks, R words, G marks)", 2D) = "black" {}
        [NoScaleOffset] _WordTex ("Words of the events (masks)", 2D) = "black" {}
        _Emission ("Brightness of the usual picture", Range(0, 6)) = 1
        _EventEmission ("Brightness of the events", Range(0, 6)) = 1
        _Scroll ("Usual picture: pictures per second", Float) = 0
        [IntRange] _Rows ("Usual pictures in the texture, from the top; they take turns", Range(1, 16)) = 1
        _Hold ("Seconds for each of them", Float) = 8
        _LedCount ("LED dots over the picture (x, y), 0 = none", Vector) = (2048, 128, 0, 0)
        _Gloss ("Reflection of the front", Range(0, 1)) = 0.25
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry+5" }
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            Offset -1, -1
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_instancing
            #include "StadiumCommon.cginc"
            #include "StadiumTeamColors.cginc"

            sampler2D _MainTex, _WordTex; float4 _LedCount; half _Emission, _EventEmission, _Gloss; float _Scroll, _Band, _Rows, _Hold;
            // x what (EVENT_*), y when it started (Time.timeSinceLevelLoad = _Time.y), z whose (0 away, 1 home), w > 0: held still w - 1 seconds into it (Editor)
            float4 _UdonStadiumEvent;

            #define EVENT_PLAYBALL 1
            #define EVENT_HOMERUN 2
            #define EVENT_RUN 3
            #define EVENT_STRIKEOUT 4
            #define EVENT_CHANGE 5
            #define EVENT_FINAL 6
            #define EVENT_DRAW 7

            // Rows of _WordTex from the top, one row = the height of a band; the last row holds shapes, two heights each.
            #define WORD_PLAYBALL 0
            #define WORD_HOMERUN 1
            #define WORD_RUN 2
            #define WORD_STRIKEOUT 3
            #define WORD_CHANGE 4
            #define WORD_FINAL 5
            #define WORD_DRAW 6
            #define SHAPE_K 0
            #define SHAPE_BALL 1
            #define SHAPE_PLATE 2
            #define SHAPE_ARROW 3

            static const float3 INK = float3(14, 22, 24) / 255, IVORY = float3(244, 239, 223) / 255, RED = float3(238, 106, 92) / 255, SEAM = float3(210, 73, 58) / 255;

            struct appdata { float4 vertex : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; UNITY_VERTEX_INPUT_INSTANCE_ID };
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; float3 world : TEXCOORD1; half3 normal : TEXCOORD2; UNITY_VERTEX_OUTPUT_STEREO };

            v2f vert(appdata v)
            {
                v2f o;
                UNITY_SETUP_INSTANCE_ID(v); UNITY_INITIALIZE_OUTPUT(v2f, o); UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex); o.world = mul(unity_ObjectToWorld, v.vertex).xyz; o.normal = UnityObjectToWorldNormal(v.normal); o.uv = v.uv;
                return o;
            }

            // A colour as it is seen; without the table the bands are those of an orange home team.
            float3 Seen(int team, int role)
            {
                float4 c = _UdonTeamColors[team * TEAM_ROLES + role]; if (c.w > 0.5) return c.rgb;
                if (role == TEAM_SURFACE) return float3(249, 119, 9) / 255;
                if (role == TEAM_ON_SURFACE) return INK;
                if (role == TEAM_SIDE) return float3(185, 86, 5) / 255;
                if (role == TEAM_BAND_DARK) return float3(12, 8, 6) / 255;
                if (role == TEAM_BAND_PEAK) return float3(196, 83, 12) / 255;
                return role == TEAM_ON_SIDE ? 1 : float3(255, 210, 31) / 255;
            }
            float Bright(float3 c) { return dot(c, float3(0.3, 0.59, 0.11)); }

            float Span(float t, float a, float b) { return saturate((t - a) / (b - a)); }
            float InOut(float k) { float q = 1 - k; return k < 0.5 ? 8 * k * k * k * k : 1 - 8 * q * q * q * q; }
            float Out(float k) { float q = 1 - k; return 1 - q * q * q * q; }
            float Over(float k) { float q = 1 - k; return 1 - 2.4 * q * q * q + 1.4 * q * q; }

            // Where the pixel is: heights from the left end of the picture and from the foot; how fast that changes from pixel to pixel; the width of a soft edge.
            struct Spot { float2 p, dx, dy; float w; };
            half Side(Spot s, float d) { return saturate(d / s.w + 0.5); }
            float Near(float d, float period) { return d - period * round(d / period); }            // distance to the nearest of the copies
            // open from the top to the foot, close from the top again
            half Shutter(Spot s, float open, float close) { float down = 1 - s.p.y; return min(open >= 1 ? 1 : Side(s, open - down), close <= 0 ? 1 : Side(s, down - close)); }
            // two slanted areas in every picture that grow to the right
            half Sweep(Spot s, float k)
            {
                if (k <= 0) return 0; if (k >= 1) return 1;
                float x = s.p.x - 0.24 * s.p.y + 0.156; x -= 8 * floor(x / 8);
                return min(Side(s, x), Side(s, 8.24 * k - x));
            }
            float3 Glow(Spot s, float shift, float3 dark, float3 peak) { return lerp(dark, peak, 1 - abs(2 * frac((s.p.x - shift) / 8) - 1)); }
            half Dot(Spot s, float x, float period, float r) { return Side(s, r - length(float2(Near(s.p.x - x, period), s.p.y - 0.5))); }

            // One of the words, x from its middle. A letter comes up from below: letter n at from + n * step, for 'time' seconds (0 = the word stands).
            half Word(Spot s, float x, int row, float size, float t, float from, float step, float time)
            {
                float2 q = float2(x / size + 4, (s.p.y - 0.5) / size + 0.5);
                if (q.x <= 0 || q.x >= 8) return 0;
                if (time > 0)
                {
                    float n = round(tex2Dlod(_WordTex, float4(q.x / 8, (7.5 - row) / 8, 0, 0)).g * 16), k = Span(t, from + n * step, from + n * step + time);
                    if (k <= 0) return 0;
                    q.y += 1 - Out(k);
                }
                if (q.y <= 0 || q.y >= 1) return 0;
                return tex2Dgrad(_WordTex, float2(q.x, 7 - row + q.y) / 8, s.dx / (8 * size), s.dy / (8 * size)).r;
            }
            // x cover, y seam of the ball
            half2 Shape(Spot s, float x, int number, float size)
            {
                if (size <= 0.01) return 0;
                float2 q = float2(x, s.p.y - 0.5) / size;
                if (abs(q.x) >= 1 || abs(q.y) >= 0.5) return 0;
                return tex2Dgrad(_WordTex, float2(q.x + number * 2 + 1, q.y + 0.5) / 8, s.dx / (8 * size), s.dy / (8 * size)).rb;
            }

            // The end of the game: FINAL on the winner's colour, then the running word.
            float4 End(Spot s, float t, bool draw, int team)
            {
                float over = draw ? 6.5 : 8;
                float3 c = lerp(Seen(team, TEAM_SURFACE), Seen(team, TEAM_ON_SURFACE), Word(s, Near(s.p.x - 4, 8), WORD_FINAL, 1, t, 0.4, 0.05, 0.5));
                float up = InOut(Span(t, 1.5, 2));
                if (up > 0)
                {
                    float at = -0.43 * (t - 1.5); float3 dark = Seen(team, TEAM_BAND_DARK), peak = Seen(team, TEAM_BAND_PEAK);
                    float3 g = Glow(s, at, dark, draw ? lerp(dark, peak, 0.5) : peak);
                    g = lerp(g, draw ? 1 : Seen(team, TEAM_BAND_WORD), Word(s, Near(s.p.x - at - 2, 4), draw ? WORD_DRAW : WORD_FINAL, draw ? 1 : 0.888, t, 0, 0, 0));
                    g = lerp(g, draw ? Seen(team, TEAM_ACCENT) : 1, Dot(s, at, 4, 0.1));
                    c = lerp(c, g, up >= 1 ? 1 : Side(s, up - s.p.y));
                }
                return float4(c, min(Sweep(s, InOut(Span(t, 0, 0.5))), Shutter(s, 1, InOut(Span(t, over - 0.5, over)))));
            }

            float4 HomeRun(Spot s, float t, int team)
            {
                float open = InOut(Span(t, 0.5, 0.95)), turn = InOut(Span(t, 2.75, 3.2)); float3 c = INK;
                if (open < 1)
                {
                    // the ball flies past on black
                    float x = Near(s.p.x + 0.3 - 7.8 * Span(t, 0, 0.7), 8), behind = -x;
                    if (behind > 0 && behind < 2.4) c += (0.34 - 0.14 * behind) * Side(s, 0.18 - 0.07 * behind - abs(s.p.y - 0.5));
                    c = lerp(c, 1, Dot(s, 7.8 * Span(t, 0, 0.7) - 0.3, 8, 0.235));
                }
                if (open > 0)
                {
                    float3 ground = Seen(team, TEAM_SURFACE), on = Seen(team, TEAM_ON_SURFACE); float at = -max(0, t - 0.55) * (_Band > 1.5 ? 1.02 : 4.49);
                    float half_ = turn * 0.5 - abs(s.p.y - 0.5); half late = turn <= 0 ? 0 : turn >= 1 ? 1 : Side(s, half_);
                    float3 a = lerp(ground, on, max(Word(s, Near(s.p.x - at - 2.6667, 5.3333), WORD_HOMERUN, 1, t, 0, 0, 0), Dot(s, at, 5.3333, 0.11)));
                    if (late > 0)
                    {
                        at = -0.586 * (t - 2.75); float3 b = lerp(INK, Seen(team, TEAM_ACCENT), Word(s, Near(s.p.x - at - 2.6667, 5.3333), WORD_HOMERUN, 1, t, 0, 0, 0));
                        a = lerp(a, lerp(b, 1, Dot(s, at, 5.3333, 0.11)), late);
                    }
                    c = lerp(c, a, Sweep(s, open));
                }
                return float4(c, Shutter(s, 1, InOut(Span(t, 6.85, 7.4))));
            }

            // Colour as it is seen, and how much of the usual picture it covers.
            float4 Event(int what, float t, int team, Spot s)
            {
                if (what == EVENT_HOMERUN) return HomeRun(s, t, team);
                if (what >= EVENT_FINAL) return End(s, t, what == EVENT_DRAW, team);
                if (what == EVENT_PLAYBALL)
                {
                    float3 c = lerp(IVORY, INK, Word(s, Near(s.p.x - 4, 8), WORD_PLAYBALL, 1, t, 0.45, 0.035, 0.5));
                    half2 ball = Shape(s, Near(s.p.x, 8), SHAPE_BALL, Over(Span(t, 0.9, 1.3)));
                    return float4(lerp(c, lerp(float3(1, 1, 1), SEAM, ball.y), ball.x), Shutter(s, InOut(Span(t, 0, 0.5)), InOut(Span(t, 4.9, 5.4))));
                }
                if (what == EVENT_RUN)
                {
                    float3 ground = Seen(team, TEAM_SURFACE), on = Seen(team, TEAM_ON_SURFACE), c = lerp(ground, on, Word(s, Near(s.p.x - 4.35, 8), WORD_RUN, 1, t, 0.4, 0.02, 0.42));
                    c = lerp(c, Bright(ground) < 0.65 ? 1 : on, Shape(s, Near(s.p.x - 0.56, 8), SHAPE_PLATE, Over(Span(t, 0.3, 0.66))).x);
                    return float4(c, Shutter(s, InOut(Span(t, 0, 0.4)), InOut(Span(t, 2.8, 3.2))));
                }
                if (what == EVENT_STRIKEOUT)
                {
                    float k = Out(Span(t, 0.4, 0.7)), x = s.p.x - 8 * floor(s.p.x / 8); float3 c = lerp(RED, INK, Word(s, Near(s.p.x - 4.65, 8), WORD_STRIKEOUT, 1, t, 0.5, 0.02, 0.42));
                    if (k > 0) c = lerp(c, INK, Side(s, 1.29 * k - x));
                    if (k > 0.5) c = lerp(c, RED, Shape(s, x - 0.645, SHAPE_K, 1).x);
                    return float4(c, Shutter(s, InOut(Span(t, 0, 0.4)), InOut(Span(t, 2.7, 3.1))));
                }
                float3 side = Seen(team, TEAM_SIDE), on = Seen(team, TEAM_ON_SIDE), c = lerp(side, on, Word(s, Near(s.p.x + 0.664 * t - 4, 8), WORD_CHANGE, 1, t, 0, 0, 0));
                float x = s.p.x + 0.664 * t - 6.95; half arrows = max(Shape(s, Near(x, 8), SHAPE_ARROW, 1).x, max(Shape(s, Near(x - 0.742, 8), SHAPE_ARROW, 1).x, Shape(s, Near(x - 1.484, 8), SHAPE_ARROW, 1).x));
                return float4(lerp(c, Bright(on) < 0.5 ? lerp(side, on, 0.22) : side * 0.6, arrows), Shutter(s, InOut(Span(t, 0, 0.45)), InOut(Span(t, 3.95, 4.4))));
            }

            float Length(int what) { return what == EVENT_PLAYBALL ? 5.4 : what == EVENT_HOMERUN ? 7.4 : what == EVENT_RUN ? 3.2 : what == EVENT_STRIKEOUT ? 3.1 : what == EVENT_CHANGE ? 4.4 : what == EVENT_FINAL ? 8 : what == EVENT_DRAW ? 6.5 : 0; }

            half3 Linear(float3 c)
            {
            #ifndef UNITY_COLORSPACE_GAMMA
                c = GammaToLinearSpace(c);
            #endif
                return c;
            }

            // The usual picture. With several in the texture they take turns: the next one pushes the last one up in half a second.
            half3 Usual(float2 uv, float2 dx, float2 dy)
            {
                if (_Rows < 1.5) return tex2Dgrad(_MainTex, uv, dx, dy).rgb;
                float turn = _Time.y / max(_Hold, 1), row = floor(turn), y = uv.y - InOut(saturate((frac(turn) - 1) * max(_Hold, 1) / 0.5 + 1));
                if (y < 0) { y += 1; row += 1; }
                row -= _Rows * floor(row / _Rows);
                float edge = min(abs(dx.y) + abs(dy.y) + 0.004, 0.5); y = clamp(y, edge, 1 - edge);   // nothing of the neighbours in the texture
                return tex2Dgrad(_MainTex, float2(uv.x, 1 - (row + 1 - y) / _Rows), dx * float2(1, 1 / _Rows), dy * float2(1, 1 / _Rows)).rgb;
            }

            half3 Picture(float2 uv, float2 dx, float2 dy, int what, float t, int team)
            {
                Spot s; s.p = float2(frac(uv.x) * 16, uv.y); s.dx = dx * float2(16, 1); s.dy = dy * float2(16, 1); s.w = max(length(s.dx) + length(s.dy), 1e-4) * 0.7;
                float4 e = what > 0 ? Event(what, t, team, s) : 0;
                half3 c = 0;
                if (e.a < 1)
                {
                    float run = frac(_Scroll * _Time.y); half3 m = Usual(float2(uv.x + run, uv.y), dx, dy);
                    c = _Emission * (_Band < 0.5 ? Linear(lerp(lerp(Glow(s, -16 * run, Seen(1, TEAM_BAND_DARK), Seen(1, TEAM_BAND_PEAK)), 1, m.r), Seen(1, TEAM_BAND_WORD), m.g)) : m);
                }
                return e.a > 0 ? lerp(c, Linear(e.rgb) * _EventEmission, e.a) : c;
            }

            half4 frag(v2f i) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                int what = (int)(_UdonStadiumEvent.x + 0.5); float t = _UdonStadiumEvent.w > 0 ? _UdonStadiumEvent.w - 1 : _Time.y - _UdonStadiumEvent.y;
                // The fence leaves a strikeout to the stands; behind home plate only what stops the game: the batter looks at the pitcher, the pitcher at this band.
                if (t < 0 || t >= Length(what) || (_Band > 0.5 && what == EVENT_STRIKEOUT) || (_Band > 1.5 && what != EVENT_HOMERUN && what < EVENT_FINAL)) what = 0;
                int team = _UdonStadiumEvent.z > 0.5 ? 1 : 0;
                float2 dx = ddx(i.uv), dy = ddy(i.uv); half3 c = Picture(i.uv, dx, dy, what, t, team);
                if (_LedCount.x > 0)
                {
                    // round dots close to the screen, fading to a plain picture before they would flicker
                    float2 g = i.uv * _LedCount.xy; float w = max(max(fwidth(g.x), fwidth(g.y)), 1e-5), k = saturate(1.6 - w * 4);
                    if (k > 0)
                    {
                        half dot_ = smoothstep(0.46, 0.46 - max(w, 0.08), length(frac(g) - 0.5));
                        c = lerp(c, Picture((floor(g) + 0.5) / _LedCount.xy, dx, dy, what, t, team) * dot_ * 1.75 + 0.004, k);
                    }
                }
                half3 n = normalize(i.normal); float3 V = normalize(_WorldSpaceCameraPos - i.world);
                c += ProbeSpecular(reflect(-V, n), 0.35) * (0.03 + 0.5 * pow(1 - saturate(dot(n, V)), 5)) * _Gloss;
                return half4(c, 1);
            }
            ENDCG
        }
    }
}
