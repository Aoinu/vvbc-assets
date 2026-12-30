# 球場（Ballpark）

テクスチャの出典と設定は [Textures/README.md](Textures/README.md)。ここには、作り込みの寸法と根拠を残しておく必要がある部品だけを書く。

## カメラマン席、ダグアウト、裏の通路、ブルペンの扉（`BallparkDugouts`）

一塁側・三塁側のカメラマン席、ダグアウト、その裏の通路、ブルペンの奥の壁の扉。日本と米国の球場の写真を参考にした架空の造形で、実在する球場、球団、メーカーの名称やロゴは使っていない。

### 置き方

`Prefabs/BallparkDugouts.prefab` を、`Models/Ballpark.fbx` と同じ位置（原点、回転なし、等倍）に置く。元の簡素な部品と重なるので、`Ballpark` の次の描画を切る（`<Side>` は `First` と `Third`、合わせて34個）。

- `Dugout<Side>`：`Floor`、`FrontFoundation`、`PaddedRail`、`SeatCushions`、`SeatPedestals`、`Bench01`、`Bench02`、`BenchBack01`、`BenchBack02`、`CoachStation`、`BullpenTelephone`、`BatRack`、`Stairs`、`StairNosings`、`StandPassage`
- `CameraWell<Side>Floor`、`Bullpen<Side>WaitingArea`

オブジェクトは残す。当たり判定は元の部品のものを使い続ける。ただし `Dugout<Side>StandPassage` のMeshColliderは、通路の中を歩けるように切る（通路の当たり判定はこのプレハブが持つ）。

光はテクスチャに焼き込み済みで、シーンのライトマップとライトには依存しない。`Ballpark` シーンの照明に合わせて焼いたので、球場の照明を変えたら焼き直しが必要になる。金属や床の映り込みは、シーンのReflection Probeを使う。

扉は見た目だけで、動かない。ブルペンやカメラマン席へ移る仕組みは `org.vvbc.core` のテレポートゲートで、`Ballpark` シーンにある。

### 構成

| 項目 | 値 |
|---|---|
| `First` / `Third` | 一塁側と三塁側。形は左右対称、文字、非常口の図記号、矢印は両側とも正しい向き |
| `CameraWell` | カメラマン席。幅10.2 × 奥行3.6 m、天井高2.09 m、前壁の高さ1.12 m。奥の壁に通路への扉 |
| `Dugout` | ダグアウト。幅17.6 × 奥行3.6 m、床から天井まで2.55 m。椅子20席、階段2か所 |
| `Passage` | 裏の通路。幅17.5 × 奥行1.94 m、天井高2.17 m。両端に扉、ダグアウトとの間に開いた出入口2か所 |
| `BullpenDoor` | ブルペンの奥の壁の扉。フェンスに合わせた暗い緑で、窓と通気口付き |
| `Colliders` | 片側18個のBoxCollider。カメラマン席の奥の段・ベンチ・前の台、ダグアウトのベンチの下・バット立て・給水台・ヘルメット棚、通路の床・壁・天井・ロッカー・ベンチ |
| マテリアル | `MT_Stadium_Fittings` 1個。1部位につき描画1回 |

三角形（片側）と切り替わる距離（LOD Bias 2、縦の画角60°）：

| 部位 | 近 | 中 | 遠 | 近→中 | 中→遠 |
|---|---:|---:|---:|---:|---:|
| `CameraWell` | 28,876 | 13,916 | 5,012 | 24 m | 58 m |
| `Dugout` | 49,858 | 22,610 | 6,114 | 27 m | 63 m |
| `Passage` | 21,004 | 7,504 | 1,676 | 24 m | 57 m |
| `BullpenDoor` | 1,470 | 592 | 182 | 13 m | 46 m |

- ねじ、ボルト、管の留め具は近くだけに出る。
- 階段の段の位置は元のモデルと同じ（蹴上げ15 cm、踏面30 cm）。見える段は元の当たり判定より前へ最大4 mm、上へ最大6 mm出る。手すり、階段の側面の縁、丸椅子、棚、消火器には当たり判定がない。
- Colliderに物理マテリアルは付けていない（`org.vvbc.core` のものなので、このパッケージからは参照できない）。`Ballpark` シーンでは、隣の部品と同じものをシーン側で割り当てている。
- 前壁のパッドは、元の壁の面より前へ最大5 cm出る。壁際に物を掛けている場合は、その分だけ前へ出す。
- ダグアウトの奥の壁の中央（幅2.1 × 高さ1.2 m）は、打順やポジションの表示盤のために空けてある。通路の放送席の扉には、表示板を付けるための平らな面を残している。
- バット、ヘルメット、飲み物などの小物と、テレビカメラ、三脚、ネットなどの持ち込み品は置いていない。時計も置いていない。

