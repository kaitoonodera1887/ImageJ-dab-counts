# README for ImageJ / Fiji マクロ（日本語）

## 概要
このマクロは **Fiji / ImageJ** 用で、フォルダ内の画像を順次処理し、ROI（手動指定）ごとに以下を出力します：

- ROI 単位のサマリ（8-bit MeanGray、面積、積分密度、検出セル数、密度）  
- ROI 内で検出された各セルの計測値（CellMean（8bit）、CellArea（pixel²）、CellIntDen、Circularity）  
- ROI を描画した画像（ROI を表示した状態の TIFF）と、番号表示付き TIFF、ROIセット（`.zip`）も保存します。

ワークフローは手動閾値調整（Threshold ダイアログ）と手動 ROI 指定を前提としています。実験メタデータ（Brain Region や Left/Right 等）を入力して、出力ファイル名にラベルを付与できます。

---

## 必要環境
- **Fiji（推奨）** または ImageJ  
- `Adjustable Watershed` を使うためには **MorphoLibJ**（または同等のプラグイン）が必要です（`Adjustable Watershed` が見つからないとエラーになります）。

---

## マクロの概要（処理の流れ）
1. 実行時にパラメータ入力ダイアログが出ます（`minCellSize` / `rollingBall` / `tolerance`）。  
2. 解析対象の画像フォルダを選択 → 出力先フォルダを選択。  
3. 各画像について：
   - 背景除去（`Subtract Background...`）を実行（`rollingBall` に基づく）。  
   - 8-bit に変換 → Threshold（手動）→ Mask に変換 → Fill Holes → Adjustable Watershed（`tolerance`）で分離。  
   - ループ回数（ROI数）をダイアログで入力。各ループで ROI を手動で描画して ROI Manager に追加。  
   - 「INPUT DATA」ダイアログで実験情報（Brain Region，Left/Right，Shell/Core または Number フラグ）を入力し、ラベルを作成。  
   - `Measure`（ROI の Mean / Area / IntDen 取得）→ `Analyze Particles`（指定した最小サイズ以上の粒子を検出）→ セル単位の計測値を CSV に追記。  
   - ROI を表示した状態の画像（ROI のみの TIFF、および番号付き TIFF）を保存、ROI マネージャーを `.zip` で保存。  
4. すべての画像の処理が終わるとマクロ終了。出力は指定した `saveDir` に保存されます。

---

## 実行方法（クイックスタート）
1. Fiji を起動。  
2. `Plugins → Macros → Run...` でマクロ（`.ijm`）を選択して実行。  
3. 表示されるダイアログでパラメータを入力（以下の推奨値参照）。  
4. 「Choose a Image folder for analyzing」で画像フォルダを選択。  
5. 「Select a folder for save」で出力フォルダを選択。  
6. 各画像が順に開きます。Threshold ダイアログで閾値を手動で調整して **OK**。  
7. `INPU ROI Number` ダイアログに ROI 個数を入力（例：4）。全体で計測する場合は、1を設定。  
8. 画面の指示に従い ROI を描き（Freehand/Polygon 推奨）、必要に応じて実験情報を入力（`INPUT DATA`）。  全体で行う場合は、描画せずに**OK**。
9. 処理終了後、`saveDir` に CSV と TIFF、ROI zip が保存されます。

---

## 入出力ファイル（概要）
### 出力 CSV（保存先：`saveDir`）
- **ヘッダ行（パラメータ情報）**  
  `minCellSize,<value>`  
  `rollingBall,<value>`  
  `tolerance,<value>`

- `DAB_measurements.csv`（サマリ。各行は ROI 単位）

    | Filename-Label| MeanGray (8bit) | Area (pixel^2) | Integrated Density (Mean x Area) | CellCount  Density (CellCount/Area) | 
    | ---| --- | --- | --- | ---| 
    |Slice-4.tif-SCN_Left_Shell | 36.237 |61925 | 2244000 | 377 | 0.006088 |

- `DAB_cells_details.csv`（セル単位）

    | Filename | CellIndex | CellMean (8bit) | CellArea (pixel^2) | Cell Integrated Density (Mean x Area) | Circularity
    | --- | --- | --- | --- | --- | --- |
    | Slice-4.tif-SCN_Left_Shell | 1 | 255 | 35 | 925 | 0.851


> 注：スクリプト内で `File.append` によって追記されます。必要ならヘッダ行に改行（`\n`）を明示的に入れるか、既存ファイルを上書きするロジックを追加すると良いです。

