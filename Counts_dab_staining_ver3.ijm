// -------- SetUp --------
summaryName = "DAB_measurements.csv"; // Summary output csv.file name
cellsName = "DAB_cells_details.csv";   // Cells output csv.file name
processExtensions = newArray("tif","tiff","jpg","jpeg","png");

//Please change depens on your data.
Dialog.create("INPU ROI Number");
Dialog.addMessage("Enter Your Experiment Information!");
Dialog.addMessage("eg; SCN x10 Figure");
Dialog.addMessage("min Cell size = 5");
Dialog.addMessage("rolling boll = 5");
Dialog.addMessage("tolerance  = 0.05");
Dialog.addMessage("-----------------");
Dialog.addMessage("eg; Plaque x20 Figure");
Dialog.addMessage("min Cell size = 200");
Dialog.addMessage("rolling boll = 50");
Dialog.addMessage("tolerance  = 1.0");
Dialog.addMessage("-----------------");
Dialog.addNumber("min Cell size : ", 5);
Dialog.addNumber("rolling boll : ", 5);
Dialog.addNumber("Auto Watershed : ", 0.05);
Dialog.show;
minCellSize = Dialog.getNumber; // minimum size in Analyze Particles (pixel**2). 
rollingBall = Dialog.getNumber;
tolerance = Dialog.getNumber;


// -------- Body of Macro --------
showMessage("Choose a Image folder for analyzing");	
inputDir = getDirectory("Choose a Image folder for analyzing");
if (inputDir == "") { exit("No folder selected"); }
print("Data directory : "+inputDir);

showMessage("Slect a folder for saving output files.");
saveDir = getDirectory("Slect a folder for save");
if (saveDir == "") { exit("No folder selected"); }
print("Save directory : "+saveDir);

summaryPath = saveDir + summaryName;
cellsPath = saveDir+ cellsName;

// Headers
File.append("minCellSize," + minCellSize, summaryPath);
File.append("rollingBall," + rollingBall, summaryPath);
File.append("tolerance," + tolerance, summaryPath);
File.append("Filename,MeanGray (8bit),Area (pixel^2),Integrated Density (Mean x Area),CellCount, Density (CellCount/Area)", summaryPath);
File.append("Filename,CellIndex,CellMean (8bit),CellArea (pixel^2),Cell Integrated Density (Mean x Area) ,Circularity", cellsPath);

file_list = getFileList(inputDir);
//Array.show(file_list); // If you want to check image list, please comment out.

