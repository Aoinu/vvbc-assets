# クラブハウス（ロッカールーム）

球場に入る前に立つ、隔離された一室。NPB・MLBのクラブハウスの公開図面、寸法、写真を参考にした架空の部屋で、実在する球場、球団、選手の名称や意匠は使っていない。

`Prefabs/Clubhouse.prefab` をシーンに置けば完成した見た目になる。光はテクスチャに焼き込み済みで、シーンのライトマップ、ライト、Skyboxに依存しない。

## 構成

| 項目 | 値 |
|---|---|
| 内寸 | 14.4 × 12.0 m、天井高 2.75 m（中央の折り上げ部 3.25 m）、北側にグラウンドへの通路 2.8 × 3.0 m |
| 原点 | 部屋の中央の床。Unityの **−Z** がグラウンド側の扉、**−X** がチュートリアル側の扉と冷蔵庫 |
| ロッカー | 42台。幅 0.92 × 奥行 0.80 × 高さ 2.45 m。中は空。形は同じで木目の位置だけ違う3種類（`Locker_A`〜`C`）を並べている |
| 三角形 | 約7.2万（画面に入らない分も含む全体）。固有メッシュ13個、約2.5万頂点 |
| マテリアル | 13個 |
| 家具 | ソファ2台とテーブル1台の組が2つ、空の冷蔵庫と棚。小物と椅子は置いていない |

- `Model`：FBXの実体。`Door_Field_L` / `Door_Field_R`（フィールドへ）と `Door_Tutorial`（チュートリアルへ）は蝶番を原点にした別オブジェクトで、静的にしていない。Y軸まわりに、部屋の外側へ回せば開く。扉の奥は黒い面でふさいである。
- `Backing`：部屋を囲む暗い箱。面の継ぎ目からシーンの背景が見えるのを防ぐ。
- 部屋の部品はどれも `Occluder Static` にしない。Unity の遮蔽の計算が、同じ部屋の反対側のロッカーやソファーまで隠してしまう。部屋の外を隠すのはシーン側の仕事。
- `CornerScreen_1` / `_2`：部屋の角のモニター。消灯。
- `Colliders`：床、天井、壁、ロッカーなどの箱コライダー。ソファとテーブルには付けていない（通り抜けられる）。
- `ReflectionProbe`：部屋の箱に補正した反射。`TX_Clubhouse_Reflection.exr` に焼き込み済み。

## シェーダとテクスチャ

- `VVBC/Clubhouse/Lit`：第2UVの `TX_Clubhouse_Light_Room` / `_Light_Props` を光として掛ける。値は 光 ÷ 4 をsRGBで保存。頂点カラーは色合い、アルファは滑らかさの倍率。全体の明るさは各マテリアルの `_Brightness` で変えられる。
- 使うシェーダはビュー座標を経由して位置を計算するので、シーンの原点から遠くに置いても見た目が崩れない。`UnityObjectToClipPos` のままだと、OpenGL ES（Android）で奥行きが数cm狂い、奥の黒い面が手前に出る。
- 画面とネームプレートは `VVBC/Stadium/Display`、冷蔵庫の扉は `VVBC/Stadium/Glass`。
- `_Light_Room` は、つながった面を1つの島にまとめて展開し、島の間を4 px以上空けてある。ダウンライト、感知器、スピーカーは約3.5 mm/pxの専用の島を持つ（壁や天井と同じ細かさだと、縁が黒くにじむ）。1面ごとに分けて細かい島にすると、焼き込みのノイズがならされずに斑点になる。
- ロッカーは、1台分の焼き込みを共有する。
- `TX_Clubhouse_Display`：ネームプレート42枚（1枚 512 × 93 px、4列。すべて空欄）、消灯した画面の黒、冷蔵庫の温度計、扉の型板ガラス。名前を入れるときは、この画像の各枠に描く。実寸は 0.30 × 0.055 m。
- `TX_Clubhouse_Signs`：床のクレスト、ホワイトボードの板面（無地）、行き先の表札、誘導灯、消火器の標識、空調の吸込口。

- 同じ平面に重なる面は作らない。重なる向きの面どうしは2 mm以上離してある（遠目でちらつくため）。

## 規格と製品に合わせた設備

ゲーム内に見える文字や絵に、開発プロジェクト名は入れない。メーカー名とロゴも入れていない。

