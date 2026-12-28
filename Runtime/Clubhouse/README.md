# クラブハウス（ロッカールーム）

球場に入る前に立つ、隔離された一室。NPB・MLBのクラブハウスの公開図面、寸法、写真を参考にした架空の部屋で、実在する球場、球団、選手の名称や意匠は使っていない。ネームプレートの姓は一般的なものを並べただけの架空の選手。

`Prefabs/Clubhouse.prefab` をシーンに置けば完成した見た目になる。光はテクスチャに焼き込み済みで、シーンのライトマップ、ライト、Skyboxに依存しない。

## 構成

| 項目 | 値 |
|---|---|
| 内寸 | 14.4 × 12.0 m、天井高 2.75 m（中央の折り上げ部 3.25 m）、北側にグラウンドへの通路 2.8 × 3.0 m |
| 原点 | 部屋中央の柱の足元。Unityの **−Z** がグラウンド側の扉、**−X** が冷蔵庫とシャワー室の扉 |
| ロッカー | 42台。幅 0.92 × 奥行 0.80 × 高さ 2.45 m。中身の違う5種類（`Locker_A`〜`E`）を並べている |
| 三角形 | 約11.6万（画面に入らない分も含む全体）。固有メッシュ21個、約3.1万頂点 |
| マテリアル | 15個 |

- `Model`：FBXの実体。`Door_Field_L` / `Door_Field_R` は蝶番を原点にした別オブジェクトで、静的にしていない。Y軸まわりに回せば開く。
- `Backing`：部屋を囲む暗い箱。面の継ぎ目からシーンの背景が見えるのを防ぐ。
- `Colliders`：床、天井、壁、ロッカー、柱、ソファなどの箱コライダー。タスクチェアとボール入れは通り抜けられる。
- `ReflectionProbe`：部屋の箱に補正した反射。`TX_Clubhouse_Reflection.exr` に焼き込み済み。

## シェーダとテクスチャ

- `VVBC/Clubhouse/Lit`：第2UVの `TX_Clubhouse_Light_Room` / `_Light_Props` を光として掛ける。値は 光 ÷ 4 をsRGBで保存。頂点カラーは色合い、アルファは滑らかさの倍率。全体の明るさは各マテリアルの `_Brightness` で変えられる。
- 画面と電光ネームプレートは `VVBC/Stadium/Display`、冷蔵庫の扉は `VVBC/Stadium/Glass`。
- 同じ種類のロッカーや椅子は、1台分の焼き込みを共有する。
- `TX_Clubhouse_Display`：ネームプレート42枚（512 × 93 px、4列）、天井モニター、ライトボックス、非常口表示。名前はこの画像を差し替えて変える。
- `TX_Clubhouse_Signs`：床のクレスト、作戦ボード、壁の表示、時計。
- `TX_Clubhouse_Gear`：ユニフォーム、グラブ、ボール、バット、飲み物。

## 参考資料

写真や図面は寸法と構成の参考にしただけで、画像は収録していない。

- ZOZOマリンスタジアムのロッカールーム：[改修後の写真と、幅100 × 奥行150 × 高さ228 cm、全席電源付きという寸法](https://baseballking.jp/ns/314841/)、[計画図](https://baseballking.jp/ns/310629/)
- ナショナルズ・パークのビジター用クラブハウス：[平面図、写真、面積1,657平方フィート](https://www.mlb.com/nationals/ballpark/events/indoor-venues/visitors-clubhouse)。部屋の大きさ、ロッカーの間口、中央の柱、角のテレビはこれを基準にした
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
| Leather | ambientCG [Leather026](https://ambientcg.com/view?id=Leather026)、CC0。色を抜いて使用 |
| Rubber、Display、Signs、Light、Reflection | このパッケージ用に作成 |
| Gear | このパッケージ用に作成。グラブは `Runtime/Gloves` の内野手用グラブを300三角形に簡略化して焼き込んだもので、元のグラブの利用条件に従う |

文字は Oswald、Graduate、Barlow Condensed、Yellowtail、Permanent Marker、Noto Sans JP、Yomogi（いずれもOFLまたはApache License）で画像に描いた。フォントファイルは収録していない。
