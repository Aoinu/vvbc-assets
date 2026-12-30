# 球場（Ballpark）

テクスチャの出典と設定は [Textures/README.md](Textures/README.md)。ここには、作り込みの寸法と根拠を残しておく必要がある部品だけを書く。

## カメラマン席とダグアウトのベンチ基部・階段（`BallparkDugouts`）

一塁側・三塁側のカメラマン席と、ダグアウトのベンチの基部、グラウンドへ上がる階段。日本と米国の球場の写真を参考にした架空の造形で、実在する球場、球団、メーカーの名称やロゴは使っていない。

### 置き方

`Prefabs/BallparkDugouts.prefab` を、`Models/Ballpark.fbx` と同じ位置（原点、回転なし、等倍）に置く。元の簡素な部品と重なるので、`Ballpark` の次の描画を切る。当たり判定は元の部品のものを使い続けるため、オブジェクトとColliderは残す。

- `CameraWellFirstFloor`、`CameraWellThirdFloor`
- `DugoutFirstSeatPedestals`、`DugoutFirstStairs`、`DugoutFirstStairNosings`
- `DugoutThirdSeatPedestals`、`DugoutThirdStairs`、`DugoutThirdStairNosings`

光はテクスチャに焼き込み済みで、シーンのライトマップとライトには依存しない。`Ballpark` シーンの照明に合わせて焼いたので、球場の照明を変えたら焼き直しが必要になる。金属の映り込みは、シーンのReflection Probeを使う。

### 構成

| 項目 | 値 |
|---|---|
| `First` / `Third` | 一塁側と三塁側。形は左右対称、看板の文字は両側とも正しい向き |
| `CameraWell` | 幅10.2 × 奥行3.6 m、天井高2.09 m。前壁の高さ1.12 m |
| `BenchesAndStairs` | 6 mのベンチ2台分の基部、階段2か所、カメラマン席との仕切り壁のパッド |
| `Colliders` | カメラマン席の奥の段（レイヤー11、高さ17.9 cm）、奥のベンチ、前の台。ダグアウトのベンチの下の台（レイヤー11）と立ち上がり。片側7個のBoxCollider |
| マテリアル | `MT_Stadium_Fittings` 1個。1部位につき描画1回 |
| 三角形（片側） | カメラマン席 近 27,852 / 中 13,670 / 遠 5,008、基部と階段 近 15,196 / 中 8,532 / 遠 1,454 |

- 近・中・遠はLODGroupで切り替わる（値は85 %と34 %）。LOD Bias 2、縦の画角60°なら、カメラマン席はおよそ20 mと50 m、基部と階段はおよそ30 mと73 m。ねじ、ボルト、管の留め具は近くだけに出る。
- 階段の段の位置は元のモデルと同じ（蹴上げ15 cm、踏面30 cm）。見える段は元の当たり判定より前へ最大4 mm、上へ最大6 mm出る。手すり、階段の側面の縁、丸椅子には当たり判定がない。
- Colliderに物理マテリアルは付けていない（`org.vvbc.core` のものなので、このパッケージからは参照できない）。`Ballpark` シーンでは、隣の部品と同じものをシーン側で割り当てている。
- 前壁のパッドは、元の壁の面より前へ最大5 cm出る。壁際に物を掛けている場合は、その分だけ前へ出す。
- テレビカメラ、三脚、椅子、ネットなどの持ち込み品は置いていない。

### シェーダとテクスチャ

- `VVBC/Stadium/Fittings`：1つのマテリアルで全部を描く。UV0が表面の模様、UV1が焼き込んだ光、UV2が模様の番号と金属度。頂点カラーはRGBがアルベドの平方根、Aが滑らかさの倍率の半分。
- `TX_Fittings_Surfaces`：4 × 4枚の配列テクスチャ（1枚512 px、Linear）。RGが法線、Bが濃淡（v → 2v²）、Aが滑らかさ。順に、塗装、コンクリート、塗装コンクリート、ビニールレザー、縫い目付きパッド、溝付きゴム、粒入りゴム、ヘアライン、溶融亜鉛めっき、人工芝、縞鋼板、鋳鉄、標識、機器の前面、天井板、屋根の防水シート。
- `TX_Fittings_Light`：焼き込んだ光。光 ÷ 4 をsRGBで保存。両側とカメラマン席・ダグアウトで共用。

