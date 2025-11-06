# README for ImageJ / Fiji Macro

## Overview
This macro is for **Fiji / ImageJ**. It sequentially processes images in a folder and, for each manually specified ROI, outputs the following:

- A per-ROI summary (8-bit MeanGray, Area, Integrated Density, number of detected cells, density)  
- Per-cell measurements detected inside each ROI (CellMean (8-bit), CellArea (pixel²), CellIntDen, Circularity)  
- TIFF images showing the ROI (ROI overlay), TIFFs with labeled ROI numbers, and the ROI set exported as a `.zip` file

The workflow assumes manual threshold adjustment (Threshold dialog) and manual ROI specification. You can enter experimental metadata (e.g., Brain Region, Left/Right) to tag output filenames.

---

## Requirements
- **Fiji** (recommended) or ImageJ  
- The **Adjustable Watershed** command requires **MorphoLibJ** (or an equivalent plugin). If `Adjustable Watershed` is not available, the macro will fail at that step.

---

## Macro workflow (processing steps)
1. At startup the macro shows a parameter input dialog (`minCellSize`, `rollingBall`, `tolerance`).  
2. Choose the folder containing images to analyze, then choose the folder for saving outputs.  
3. For each image:
   - Perform background subtraction (`Subtract Background...`) using the `rollingBall` radius.  
   - Convert to 8-bit → Threshold (manual) → Convert to Mask → Fill Holes → Adjustable Watershed (using `tolerance`) to separate objects.  
   - Input the number of ROIs (via a dialog). For each ROI loop, manually draw the ROI and add it to the ROI Manager.  
   - In the **INPUT DATA** dialog, enter experiment metadata (Brain Region, Left/Right, Shell/Core or use the Number flag) to form a label.  
   - Run `Measure` to get ROI Mean/Area/IntDen → run `Analyze Particles` to detect particles above the minimum size → append per-cell measurements to the CSV file.  
   - Save ROI overlays as TIFFs (one without labels, one with numeric labels) and save the ROI set as `<original>-<label>_RoiSet.zip`.  
4. After processing all images, the macro exits. All outputs are saved to the selected `saveDir`.

---

## Quick start (how to run)
1. Launch Fiji.  
2. `Plugins → Macros → Run...` and select the macro (`.ijm`).  
3. Enter parameters in the dialogs when prompted (recommended values below).  
4. Choose the image folder in **Choose a Image folder for analyzing**.  
5. Choose the output folder in **Select a folder for save**.  
6. Images open one by one. In the Threshold dialog, adjust the threshold manually and click **OK**.  
7. In the **INPU ROI Number** dialog, enter the number of ROIs to input for that image (e.g., `4`).  If you calculate whole region, set `1`.
8. Follow the on-screen prompts to draw ROI(s) (Freehand/Polygon recommended) and provide experiment metadata in **INPUT DATA**. 
 If you calculate whole region, click **OK**. 
9. When finished, the CSV files, TIFF overlays, and ROI zip files will be saved to `saveDir`.

---

## Input / Output files (summary)

### Output CSVs (saved in `saveDir`)
- **Header lines (parameter info)**  
  `minCellSize,<value>`  
  `rollingBall,<value>`  
  `tolerance,<value>`


- **`DAB_measurements.csv`** (summary, one row per ROI)

  | Filename-Label| MeanGray (8bit) | Area (pixel^2) | Integrated Density (Mean x Area) | CellCount  Density (CellCount/Area) | 
    | ---| --- | --- | --- | ---| 
    |Slice-4.tif-SCN_Left_Shell | 36.237 |61925 | 2244000 | 377 | 0.006088 |

- **`DAB_cells_details.csv`** (per cell)

  | Filename | CellIndex | CellMean (8bit) | CellArea (pixel^2) | Cell Integrated Density (Mean x Area) | Circularity
    | --- | --- | --- | --- | --- | --- |
    | Slice-4.tif-SCN_Left_Shell | 1 | 255 | 35 | 925 | 0.851

> **Note:** The macro appends lines using `File.append`. If you prefer headers only once or want to overwrite existing files, add logic to remove/overwrite prior files or insert newline characters (`\n`) explicitly.