### シェーダとテクスチャ

- `VVBC/Stadium/Fittings`：1つのマテリアルで全部を描く。UV0が表面の模様、UV1が焼き込んだ光、UV2が模様の番号と金属度。頂点カラーはRGBがアルベドの平方根、Aが滑らかさの倍率の半分。模様12、13、16、17は絵で、濃淡0が黒、1が頂点カラー、2が白。
- `TX_Fittings_Surfaces`：4列 × 6段の配列テクスチャ（1枚512 px、Linear）。RGが法線、Bが濃淡（v → 2v²）、Aが滑らかさ。順に、塗装、コンクリート、塗装コンクリート、ビニールレザー、縫い目付きパッド、溝付きゴム、粒入りゴム、ヘアライン、溶融亜鉛めっき、人工芝、縞鋼板、鋳鉄、標識、機器の前面、天井板、屋根の防水シート、ダグアウトと通路の標識、モニター・ホワイトボードなどの絵、使い込んだ塗装、ゴムタイル、岩綿吸音板、有孔板、木、塗り床。
- `TX_Fittings_Light`：焼き込んだ光（4096 × 2048、左半分がカメラマン席・通路・ブルペンの扉、右半分がダグアウト）。光 ÷ 4 をsRGBで保存。両側で共用。

### 規格と製品に合わせた設備