### 参考にした造形と寸法

| 部位 | 合わせた内容 | 参考 |
|---|---|---|
| 前壁と台 | 縦割りのパッド、天端の黄色い滑り止め、内側のパッド付きの台、丸椅子、脚に足掛けの付いた箱形ベンチ、足元の太い管、人工芝の床 | 甲子園のカメラマン席：[サンケイスポーツ](https://www.sanspo.com/article/20260424-TZVBCSKNEBFUBC4WNEP2F2N5PA/)、[日刊スポーツ](https://www.nikkansports.com/baseball/news/202604240001136.html)、[毎日新聞](https://mainichi.jp/articles/20260424/k00/00m/050/130000c) |
| 内側の骨組み | 亜鉛めっきの縦材と三角の持ち送り、ねじ留めのアルミ押縁、2段の床 | [横浜スタジアムのカメラマン席](https://ameblo.jp/phototsuruoka/entry-12429077994.html) |
| 奥の壁 | ボルト留めの緑の板、黒地に黄色の打球注意の標識 | 東京ドーム：[1](https://ameblo.jp/usausabesty/entry-12813550413.html)、[2](https://ameblo.jp/wwwa-s/entry-12546662085.html)、[3](https://ameblo.jp/ito-miyuki/entry-12730001714.html) |
| 照明 | 直付けLED、長さ1,240 mm、6台 | [40形相当の器具の寸法](https://www.monotaro.com/s/c-126206/?fpu=1) |
| 消火器 | 箱235 × 600 × 170 mm、標識24 × 8 cm | [クラブハウスの表](../Clubhouse/README.md#規格と製品に合わせた設備)と同じ |
| ベンチの基部 | 一段上がった滑り止めの台と明るい縁、黒い片持ちの鋳物の脚、明るい立ち上がり | [バンテリンドーム ナゴヤ](https://column.sp.baseball.findfriends.jp/?pid=column_detail&id=001-20240506-51)、[ZOZOマリンスタジアム](https://column.sp.baseball.findfriends.jp/?pid=column_detail&id=001-20240506-52) |
| 座面の下の管、足掛け | 座面を受ける2本の管、前面の長いステンレス管 | [東京ドーム](https://www.asoview.com/asorepo/2913910/) |
| 階段 | 溝付きの段鼻、曲げ管の手すり、床の排水口 | [リグレー・フィールド](https://petapixel.com/2026/10/14/inside-a-season-with-the-chicago-cubs-photographer/)、[東京ドーム](https://ameblo.jp/city-python357/entry-12058378238.html)、[段鼻の製品](https://www.naka-kogyo.co.jp/products/hi-step-g.html) |
| 手すり | 外径42.7 mm、高さ80 cm、中桟付き | 外径32〜45 mm、高さ75〜85 cmとする基準：[鳥取県](https://www.pref.tottori.lg.jp/secure/1397632/23_tesuri.pdf)、[浜松市](https://www.city.hamamatsu.shizuoka.jp/kokyoken/universal/sisin/ud025.html) |

防雨コンセント、段鼻の幅、接続盤の寸法と、カメラマン席の壁の断面は、寸法の載った資料を確認できていないため、一般的な大きさで作った。写真は形の参考にしただけで、画像は収録していない。

### 素材の出典

| 模様 | 出典 |
|---|---|
| コンクリート、塗装コンクリート、ビニールレザー | [Textures/README.md](Textures/README.md) のPoly Havenの3素材（CC0）を加工 |
| ほかの13枚、光 | このパッケージ用に作成 |

標識の文字はInter（OFL）とIPAPゴシック（IPAフォントライセンス）で画像に描いた。フォントファイルは収録していない。
