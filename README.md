Written in MATLAB R2024a and organized into several key classes:

- MouseBehaviorController: The main controller that controls experiment logic, manages trial progression, and interacts with various sub-managers.
- GUIManager: Handles the creation and updating of the graphical user interface, including different tabs for stimulation, control, and early training.
- TeensyInterface: Manages the serial port connection with the Teensy board for sending experiment parameters and parsing incoming data.
- StimulationManager: Generates and manages odor (stimulus) lists for each experimental group, with the ability to update stimulus probability during the experiment.
- DataManager: Handles session data management and trial data logging including event recording, analog data acquisition (e.g., sniff signals), and merging trial files.
- PlotManager: Provides real-time plotting of experimental data (raw data, cumulative success rate, odor-based performance, etc.) and a sniff plot.
- CameraManager: Controls the USB camera preview (on/off and live view) by managing webcam selection and resolution settings.
- ExperimentParams: Stores and manages experiment parameters such as trial timing, reward duration, odor parameters, and sampling rates.
- GroupData: A lightweight class that allows easy sharing and updating of group-specific data across different components using MATLAB’s handle mechanism.


Hardware Requirements
-  A USB camera for live preview.
-  A Teensy board connected via a serial port.
-  MATLAB R2019b or later (for serialport support).


Usage
Start the Experiment
In MATLAB, 
controller = MouseBehaviorController();
controller.startExperiment();

Using the GUI
The GUI opens with tabs for stimulation/acquisition, control, and early training. Use the provided buttons and fields to modify experiment parameters and monitor progress.

Stopping the Experiment
Stop the experiment either through the GUI using the “Stop Experiment” button or by calling:
controller.stopExperiment();

Data Logging
Trial data is automatically logged into session folders (by default under C:\temp). Metadata and trial files can be merged post-experiment for further analysis.

Code Structure

src/

 ├── MouseBehaviorController.m
 
 ├── GUIManager.m
 
 ├── TeensyInterface.m
 
 ├── StimulationManager.m
 
 ├── PlotManager.m
 
 ├── CameraManager.m
 
 ├── ExperimentParams.m