| 設備 | 合わせた内容 | 出典 |
|---|---|---|
| 避難口誘導灯（扉の上） | 緑地に告示の別図第1の図記号、正方形。ダグアウトの出入口は表示面20 × 20 cm（B級）、通路の両端は13 × 13 cm（C級）。C級には矢印を付けてはいけないので付けていない | 誘導灯及び誘導標識の基準：[平成11年消防庁告示第2号](https://www.fdma.go.jp/laws/kokuji/assets/h11_kokuji2.pdf)、[東京消防庁](https://www.tfd.metro.tokyo.lg.jp/content/000099589.pdf) |
| 通路誘導灯（通路の壁の低い位置） | 白地に緑の矢印と図記号、13 × 26 cm（C級）。近い方の出口を指す | 同上 |
| 消火器 | 片側に1本。カメラマン席、ダグアウト、通路のどこからも歩いて19 m以内に収まる位置（基準は20 m以下）。上に24 × 8 cmの標識 | [柏市の消防用設備等の設置基準](https://www.city.kashiwa.lg.jp/documents/229/dai3syoudai1setu.pdf)、標識は[クラブハウスの表](../Clubhouse/README.md#規格と製品に合わせた設備) |
| 屋内消火栓 | 「消火栓」の文字は1字20 cm²以上 | 同じ柏市の基準。箱の形は一般的な造形 |
| 照明 | 直付けLED、長さ1,240 mm | [40形相当の器具の寸法](https://www.monotaro.com/s/c-126206/?fpu=1) |

### 参考にした造形と寸法

| 部位 | 合わせた内容 | 参考 |
|---|---|---|
| カメラマン席の前壁と台 | 縦割りのパッド、天端の黄色い滑り止め、内側のパッド付きの台、丸椅子、脚に足掛けの付いた箱形ベンチ、足元の太い管、人工芝の床 | 甲子園のカメラマン席：[サンケイスポーツ](https://www.sanspo.com/article/20260424-TZVBCSKNEBFUBC4WNEP2F2N5PA/)、[日刊スポーツ](https://www.nikkansports.com/baseball/news/202604240001136.html)、[毎日新聞](https://mainichi.jp/articles/20260424/k00/00m/050/130000c) |
| カメラマン席の骨組み | 亜鉛めっきの縦材と三角の持ち送り、ねじ留めのアルミ押縁、2段の床 | [横浜スタジアムのカメラマン席](https://ameblo.jp/phototsuruoka/entry-12429077994.html) |
| 奥の壁 | ボルト留めの緑の板、黒地に黄色の打球注意の標識 | 東京ドーム：[1](https://ameblo.jp/usausabesty/entry-12813550413.html)、[2](https://ameblo.jp/wwwa-s/entry-12546662085.html)、[3](https://ameblo.jp/ito-miyuki/entry-12730001714.html) |
| ダグアウトの椅子 | 1席ごとに分かれた背もたれと座面 | [東京ドーム](https://ameblo.jp/usausabesty/entry-12813550413.html)、[バンテリンドーム ナゴヤ](https://column.sp.baseball.findfriends.jp/?pid=column_detail&id=001-20240506-51) |
| ダグアウトの奥の壁 | 裏の通路へ開いた出入口、壁掛けの電話、背の後ろのパッドとその上の棚、ホワイトボード | 東京ドーム：[1](https://ameblo.jp/usausabesty/entry-12813550413.html)、[2](https://reanimal.jp/article/img/2021/08/27/2608/18549.html)。バンテリンドーム ナゴヤ：[3](https://note.com/ayamesshi_free/n/n6c582741b7c2)。[各球場の一塁側ベンチ](https://column.sp.baseball.findfriends.jp/?pid=column_detail&id=001-20240506-51) |
| 前の柵 | 太いパッドを巻いた横棒と、台座の付いた金属の支柱 | [マツダスタジアム](https://nationalstadium-tours.com/?p=59785) |
| 冷水器、仕切り棚、モニター | 奥の壁の端にまとめた冷水器と仕切り棚、天井近くのモニター | ドジャー・スタジアム：[1](https://amazing-trip.xyz/t-blog/dodgerstadium-tour/)、[2](https://nexly.us/?p=46218)、[3](https://amazing-trip.xyz/t-blog/dodgers-postgame-tour/)。[仕切り棚の製品](https://catalogs.sportsfield.com/view/1021367983/15) |
| ベンチの基部 | 一段上がった滑り止めの台と明るい縁、黒い片持ちの鋳物の脚、明るい立ち上がり、座面を受ける2本の管、前面の長いステンレス管 | [バンテリンドーム ナゴヤ](https://column.sp.baseball.findfriends.jp/?pid=column_detail&id=001-20240506-51)、[ZOZOマリンスタジアム](https://column.sp.baseball.findfriends.jp/?pid=column_detail&id=001-20240506-52)、[東京ドーム](https://www.asoview.com/asorepo/2913910/) |
| 階段と手すり | 溝付きの段鼻、床の排水口。手すりは曲げのない直線で、外径42.7 mm、高さ80 cm、中桟付き | [リグレー・フィールド](https://petapixel.com/2026/10/14/inside-a-season-with-the-chicago-cubs-photographer/)、[東京ドーム](https://ameblo.jp/city-python357/entry-12058378238.html)、[段鼻の製品](https://www.naka-kogyo.co.jp/products/hi-step-g.html)。外径32〜45 mm、高さ75〜85 cmとする基準：[鳥取県](https://www.pref.tottori.lg.jp/secure/1397632/23_tesuri.pdf)、[浜松市](https://www.city.hamamatsu.shizuoka.jp/kokyoken/universal/sisin/ud025.html) |
| 裏の通路 | 並んだ細長い照明、露出した天井下の配管、壁の低い位置の誘導灯 | [東京ドームの通路](https://x.com/hochi_giants/status/1769939363872530753) |
| 扉 | 鋼板の扉と枠、ドアクローザー、レバーハンドル、細い窓、扉の近くの誘導灯 | [ブルペンの鋼製扉](https://yonago.goguynet.jp/2020/09/12/shiminnkyuuzyou/)、[鋼製建具の施工例](https://www.top-road.co.jp/works/topics/case-318/)、[製品](https://www.kenzai-navi.com/makers/sunwizz/39094)、[各部の名称](https://office-ball.com/column/partition/office-door/)、[日本サッシ協会の資料](https://www.jsma.or.jp/Portals/0/images/sikaku/sekisan/steel_sashikae202606.pdf) |

防雨コンセント、段鼻の幅、接続盤、屋内消火栓の箱、ロッカーの寸法と、壁の断面は、寸法の載った資料を確認できていないため、一般的な大きさで作った。写真は形の参考にしただけで、画像は収録していない。

### 素材の出典

| 模様 | 出典 |
|---|---|
| コンクリート、塗装コンクリート、ビニールレザー | [Textures/README.md](Textures/README.md) のPoly Havenの3素材（CC0）を加工 |
| ほかの21枚、光 | このパッケージ用に作成。非常口の図記号と矢印は、告示の図を見て描き起こした |

標識の文字はInter（OFL）とIPAPゴシック（IPAフォントライセンス）で画像に描いた。フォントファイルは収録していない。