| 設備 | 合わせた内容 | 根拠 |
|---|---|---|
| 避難口誘導灯 | シンボルの形と比率は告示の別図第1、緑は別図第4の範囲内（xy 0.268, 0.486）。B級で表示面200 mm角、本体 218 × 241 × 48 mm、下端の高さ2.19 m。避難口であるフィールド側の扉だけに付ける | [誘導灯及び誘導標識の基準（平成11年消防庁告示第2号）](https://www.fdma.go.jp/laws/kokuji/assets/h11_kokuji2.pdf)、[東京消防庁の設置基準（下端1.5〜2.5 m）](https://www.tfd.metro.tokyo.lg.jp/content/000099589.pdf)、[パナソニック FA20318C の寸法図](https://www2.panasonic.biz/jp/catalog/lighting/products/nsl/image/preview/doc/FA20318CLE1HINAN.pdf) |
| 消火器 | 標識は赤地に白文字、24 × 8 cm。箱は10型1本用 235 × 600 × 170 mm | [大阪市の標識の基準](https://www.city.osaka.lg.jp/shobo/cmsfiles/contents/0000350/350878/hyousiki.pdf)、[消火器格納箱の図面](https://www.ipros.com/en/product/detail/2001512180/) |
| 扉と枠 | 扉厚40 mm、枠見込112 mm、ステンレス製の沓摺1.5 mm | [日本サッシ協会の鋼製建具の積算資料（扉厚40、枠見込100、沓摺1.5を基準とする）](https://www.jsma.or.jp/Portals/0/images/sikaku/sekisan/steel_sashikae202606.pdf) |
| 押し棒（フィールド側） | 中心の高さ1,006 mm、中央ケース 203 × 70 × 60 mm、機構ケース 57 × 57 mm、出 97 mm | [Von Duprin 98/99 の仕様表](https://cdn.shopify.com/s/files/1/0562/3493/4478/files/Von_Duprin_98.99.pdf) |
| 天井カセット空調 | パネル950 mm角、天井からの出35 mm、吹出口 500 × 83 mm、吸込口597 mm角 | [三菱電機 PLP-P160BWH7 の外形図](https://dl.mitsubishielectric.co.jp/dl/ldg/wink/ssl/wink_doc/m_contents/wink/PAC_SN/plp-p160bwh7_0_sn.pdf) |
| 冷蔵ショーケース | 600 × 650 × 1,895 mm、扉幅586 mm、棚5段の間隔259.5 mm | [フクシマガリレイ MRS-060GWSR の図面](https://webmagic.jpn.com/html/user_data/pdf/MRS-060GWSR.pdf) |
| スイッチ、コンセント | プレート 70 × 120 mm | [パナソニック コスモシリーズワイド21](https://www.cainz.com/g/4989602613138.html) |
| 天井スピーカー | 直径230 mm | [TOAの天井埋込スピーカー](https://www.toa.co.jp/assets/files/pdf/catalog/g-118.pdf) |
| ホワイトボード | 板面 1,810 × 1,210 mm | 馬印 MH46 の板面寸法 |

コンセントの差込口、煙感知器、ドアクローザ、レバーハンドル、ダウンライトの枠は、寸法の載った資料を確認できていないため、一般的な大きさで作った。

## 参考資料

写真や図面は寸法と構成の参考にしただけで、画像は収録していない。

- ZOZOマリンスタジアムのロッカールーム：[改修後の写真と、幅100 × 奥行150 × 高さ228 cm、全席電源付きという寸法](https://baseballking.jp/ns/314841/)、[計画図](https://baseballking.jp/ns/310629/)
- ナショナルズ・パークのビジター用クラブハウス：[平面図、写真、面積1,657平方フィート](https://www.mlb.com/nationals/ballpark/events/indoor-venues/visitors-clubhouse)。部屋の大きさ、ロッカーの間口、角のテレビはこれを基準にした
- シティ・フィールドのビジター用クラブハウス：[46台のロッカーの平面図](https://www.mlb.com/mets/ballpark/hospitality/spaces/visitors-clubhouse)
- ローンデポ・パークのクラブハウス：[写真と、面積2,780平方フィート、42席](https://www.mlb.com/marlins/ballpark/events/spaces/clubhouse)
- ドジャースのクラブハウス：[オーク材のロッカー、電子ネームプレート、LED照明](https://www.mlb.com/news/dodgers-impressed-by-new-clubhouse)
- カブスのクラブハウス：[部屋の構成](https://www.mlb.com/news/cubs-new-clubhouse-a-sight-to-behold-c172182358)、[照明](https://www.bdcnetwork.com/audacy-brings-wireless-lighting-controls-wrigley-fields-new-clubhouse)
- レイズのクラブハウス：[ロッカー細部](https://www.mlb.com/news/rays-get-first-look-at-renovated-home-clubhouse-at-steinbrenner-field)

## 素材の出典

| テクスチャ | 出典 |
|---|---|
| Wood | Poly Haven [Oak Veneer 01](https://polyhaven.com/a/oak_veneer_01)、CC0。色を調整 |
| Fabric | Poly Haven [Scuba Suede](https://polyhaven.com/a/scuba_suede)、CC0。色を抜いて使用 |
| Carpet | ambientCG [Carpet012](https://ambientcg.com/view?id=Carpet012)、CC0。紺に調整し、市松に配置 |
| Rubber、Display、Signs、Light、Reflection | このパッケージ用に作成 |

文字は Oswald、Graduate、Barlow Condensed、Noto Sans JP（いずれもOFLまたはApache License）で画像に描いた。フォントファイルは収録していない。