### 保存される画像 / ファイル
- ROI を表示した TIFF（ラベル無し）: `<file name>-<label>_roi.tif`  
- ROI を表示した TIFF（番号付きラベル表示）: `<file name>-<label>_roi_number.tif`  
- ROI セット（ROI Manager の内容）: `<file name>-<label>_RoiSet.zip`

---

## マクロ内で設定する主なパラメータ（説明と推奨値）
- `minCellSize`（Analyze Particles の最小サイズ、ピクセル²）  
- スクリプトのダイアログ既定値は `5`。  
- **推奨実値**（画像解像度次第）： **5〜200**（例：SCN カウントなら `5`、Plaque のような大きな構造なら `200`）。  
- `rollingBall`（背景除去の半径、ピクセル）  
- ダイアログ既定値は `5`。画像の背景ムラに合わせて `5〜50` 程度を試してください。  
- `tolerance`（Adjustable Watershed のパラメータ）  
- ダイアログ既定値は `0.05`（SCN 例）。Plaque などでは `1.0` など大きめに。  
- 小さい値 → 細かく分割、 大きい値 → 統合しやすくなる。

---

## 使い方のポイント / 操作上の注意
- **Threshold の操作**：`waitForUser("Please set threshold values.");` で停止します。閾値を設定したら **OK** を押して続行してください。Threshold ダイアログの **Set** ボタンを誤って押すと意図しない設定になる場合があるため注意してください。  
- **ROI の追加**：ROI を描いたら **Ctrl+T**（または ROI Manager の `Add`）で ROI Manager に登録してください。マクロは各ループごとに ROI の描画を促します。  
- **Adjustable Watershed**：このコマンドは MorphoLibJ 等のプラグインが必要です。Fiji に MorphoLibJ が導入されていない場合は **Plugins → Update…** で導入してください。  
- **画像スケール**：マクロは最初に `Image.removeScale()` を呼んでおり、ピクセル単位で処理します。µm 単位で出力したい場合は、画像にスケール情報を設定するか、マクロを拡張してスケールを読み取って補正してください。  
- **ファイル形式**：`processExtensions` は現在 `tif/tiff/jpg/jpeg/png` に設定されています。ほかの形式を扱う場合はリストに追加してください（.nd2/.czi を扱うなら Fiji + Bio-Formats が必要）。  
- **CSV ヘッダの重複**：現在の実装はヘッダを毎回 `File.append` するため、同じ保存フォルダに繰り返して実行するとヘッダ行が重複します。必要ならマクロの最初で古いファイルを削除する処理を追加してください。

---

## トラブルシューティング
- **Adjustable Watershed が見つからない / Command not found**  
→ MorphoLibJ 等のプラグインをインストールしてください（Fiji の `Help → Update…` から追加）。代替として通常の `Watershed` コマンドへ切り替えも可能です（ただし分割の挙動が異なります）。  
- **Circularity（Circ.）列が出ない**  
→ `run("Set Measurements...", "... shape descriptors ...");` が効いているか確認してください。ImageJ のバージョンによって列名は `Circ.` か `Circularity` のどちらかの場合があります。  
- **細胞が過剰に分離される / 結合される**  
→ `tolerance`（watershed）と `minCellSize`（粒子フィルタ）を調整してください。`rollingBall`（背景除去半径）も影響します。  
- **出力が期待どおりでない（空欄や NaN）**  
→ 1) `Set Measurements` の設定、2) Analyze Particles 実行オプション、3) しきい値設定の順で確認してください。`Results` テーブルを手動で確認すると原因が分かりやすくなります。

---

## 追加で実装できる改善（提案）
- Colour Deconvolution（H DAB）を追加して、DAB チャネルのみで二値化を行う（色由来のノイズを減らせます）。  
- ROI 数を自動で読み取って任意個処理する（現在はユーザーが数を入力）。  
- 検出輪郭・オーバーレイを PNG で保存して QC 用の可視化を強化。  
- CSV の上書き（追記ではなく）動作、または Excel（.xlsx）出力に対応。  
- パラメータチューナ（代表画像を使って最適な `minCellSize` や `tolerance` を推定）。

---

## 注意（ライセンス等）
著作権：**Onodera Kaito**  
用途や改変は自由ですが、再配布時は著作者表記を残してください。

---

## 最後に（推奨）
- まずは画像 1 枚でパラメータ（`minCellSize` / `rollingBall` / `tolerance` / 閾値）を調整し、期待する結果が得られることを確認してからバッチ処理を行ってください。  
- 何か出力が期待と異なる場合は、`Results` ウィンドウの中身（列名と最初の数行）と、実際の画像サンプル（1〜2 枚）を教えていただければ、具体的なチューニング案を作成します。