### Saved images / files
- ROI overlay TIFF (no labels): `<filename>-<label>_roi.tif`  
- ROI overlay TIFF (with numeric labels): `<filename>-<label>_roi_number.tif`  
- ROI set (ROI Manager export): `<filename>-<label>_RoiSet.zip`

---

## Main parameters inside the macro (meaning & recommended values)
- **`minCellSize`** — minimum size for `Analyze Particles` (pixel²)  
  - Default shown in the dialog is `5`.  
  - **Recommended practical range** (depends on image resolution): **5–200** (e.g., `5` for SCN counting, `200` for large plaques).

- **`rollingBall`** — radius for background subtraction (pixels)  
  - Dialog default is `5`. Try values in the range **5–50** depending on background unevenness.

- **`tolerance`** — parameter for `Adjustable Watershed`  
  - Dialog default is `0.05` (example for SCN). Larger structures like plaques may use `1.0`.  
  - Smaller values → more aggressive splitting; larger values → less splitting / more merging.

---

## Usage tips & operational notes
- **Threshold operation**: the macro pauses with `waitForUser("Please set threshold values.");`. After adjusting the threshold, press **OK** to continue. Avoid clicking the Threshold dialog’s **Set** button by mistake.  
- **Adding ROIs**: after drawing an ROI, press **Ctrl+T** or use ROI Manager → **Add** to register it. The macro prompts for ROI drawing in each loop.  
- **Adjustable Watershed**: this command requires MorphoLibJ (or equivalent). If MorphoLibJ is not installed, install it via **Plugins → Update...** in Fiji.  
- **Image scale**: the macro calls `Image.removeScale()`, so it processes in pixel units. To output µm units, either set the image scale beforehand or extend the macro to read and apply image scale.  
- **File types**: `processExtensions` is set to `tif/tiff/jpg/jpeg/png`. Add other extensions as needed. For `.nd2`/`.czi` use Fiji + Bio-Formats.  
- **CSV header duplication**: because the macro appends headers each run, re-running in the same save folder will duplicate header rows. Add pre-run cleanup to remove previous CSVs if required.

---

## Troubleshooting
- **`Adjustable Watershed` not found / Command not found**  
  → Install MorphoLibJ (Fiji → Help → Update…). Alternatively, switch to the standard `Watershed` command, but expect different separation behavior.

- **Circularity (`Circ.`) column missing**  
  → Confirm `run("Set Measurements...", "... shape descriptors ...");` was executed. Depending on ImageJ version, the column name may be `Circ.` or `Circularity`.

- **Over-segmentation or under-segmentation of cells**  
  → Adjust `tolerance` (watershed), `minCellSize` (particle filter), and `rollingBall` (background subtraction). These interact—tune them on a test image first.

- **Unexpected or empty outputs (blank / NaN)**  
  → Check: (1) `Set Measurements` options, (2) `Analyze Particles` options and results table, (3) threshold settings. Inspect the `Results` window manually to identify missing columns or empty values.

- **Cannot open image file types (.nd2/.czi)**  
  → Use Fiji with Bio-Formats plugin.

---

## Suggested enhancements (possible future additions)
- Add **Colour Deconvolution (H DAB)** to threshold the DAB channel specifically (reduces color-based noise).  
- Automatically detect and process an arbitrary number of ROIs (instead of prompting for a count).  
- Save detected outlines / overlays as PNG for QC visualization.  
- Overwrite CSV files instead of appending, or add Excel (`.xlsx`) export.  
- Implement a parameter tuner that estimates optimal `minCellSize` and `tolerance` from representative sample images.

---

## License / attribution
Copyright: **Onodera Kaito**  
You are free to use and modify this macro. Please retain author attribution when redistributing.

---

## Final recommendations
- First test the macro on a **single image** to adjust `minCellSize`, `rollingBall`, `tolerance`, and the threshold so results match expectations, then run the batch.  
- If outputs are not as expected, share the `Results` table (column names + first few rows) and 1–2 example images so targeted tuning suggestions can be provided.
