# 球場マテリアルのテクスチャ

`Ballpark.blend` では Principled BSDF を使い、Unity の Mochie/Standard に移すための Metallic / Roughness ワークフローに対応させています。BlenderのノードはMochieシェーダそのものではないため、Unity側ではマテリアル設定が必要です。

| Blenderマテリアル | テクスチャ・値 | Unity側の設定目安 |
|---|---|---|
| MT_InfieldSoil | CC0/BaseballPlayground_RedClay_Albedo.png、BaseballPlayground_NormalGL.jpg、BaseballPlayground_Roughness.jpg | Mochie/Standard の Metallic ワークフロー。Base Color、Normal Map、Roughness に各画像を設定。Metallic 0、Normal強度 0.65。UVは3 mごとに1反復 |
| MT_FieldTurf | CC0/Grass001_Field_Albedo.png、Grass001_NormalGL.png、Grass001_Roughness.png | Metallic ワークフロー。Base Color、Normal Map、Roughness に各画像を設定。Metallic 0、Normal強度 0.45。UVは1.4 mごとに1反復 |
| MT_Base | TX_Base_ClayDusted_Albedo.png、TX_Base_Normal.png | Base Color、Normal Map に各画像を設定。Metallic 0、Roughness 0.72 |
| MT_HomeBase | 白色のゴム | Metallic 0、Roughness 0.8 |
| Pitching Plate \| white rubber | 白色のゴム | Metallic 0、Roughness 0.8 |
| MT_Lines | 白色ライン | Metallic 0、Roughness 0.96。深度補正はUnity側で別途設定 |
| MT_SeatRows | TX_SeatRows16.png（RGB＋アルファ） | Wrap ModeをRepeat、Mochie側でアルファカットアウトを設定。裏側からも見せる場合は両面描画を設定 |

Base ColorはsRGB、NormalはUnityのNormal Mapとして、RoughnessはsRGBを無効にしたデータテクスチャとして取り込みます。FBXは `Unity_Exports` に出力していますが、Unity側のMochieマテリアル設定と、UV、法線方向、ライティング、深度補正の確認は別途必要です。

## 出典と加工

- 土：Poly Haven [Baseball Playground](https://polyhaven.com/a/baseball_playground)、CC0。512 px画像は [nAchy7/Tenisの公開ミラー](https://github.com/nAchy7/Tenis/blob/main/assets/LICENSES.md) から取得し、ミラーに記載されたSHA-256を検証しました。`BaseballPlayground_RedClay_Albedo.png` は元のアルベドを赤土に近づけた加工版です。NormalGL・Roughnessはミラーからの画像です。
- 芝：ambientCG [Grass001](https://ambientcg.com/view?id=Grass001)、CC0。512 px画像は [Vestigeの公開ミラー](https://github.com/milnet01/Vestige/blob/main/ASSET_LICENSES.md) から取得し、Git blob SHAを検証しました。`Grass001_Field_Albedo.png` は元のアルベドを球場の芝に合わせて色調整したものです。`Grass001_Roughness.png` はミラーの `Grass001_AORoughHeight.png` のGチャンネルを抽出したものです。元画像は天然芝の表現であり、人工芝の繊維を撮影した素材ではありません。
- ベース：既存の `TX_Base_Albedo.png` を土素材と合成して `TX_Base_ClayDusted_Albedo.png` を作成しています。ノーマルは既存の `TX_Base_Normal.png` です。既存ベース画像はVVBCアセット `Packages/org.vvbc.assets/Runtime/Props/Textures` からコピーしたもので、CC0とは確認していません。加工版もその素材の利用条件に従います。
- 座席：`TX_SeatRows16.png` は本プロジェクト用に作成した座席列の簡略画像です。透明部分で座席間の隙間と通路を表します。`TX_SeatBlock10.png` は旧配置用として保持しています。

既存の土と芝のUVは `UVMap_BeforePBR` として保持し、現在の `UVMap` はXY平面投影です。古い `TX_Clay_*` と `TX_TurfLight_*` も互換用に保持しています。各 `MetallicSmoothness` のアルファを反転した `Roughness` 画像は以前の素材向けです。

Mochieの設定については [Standard Shader公式ドキュメント](https://github.com/MochiesCode/Mochies-Unity-Shaders/wiki/Standard-Shader) を参照してください。

## ダグアウト・ブルペン・フェンスのPBR

追加画像は `CC0/Stadium/` に収録。下表の密度は512 pxタイルとモデルのメートル寸法から求めた基準値。近景の革目、床、壁に別々の縮尺を使う。金網と電話の絵柄は従来のUVを使う。

| 対象 | BaseColor | 共用の法線・粗さセット | 1反復 | 基準密度 |
|---|---|---|---:|---:|
| ダグアウト床・階段・基礎・スタンド下通路 | Concrete | Floor | 0.70 m | 731 px/m |
| カメラ席床 | ServiceFloor | Floor | 0.82 m | 624 px/m |
| ダグアウト構造・ブルペン腰壁・フィールド側フェンス壁面 | StadiumGreen | Wall | 1.00 m | 512 px/m |
| 背もたれ・座面・手すりのクッション | SeatNavy / BenchNavy | Grain | 0.32 m | 1,600 px/m |
| 黄色の上端パッド | PadGold | Grain | 0.42 m | 約1,219 px/m |
| ブルペン人工芝・練習マウンド | 既存の芝・土セット | 既存 | 0.72 / 0.62 m | 711 / 826 px/m |

カメラ席、ダグアウトの床・椅子・手すり・階段、スタンド下の通路は `BallparkDugouts` に置き換えた。その模様と光は `Stadium/TX_Fittings_*` にあり、構成は [球場のREADME](../README.md) に書いてある。上の表のうち、ダグアウト床・階段・基礎・スタンド下通路、カメラ席床、背もたれ・座面・手すりのクッションの行は、描画を切った元の部品の設定。

Poly Haven の [Concrete Floor 02](https://polyhaven.com/a/concrete_floor_02)、[Painted Concrete](https://polyhaven.com/a/painted_concrete)、[Brown Leather](https://polyhaven.com/a/brown_leather) を使用。[CC0 1.0 による利用条件](https://polyhaven.com/license)を確認した。これら3素材の今回の加工は、アルベドの球場色への調整、粗さの調整、Unity用のSmoothnessへの反転。塗装壁は使い込まれた模様のコントラストを弱めた。革の素材はクッション表皮の細かいシボとして使用。

取得元は [Poly Haven テクスチャの公開ミラー（固定リビジョン）](https://github.com/Papyszoo/CC0-Public-Domain-Textures/tree/84af0b4614c22c9028143da786fe6f9889bfee70/packs/polyhaven-textures/textures)。各素材の `_albedo.ktx2`、`_normal.ktx2`、`_roughness.ktx2` の9ファイルを取得し、Git blob SHAと取得バイトを照合して512 × 512の原寸でデコードした。

Unityでは `*_BaseColor.png` はsRGB、`*_NormalGL.png` はNormal Map。Roughness入力を使う場合は `*_Roughness.png` をLinearで使用。Unity StandardのMetallic入力には代わりに `*_MetallicSmoothness.png` をLinearで設定し、Smoothnessの取得元をMetallic Alpha、倍率を1にする。RGBは非金属の0、Aは1−Roughness。各タイルはRepeat、Mip Maps有効、Tiling 1 × 1。Blender用のBase Color・法線・粗さはblendとFBXに埋め込み済み。Unity用のパック画像は外部ファイルとして同梱。