for (i=0;i < file_list.length; i++){
	file_name = file_list[i];
	if (endsWith(file_name, "/")) continue;
    ok = false;
    for (e=0; e<processExtensions.length; e++) {
        if (endsWith(file_name, "."+processExtensions[e])) { ok = true; break; }
    }
    if (!ok) continue;
		
	else{
		
		image_path = inputDir+file_name;
		
		print("Processing: " + file_name);
        open(image_path);
        winTitle = getTitle();
        selectWindow(winTitle);
        Image.removeScale();
        run("Subtract Background...", "rolling="+rollingBall+" light");
        // Clear previous results
	    run("Clear Results");
	    
	    //Measure : Area, Mean gray values, Integrated density, Shape descriptions
	    //Please madify this setup depends on your analysis.
	    run("Set Measurements...", "area mean integrated shape descriptors redirect=None decimal=3");
	
	    // Reset ROI manager for this image so ROIs don't carry over
	    roiManager("Reset");
	    selectWindow(winTitle);
        //run("Duplicate...", "title=tmp_count");
        //selectWindow("tmp_count");
        //run("Subtract Background...", "rolling=" + rollingBall);
        
        selectWindow(winTitle);
		run("8-bit");
		setAutoThreshold("Default");
		run("Threshold...");
		waitForUser("Please set threshold values.");
		run("Convert to Mask");
		close("Threshold");
		run("Fill Holes");
		run("Adjustable Watershed","tolerance="+tolerance);
		//run("Watershed");
		//waitForUser("Draw an ROI on the image (optional) ");
		//if (selectionType() != -1) {
			//roiManager("Add");
		//}
		
		// Please input ROI number
		Dialog.create("INPU ROI Number");
		Dialog.addNumber("ROI number : ", 4);
		Dialog.show;
		
		roi_region = Dialog.getNumber;
		
		
		for (j=0; j < roi_region ; j++){
			
			
			waitForUser("Draw an ROI on the image (optional) ");
			if (selectionType() != -1) {
				roiManager("Add");
	    	}
			
			// 
			Dialog.create("INPUT DATA");

			Dialog.addMessage("Enter Your Experiment Information!");
			Dialog.addString("Brain Region","SCN");
			
			items = newArray("Left","Right");
			Dialog.addChoice("Left or Right",items);
			
			items2 = newArray("Shell","Core");
			Dialog.addChoice("Shell or Core",items2);
			
			Dialog.addMessage("If you don't need to use 2 choices, please check this!");
			Dialog.addCheckbox("Number",false);
			
			
			Dialog.show;
			
			
			brain_region = Dialog.getString();
			
			side_of_region = Dialog.getChoice();
			specific_region = Dialog.getChoice();
			number = Dialog.getCheckbox();
			
			if (number) label = brain_region+"_Region"+(j+1);
			else{
				label = brain_region+"_"+side_of_region+"_"+specific_region;
			}
			

			run("Measure");
	        mean = getResult("Mean", 0); // Mean gray values
	        area = getResult("Area", 0); // Area
	        intDen = getResult("IntDen", 0); // Integrated density
			
			run("Analyze Particles...", "size="+minCellSize+"-Infinity show=Overlay display clear summarize add");
			
	
			// Number of detected particles
			n = nResults;
			summaryLine = file_name + "-"+label + "," + d2s(mean,3)  + "," + d2s(area,3) + "," + d2s(intDen,3) + "," + n + ","+d2s(n/area,6)+"";
	        File.append(summaryLine, summaryPath);
			// Append per-cell data
			for (k=0; k<n; k++){
			    // getResult expects column names produced by Analyze Particles (Area, Mean, IntDen)
			    cellArea = getResult("Area", k); // Mean gray values (each cell)
			    cellMean = getResult("Mean", k); // Area (each cell)
			    cellIntDen = getResult("IntDen", k); // Integrated density (each cell)
			    circ = getResult("Circ.", k); //Circularity (each cell)
			    line = file_name + "-"+label + "," + (k+1) + "," + d2s(cellMean,3) + "," + d2s(cellArea,3) + "," + d2s(cellIntDen,3)+ "," + d2s(circ,3) + "";
			    File.append(line, cellsPath);
			}
			line = "-----" + "," + "-----" + "," + "-----" + "," + "-----"+ "," + "-----" + "";
			File.append(line, cellsPath);
			
			// Close tmp_count and clear ROIs
			//roiManager("Reset");
			
	        
	        selectWindow(winTitle);
	        roiManager("Show All without labels");
	        run("Flatten");
	        roi_tif = replace(winTitle,".tif","-"+label+"_roi")+".tif";
	        saveAs("Tiff", saveDir + replace(winTitle,".tif","-"+label+"_roi")+".tif");
	        selectImage(roi_tif);
	        close();
	        
	        selectWindow(winTitle);
	        roiManager("Show All with labels");
	        run("Flatten");
	        roi_num_tif = replace(winTitle,".tif","-"+label+"_roi_number")+".tif";
	        saveAs("Tiff", saveDir + replace(winTitle,".tif","-"+label+"_roi_number")+".tif");
	        selectImage(roi_num_tif);
	        close();
	        
	        roiManager("Save", saveDir+replace(winTitle,".tif","-"+label+"_RoiSet.zip"));
	        roiManager("Reset");
	        close("ROI Manager");
	        run("Clear Results");
	        print("-> Done : "+ file_name + "-"+label);
	        roiManager("Reset");
		}
		summaryLine = "-----" + "," + "-----" + "," + "-----" + "," + "-----" + "," + "-----" + "";
	    File.append(summaryLine, summaryPath);
	    line = "-----" + "," + "-----" + "," + "-----" + "," + "-----"+ "," + "-----" + "";
		File.append(line, cellsPath);
		
		
			
	}
	close("ROI Manager");
	close("Results");
	close("Summary");
	selectWindow(winTitle);
	close();
}






//Copyright : Onodera Kaito