classdef GUIManager < handle
    % GUIMANAGER
    % Manages the graphical user interface for the Mouse Behavior Task.
    % Handles creation and update of various panels, buttons, and indicators
    % for the Stimulation/Acquisition, Control, and Early Training tabs.
    properties
        %% Main Figure, TabGroup
        MainFig     matlab.ui.Figure
        TabGroup    matlab.ui.container.TabGroup

        %% Three Tabs
        StimTab     matlab.ui.container.Tab
        ControlTab  matlab.ui.container.Tab
        EarlyTab    matlab.ui.container.Tab

        %% --------------- Connection Status --------------
        ConnectionStatusLabel matlab.ui.control.Label

        %% -----------(1) Stimulation/Acquisition tab ----------------
        % Indicators panel
        StimIndicatorPanel        matlab.ui.container.Panel
        Stim_OdorLamp             matlab.ui.control.Lamp
        Stim_LickALamp            matlab.ui.control.Lamp
        Stim_LickBLamp            matlab.ui.control.Lamp
        Stim_RewardALamp          matlab.ui.control.Lamp
        Stim_RewardBLamp          matlab.ui.control.Lamp
        Stim_SniffPlotButton      matlab.ui.control.Button
        Stim_CameraButton         matlab.ui.control.Button

        % Lick Mode Panel
        LickModeGroup             matlab.ui.container.ButtonGroup
        SinglePortRadio           matlab.ui.control.RadioButton
        DualPortRadio             matlab.ui.control.RadioButton

        % Group Panels (1~4)
        GroupPanel(1,4)           matlab.ui.container.Panel
        GroupEnableCheck(1,4)     matlab.ui.control.CheckBox
        GroupTrialInput(1,4)      matlab.ui.control.NumericEditField
        GoOdorDropdown(1,4)       matlab.ui.control.DropDown
        NoGoPanel(1,4)            matlab.ui.container.Panel
        NoGoCheckBox(4,10)        matlab.ui.control.CheckBox  % (group, odorIndex)

        % Sampling Panel
        SamplingPanel             matlab.ui.container.Panel
        SniffEnableCB             matlab.ui.control.CheckBox
        SniffRateDropdown         matlab.ui.control.DropDown
        LickEnableCB              matlab.ui.control.CheckBox
        LickRateDropdown          matlab.ui.control.DropDown


        %% ------------- (2) Control tab -------------
        % Indicators (Control Tab)
        Ctrl_IndicatorPanel       matlab.ui.container.Panel
        Ctrl_OdorLamp             matlab.ui.control.Lamp
        Ctrl_LickALamp            matlab.ui.control.Lamp
        Ctrl_LickBLamp            matlab.ui.control.Lamp
        Ctrl_RewardALamp          matlab.ui.control.Lamp
        Ctrl_RewardBLamp          matlab.ui.control.Lamp
        Ctrl_SniffPlotButton      matlab.ui.control.Button
        Ctrl_CameraButton         matlab.ui.control.Button

        % General Settings
        Ctrl_GeneralPanel         matlab.ui.container.Panel
        Ctrl_PathLabel            matlab.ui.control.Label
        Ctrl_PathButton           matlab.ui.control.Button
        Ctrl_MouseIDField         matlab.ui.control.EditField
        Ctrl_NotesField           matlab.ui.control.TextArea

        % Controls
        Ctrl_ControlsPanel        matlab.ui.container.Panel
        Ctrl_TrialTimeField       matlab.ui.control.NumericEditField
        Ctrl_RewardDurationField  matlab.ui.control.NumericEditField
        Ctrl_OdorDurationField    matlab.ui.control.NumericEditField
        Ctrl_LickLatencyField     matlab.ui.control.NumericEditField
        Ctrl_RewardWindowField    matlab.ui.control.NumericEditField
        Ctrl_DetectionModeDD      matlab.ui.control.DropDown
        Ctrl_GoFreqField          matlab.ui.control.NumericEditField

        % Experiment Status
        Ctrl_StatusPanel          matlab.ui.container.Panel
        Ctrl_TotalTrialsLabel     matlab.ui.control.Label
        Ctrl_CurrentGroupLabel    matlab.ui.control.Label
        Ctrl_GroupTrialLabel      matlab.ui.control.Label
        Ctrl_CurrentOdorLabel     matlab.ui.control.Label
        Ctrl_NextOdorLabel        matlab.ui.control.Label
        Ctrl_OdorStatusLabel      matlab.ui.control.Label
        Ctrl_SimulationInfoText   matlab.ui.control.TextArea

        % Buttons Panel (Start/Stop/Pause)
        Ctrl_ButtonsPanel         matlab.ui.container.Panel
        Ctrl_StartButton          matlab.ui.control.Button
        Ctrl_StopButton           matlab.ui.control.Button
        Ctrl_PauseButton          matlab.ui.control.StateButton


        %% ------------- (3) Early Training tab ------------
        % Indicators (Early)
        EarlyIndicatorPanel       matlab.ui.container.Panel
        Early_OdorLamp            matlab.ui.control.Lamp
        Early_LickALamp           matlab.ui.control.Lamp
        Early_LickBLamp           matlab.ui.control.Lamp
        Early_RewardALamp         matlab.ui.control.Lamp
        Early_RewardBLamp         matlab.ui.control.Lamp
        Early_SniffPlotButton     matlab.ui.control.Button
        Early_CameraButton        matlab.ui.control.Button

        % Early General Settings
        EarlyGeneralPanel         matlab.ui.container.Panel
        EarlyPathLabel            matlab.ui.control.Label
        EarlyPathButton           matlab.ui.control.Button
        EarlyMouseIDField         matlab.ui.control.EditField
        EarlyNotesField           matlab.ui.control.TextArea

        % Early Controls
        EarlyControlsPanel        matlab.ui.container.Panel
        EarlyTrialTimeField       matlab.ui.control.NumericEditField
        EarlyRewardDurationField  matlab.ui.control.NumericEditField
        EarlyOdorDurationField    matlab.ui.control.NumericEditField
        EarlyLatencyField         matlab.ui.control.NumericEditField
        EarlyRewardWinField       matlab.ui.control.NumericEditField
        EarlyGoFreqField          matlab.ui.control.NumericEditField

        % Reward Option
        EarlyRewardMethodGroup    matlab.ui.container.ButtonGroup
        EarlyWithOdorRadio        matlab.ui.control.RadioButton
        EarlyNoOdorRadio          matlab.ui.control.RadioButton

        EarlyRewardWithOdorPanel  matlab.ui.container.Panel
        EarlyRewardModeGroup      matlab.ui.container.ButtonGroup
        EarlyAlwaysRadio          matlab.ui.control.RadioButton
        EarlyCondNoLatRadio       matlab.ui.control.RadioButton
        EarlyStandardCondRadio    matlab.ui.control.RadioButton

        EarlyRewardNoOdorPanel    matlab.ui.container.Panel
        EarlyNoOdorPortGroup      matlab.ui.container.ButtonGroup
        EarlyPortARadio           matlab.ui.control.RadioButton
        EarlyPortBRadio           matlab.ui.control.RadioButton
        EarlyNoOdorTimeField      matlab.ui.control.NumericEditField
        EarlyNoOdorTrialsField    matlab.ui.control.NumericEditField

        % Early Buttons Panel
        Early_ButtonsPanel        matlab.ui.container.Panel
        Early_StartButton         matlab.ui.control.Button
        Early_StopButton          matlab.ui.control.Button
        Early_PauseButton         matlab.ui.control.StateButton

        % Manual Reward Panel
        Early_ManualRewardPanel   matlab.ui.container.Panel
        ManualRewardAButton       matlab.ui.control.Button
        ManualRewardBButton       matlab.ui.control.Button

        Controller                % MouseBehaviorController 
    end

methods
    function obj = GUIManager(ctrl)
        obj.Controller = ctrl;  % store reference to the controller and create the UI 
         
        createUI(obj);
    end

    function delete(obj)
        if ~isempty(obj.MainFig) && isvalid(obj.MainFig)    % Delete the main figure if it is valid
            delete(obj.MainFig);
        end
    end

    function modeVal = getCurrentMode(obj)
        % Returns 1 if EarlyTab is selected, otherwise 0
        if obj.TabGroup.SelectedTab == obj.EarlyTab
            modeVal = 1;
        else
            modeVal = 0;
        end
    end

    function setExperimentRunning(obj, isRunning)
        % Updates UI based on the current experiment status
        if isRunning
            obj.Ctrl_StartButton.Enable = 'off';
            obj.Ctrl_StopButton.Enable = 'on';
            obj.Ctrl_PauseButton.Enable = 'on';
            obj.Ctrl_OdorStatusLabel.Text = 'Running';
        else
            obj.Ctrl_StartButton.Enable = 'on';
            obj.Ctrl_StopButton.Enable = 'off';
            obj.Ctrl_PauseButton.Enable = 'off';
            obj.Ctrl_OdorStatusLabel.Text = 'Idle';
        end
    end

    function updateTrialInfo(obj, globalTrials, groupNum, trialNum, currentGroupTrials, odorNum, nextOdor)
        % Updates the trial progress status in the UI
        obj.Ctrl_TotalTrialsLabel.Text = sprintf('%d', globalTrials);
        obj.Ctrl_CurrentGroupLabel.Text = sprintf('Group %d', groupNum);
        obj.Ctrl_GroupTrialLabel.Text = sprintf('%d/%d', trialNum, currentGroupTrials);
        obj.Ctrl_CurrentOdorLabel.Text = sprintf('Odor %d', odorNum);
        obj.Ctrl_NextOdorLabel.Text    = sprintf('Next Odor %d', nextOdor);
    end

    function updateStimulationInfo(obj)
        % Finds the indices of all selected groups (multiple groups can be checked)
        selectedGroupIdx = find(arrayfun(@(chk) chk.Value, obj.GroupEnableCheck));

        % If no group is selected, display "No group selected"
        if isempty(selectedGroupIdx)
            obj.Ctrl_SimulationInfoText.Value = {'No group selected'};
            return;
        end

        infoList = {};
        % For each selected group, retrieve and format the information
        for i = 1:length(selectedGroupIdx)
            gNum = selectedGroupIdx(i);
            % if the group is valid and enabled
            if gNum < 1 || gNum > numel(obj.Controller.groupData) || ~obj.Controller.groupData(gNum).enabled
                continue;
            end

            nTrials   = obj.Controller.groupData(gNum).nTrials;
            goOdor    = obj.Controller.groupData(gNum).goOdor;
            noGoOdors = obj.Controller.groupData(gNum).noGoList;

            if isempty(noGoOdors)
                noGoStr = 'None';
            else
                noGoStr = sprintf('%d ', noGoOdors);
            end

            % Append the formatted group information to the list
            infoLine = sprintf('Group %d: Number of Trials: %d, Go Odor: %d, No-Go Odors: %s', ...
                           gNum, nTrials, goOdor, noGoStr);
            infoList{end+1} = infoLine;
        end

        % If the info list is empty, display "No group selected"
        if isempty(infoList)
            obj.Ctrl_SimulationInfoText.Value = {'No group selected'};
        else
            obj.Ctrl_SimulationInfoText.Value = infoList;
        end
    end


    function setStatusText(obj, text, color)
        % Sets the status text and its font color in the Control tab.
        obj.Ctrl_OdorStatusLabel.Text = text;
        obj.Ctrl_OdorStatusLabel.FontColor = color;
    end

    function setLickAIndicator(obj, isActive)
        % Updates the color of the Lick A lamp based on its active status.
        if isActive
            obj.Ctrl_LickALamp.Color = [1, 0, 0]; % 빨강
        else
            obj.Ctrl_LickALamp.Color = [0, 1, 0]; % 초록
        end
    end

    function setLickBIndicator(obj, isActive)
        % Updates the color of the Lick B lamp based on its active status.
        if isActive
            obj.Ctrl_LickBLamp.Color = [1, 0, 0]; % Red
        else
            obj.Ctrl_LickBLamp.Color = [0, 1, 0]; % Green
        end
    end
end

    methods (Access = private)
        function createUI(obj)
            % Create the main UI components.
            obj.MainFig = uifigure('Name','Mouse Behavior Task','Position',[20,55,670,870]);
            obj.MainFig.CloseRequestFcn = @(~,~) delete(obj.Controller);

            % Top Connection Status
            uilabel(obj.MainFig,'Text','Connection Status:', ...
                'Position',[30,840,120,22], 'FontWeight','bold');
            obj.ConnectionStatusLabel = uilabel(obj.MainFig, ...
                'Text','Disconnected','Position',[160,840,120,22],...
                'FontColor','red');

            % TabGroup
            obj.TabGroup = uitabgroup(obj.MainFig,'Position',[10,10,650,830], ...
                'SelectionChangedFcn', @(src, event) obj.onTabChanged(event));
            obj.StimTab   = uitab(obj.TabGroup,'Title','Stimulation/Acquisition');
            obj.ControlTab= uitab(obj.TabGroup,'Title','Control');
            obj.EarlyTab  = uitab(obj.TabGroup,'Title','Early Training');

            % (1) Stimulation Tab 
            createStimIndicators(obj);
            createLickModePanel(obj);
            createGroupPanels(obj);
            createSamplingPanel(obj);

            % (2) Control Tab 
            createControlPanels(obj);
            createControlIndicators(obj);

            % (3) Early Tab 
            createEarlyIndicators(obj);
            createEarlyGeneralSettings(obj);
            createEarlyControls(obj);
            createEarlyRewardOption(obj);
            createEarlyButtons(obj);
            createEarlyManualReward(obj);

            % 4 update stimulation info


        end

        function onTabChanged(obj, event)
            % Callback for when the tab selection is changed.
            % If the Control tab is selected, update the stimulation info.
            if event.NewValue == obj.ControlTab
                obj.updateStimulationInfo();
            end
        end



    end

    %% ===================== (1) Stimulation 탭 =======================
    methods (Access=private)
        function createStimIndicators(obj)
            obj.StimIndicatorPanel = uipanel(obj.StimTab,'Title','Indicators',...
                'Position',[20,700,610,80]);

            uilabel(obj.StimIndicatorPanel,'Text','Odor',...
                'Position',[20,45,40,15]);
            obj.Stim_OdorLamp = uilamp(obj.StimIndicatorPanel,...
                'Position',[20,20,20,20], 'Color',[0 1 0]);

            uilabel(obj.StimIndicatorPanel,'Text','Lick A',...
                'Position',[70,45,50,15]);
            obj.Stim_LickALamp = uilamp(obj.StimIndicatorPanel,...
                'Position',[70,20,20,20],'Color',[0 1 0]);

            uilabel(obj.StimIndicatorPanel,'Text','Reward A',...
                'Position',[130,45,60,15]);
            obj.Stim_RewardALamp = uilamp(obj.StimIndicatorPanel,...
                'Position',[130,20,20,20],'Color',[0 1 0]);

            uilabel(obj.StimIndicatorPanel,'Text','Lick B',...
                'Position',[180,45,50,15]);
            obj.Stim_LickBLamp = uilamp(obj.StimIndicatorPanel,...
                'Position',[180,20,20,20],'Color',[0 1 0]);

            uilabel(obj.StimIndicatorPanel,'Text','Reward B',...
                'Position',[230,45,60,15]);
            obj.Stim_RewardBLamp = uilamp(obj.StimIndicatorPanel,...
                'Position',[230,20,20,20],'Color',[0 1 0]);

            obj.Stim_SniffPlotButton = uibutton(obj.StimIndicatorPanel,'push',...
                'Text','Hide Sniff Plot','BackgroundColor','green',...
                'Position',[360,25,90,20],...
                'ButtonPushedFcn',@(btn,~) onSniffPlotButton(obj,btn));

            obj.Stim_CameraButton = uibutton(obj.StimIndicatorPanel,'push',...
                'Text','Camera','BackgroundColor','blue',...
                'Position',[480,25,80,30],...
                'ButtonPushedFcn',@(btn,~) onCameraButton(obj));
        end

        function createLickModePanel(obj)
            obj.LickModeGroup = uibuttongroup(obj.StimTab,'Title','Lick Mode',...
                'Position',[20,670,610,50],...
                'SelectionChangedFcn',@(bg,evt) onLickModeChanged(obj, evt.NewValue.Text));
            obj.SinglePortRadio = uiradiobutton(obj.LickModeGroup,'Text','Single Port Lick',...
                'Position',[10,10,150,20],'Value',true);
            obj.DualPortRadio   = uiradiobutton(obj.LickModeGroup,'Text','Dual Port Lick',...
                'Position',[200,10,150,20]);
        end

        function createGroupPanels(obj)
            for gNum=1:4
                panelPos = [20+310*mod(gNum-1,2), 460-200*floor((gNum-1)/2), 300,200];
                p = uipanel(obj.StimTab,'Title',sprintf('Group %d Odors',gNum),...
                    'Position',panelPos);

                obj.GroupPanel(gNum) = p;
                obj.GroupEnableCheck(gNum) = uicheckbox(p,...
                    'Text', sprintf('Enable Group %d', gNum),...
                    'Position',[10,150,120,20],...
                    'ValueChangedFcn',@(cb,~) onGroupEnableChanged(obj,gNum,cb.Value));

                uilabel(p,'Position',[10,120,80,20],'Text','Trial Number:');
                obj.GroupTrialInput(gNum) = uieditfield(p,'numeric',...
                    'Position',[100,120,80,20],'Value',10,'Enable','off',...
                    'ValueChangedFcn',@(ef,~) onGroupTrialNumberChanged(obj,gNum,ef.Value));

                uilabel(p,'Position',[10,90,80,20],'Text','Go Odor:');
                dd = uidropdown(p,'Items',arrayfun(@num2str,1:10,'UniformOutput',false),...
                    'Position',[100,90,80,20],'Enable','off','Value','1', ...
                    'ValueChangedFcn',@(dd,~) onGoOdorChanged(obj,gNum,dd.Value));
                obj.GoOdorDropdown(gNum) = dd;

                uilabel(p,'Position',[10,60,80,20],'Text','NoGo Odor:');
                np = uipanel(p,'Position',[100,10,400,40],'BorderType','none');
                obj.NoGoPanel(gNum) = np;
                for i=1:10
                    xPos = (mod(i-1,5))*30 + 5;
                    yPos = 20 - 20*floor((i-1)/5);
                    obj.NoGoCheckBox(gNum,i) = uicheckbox(np,'Text',num2str(i), ...
                        'Position',[xPos,yPos,50,20],'Enable','off',...
                        'ValueChangedFcn',@(cbx,~) onNoGoChanged(obj,gNum,i,cbx.Value));
                end
            end
        end

        function createSamplingPanel(obj)
            % Create the Sampling panel that allows configuration of sniffing and licking.
            obj.SamplingPanel = uipanel(obj.StimTab,'Title','Sampling',...
                'Position',[20,100,610,140]);

            obj.SniffEnableCB = uicheckbox(obj.SamplingPanel,'Text','Sniffing On',...
                'Position',[10,90,100,20],'Value',true,...
                'ValueChangedFcn',@(cb,~) onSniffEnableChanged(obj,cb.Value));
            obj.SniffRateDropdown = uidropdown(obj.SamplingPanel,...
                'Items',{'1k','5k','10k'}, 'Value','5k',...
                'Position',[120,90,80,20], 'Enable','on',...
                'ValueChangedFcn',@(dd,~) onSniffRateChanged(obj,dd.Value));

            obj.LickEnableCB = uicheckbox(obj.SamplingPanel,'Text','Licking On',...
                'Position',[10,40,100,20], 'Value',true,...
                'ValueChangedFcn',@(cb,~) onLickEnableChanged(obj,cb.Value));
            obj.LickRateDropdown = uidropdown(obj.SamplingPanel,...
                'Items',{'1k','5k'}, 'Value','1k',...
                'Position',[120,40,80,20], 'Enable','on',...
                'ValueChangedFcn',@(dd,~) onLickRateChanged(obj, dd.Value));
        end
    end

    %% ============================ (2) Control Tab  ==========================
    methods (Access=private)
        function createControlPanels(obj)
            %% General Settings
            obj.Ctrl_GeneralPanel = uipanel(obj.ControlTab,'Title','General Settings',...
                'Position',[20,550,610,140]);

            uilabel(obj.Ctrl_GeneralPanel,'Text','Save Path:',...
                'Position',[10,100,100,20]);
            obj.Ctrl_PathLabel = uilabel(obj.Ctrl_GeneralPanel,'Text','C:\temp',...
                'Position',[120,100,300,20],'FontColor','blue');
            obj.Ctrl_PathButton = uibutton(obj.Ctrl_GeneralPanel,'push',...
                'Position',[430,90,120,22],'Text','Select Path',...
                'ButtonPushedFcn',@(btn,~) onSelectPath(obj));

            uilabel(obj.Ctrl_GeneralPanel,'Text','Mouse ID:',...
                'Position',[10,60,100,20]);
            obj.Ctrl_MouseIDField = uieditfield(obj.Ctrl_GeneralPanel,'text',...
                'Position',[120,60,100,20],'Value','M001',...
                'ValueChangedFcn',@(ef,~) onMouseIDChanged(obj, ef.Value));

            uilabel(obj.Ctrl_GeneralPanel,'Text','Experiment Notes:',...
                'Position',[10,10,120,20]);
            obj.Ctrl_NotesField = uitextarea(obj.Ctrl_GeneralPanel,...
                'Position',[120,10,300,50],'Value',{''},...
                'ValueChangedFcn',@(tf,~) onNotesChanged(obj,tf.Value));

            %% Controls Panel
            obj.Ctrl_ControlsPanel = uipanel(obj.ControlTab,'Title','Controls',...
                'Position',[20,370,610,160]);

            uilabel(obj.Ctrl_ControlsPanel,'Text','Trial-to-Trial Time (s):',...
                'Position',[10,120,200,20]);
            obj.Ctrl_TrialTimeField = uieditfield(obj.Ctrl_ControlsPanel,'numeric',...
                'Position',[150,120,100,20],'Value',10,...
                'ValueChangedFcn',@(ef,~) onTrialTimeChanged(obj,ef.Value));

            uilabel(obj.Ctrl_ControlsPanel,'Text','Reward Duration (ms):',...
                'Position',[10,90,200,20]);
            obj.Ctrl_RewardDurationField = uieditfield(obj.Ctrl_ControlsPanel,'numeric',...
                'Position',[150,90,100,20],'Value',5,...
                'ValueChangedFcn',@(ef,~) onRewardDurationChanged(obj,ef.Value));

            uilabel(obj.Ctrl_ControlsPanel,'Text','Odor Duration (s):',...
                'Position',[10,60,200,20]);
            obj.Ctrl_OdorDurationField = uieditfield(obj.Ctrl_ControlsPanel,'numeric',...
                'Position',[150,60,100,20],'Value',1,...
                'ValueChangedFcn',@(ef,~) onOdorDurationChanged(obj,ef.Value));

            uilabel(obj.Ctrl_ControlsPanel,'Text','Lick Latency (ms):',...
                'Position',[10,30,200,20]);
            obj.Ctrl_LickLatencyField = uieditfield(obj.Ctrl_ControlsPanel,'numeric',...
                'Position',[150,30,100,20],'Value',100,...
                'ValueChangedFcn',@(ef,~) onLickLatencyChanged(obj,ef.Value));

            uilabel(obj.Ctrl_ControlsPanel,'Text','Reward Window (ms):',...
                'Position',[270,120,200,20]);
            obj.Ctrl_RewardWindowField = uieditfield(obj.Ctrl_ControlsPanel,'numeric',...
                'Position',[410,120,100,20],'Value',100,...
                'ValueChangedFcn',@(ef,~) onRewardWindowChanged(obj,ef.Value));

            uilabel(obj.Ctrl_ControlsPanel,'Text','Detection Mode:',...
                'Position',[270,90,200,20]);
            obj.Ctrl_DetectionModeDD = uidropdown(obj.Ctrl_ControlsPanel,...
                'Items',{'w/ Latency','w/o Latency'},...
                'Position',[410,90,150,20],'Value','w/ Latency',...
                'ValueChangedFcn',@(dd,~) onDetectionModeChanged(obj,dd.Value));

            uilabel(obj.Ctrl_ControlsPanel,'Text','Go Odor Frequency (%):',...
                'Position',[270,60,200,20]);
            obj.Ctrl_GoFreqField = uieditfield(obj.Ctrl_ControlsPanel,'numeric',...
                'Position',[410,60,100,20],'Value',50,'Limits',[0,100],...
                'ValueChangedFcn',@(ef,~) onGoFreqChanged(obj,ef.Value));

            %% Status Panel
            obj.Ctrl_StatusPanel = uipanel(obj.ControlTab,'Title','Experiment Status',...
                'Position',[20,170,610,180]);

            uilabel(obj.Ctrl_StatusPanel,'Text','Total Trials:',...
                'Position',[10,160,150,20]);
            obj.Ctrl_TotalTrialsLabel = uilabel(obj.Ctrl_StatusPanel,'Text','0',...
                'Position',[170,160,100,20]);

            uilabel(obj.Ctrl_StatusPanel,'Text','Current Group:',...
                'Position',[10,130,150,20]);
            obj.Ctrl_CurrentGroupLabel = uilabel(obj.Ctrl_StatusPanel,'Text','None',...
                'Position',[130,130,100,20]);

            uilabel(obj.Ctrl_StatusPanel,'Text','Current Group Trial:',...
                'Position',[10,100,150,20]);
            obj.Ctrl_GroupTrialLabel = uilabel(obj.Ctrl_StatusPanel,'Text','0',...
                'Position',[130,100,100,20]);

            uilabel(obj.Ctrl_StatusPanel,'Text','Current Odor:',...
                'Position',[10,70,150,20]);
            obj.Ctrl_CurrentOdorLabel = uilabel(obj.Ctrl_StatusPanel,'Text','None',...
                'Position',[130,70,100,20]);

            uilabel(obj.Ctrl_StatusPanel,'Text','Next Odor:',...
                'Position',[10,40,150,20]);
            obj.Ctrl_NextOdorLabel = uilabel(obj.Ctrl_StatusPanel,'Text','None',...
                'Position',[130,40,100,20]);

            uilabel(obj.Ctrl_StatusPanel,'Text','Current Status:',...
                'Position',[250,160,150,20]);
            obj.Ctrl_OdorStatusLabel = uilabel(obj.Ctrl_StatusPanel,'Text','Idle',...
                'Position',[410,160,150,20]);

            uilabel(obj.Ctrl_StatusPanel,'Text','Simulation Info:',...
                'Position',[250,130,150,20]);
            obj.Ctrl_SimulationInfoText = uitextarea(obj.Ctrl_StatusPanel,...
                'Position',[250,20,350,100],'Value',{'N/A'},'Editable','off');

            %% Buttons Panel
            obj.Ctrl_ButtonsPanel = uipanel(obj.ControlTab,'Position',[20,90,610,60]);
            obj.Ctrl_StartButton = uibutton(obj.Ctrl_ButtonsPanel,'push',...
                'Text','Start Experiment','Position',[140,10,100,30],...
                'ButtonPushedFcn',@(btn,~) onStart(obj));
            obj.Ctrl_StopButton  = uibutton(obj.Ctrl_ButtonsPanel,'push',...
                'Text','Stop Experiment','Position',[250,10,100,30],...
                'ButtonPushedFcn',@(btn,~) onStop(obj));
            obj.Ctrl_PauseButton = uibutton(obj.Ctrl_ButtonsPanel,'state',...
                'Text','Pause','Position',[360,10,100,30],...
                'ValueChangedFcn',@(btn,~) onPause(obj, btn.Value));
        end

        function createControlIndicators(obj)
            % Control tab Indicators
            obj.Ctrl_IndicatorPanel = uipanel(obj.ControlTab,'Title','Indicators',...
                'Position',[20,700,610,80]);

            uilabel(obj.Ctrl_IndicatorPanel,'Text','Odor',...
                'Position',[20,45,40,15]);
            obj.Ctrl_OdorLamp = uilamp(obj.Ctrl_IndicatorPanel,...
                'Position',[20,20,20,20], 'Color',[0 1 0]);

            uilabel(obj.Ctrl_IndicatorPanel,'Text','Lick A',...
                'Position',[70,45,50,15]);
            obj.Ctrl_LickALamp = uilamp(obj.Ctrl_IndicatorPanel,...
                'Position',[70,20,20,20],'Color',[0 1 0]);

            uilabel(obj.Ctrl_IndicatorPanel,'Text','Reward A',...
                'Position',[130,45,60,15]);
            obj.Ctrl_RewardALamp = uilamp(obj.Ctrl_IndicatorPanel,...
                'Position',[130,20,20,20],'Color',[0 1 0]);

            uilabel(obj.Ctrl_IndicatorPanel,'Text','Lick B',...
                'Position',[180,45,50,15]);
            obj.Ctrl_LickBLamp = uilamp(obj.Ctrl_IndicatorPanel,...
                'Position',[180,20,20,20],'Color',[0 1 0]);

            uilabel(obj.Ctrl_IndicatorPanel,'Text','Reward B',...
                'Position',[230,45,60,15]);
            obj.Ctrl_RewardBLamp = uilamp(obj.Ctrl_IndicatorPanel,...
                'Position',[230,20,20,20],'Color',[0 1 0]);

            obj.Ctrl_SniffPlotButton = uibutton(obj.Ctrl_IndicatorPanel,'push',...
                'Text','Hide Sniff Plot','BackgroundColor','green',...
                'Position',[360,25,90,20],...
                'ButtonPushedFcn',@(btn,~) onSniffPlotButton(obj,btn));

            obj.Ctrl_CameraButton = uibutton(obj.Ctrl_IndicatorPanel,'push',...
                'Text','Camera','BackgroundColor','blue',...
                'Position',[480,25,80,30],...
                'ButtonPushedFcn',@(btn,~) onCameraButton(obj));
        end
    end

    %% ====================== (3) Early Tab  ====================
    methods (Access=private)

        function createEarlyIndicators(obj)
            obj.EarlyIndicatorPanel = uipanel(obj.EarlyTab,'Title','Indicators',...
                'Position',[20,700,610,80]);

            uilabel(obj.EarlyIndicatorPanel,'Text','Odor','Position',[20,45,40,15]);
            obj.Early_OdorLamp = uilamp(obj.EarlyIndicatorPanel,...
                'Position',[20,20,20,20],'Color',[0 1 0]);

            uilabel(obj.EarlyIndicatorPanel,'Text','Lick A','Position',[70,45,50,15]);
            obj.Early_LickALamp = uilamp(obj.EarlyIndicatorPanel,...
                'Position',[70,20,20,20],'Color',[0 1 0]);

            uilabel(obj.EarlyIndicatorPanel,'Text','Reward A','Position',[130,45,60,15]);
            obj.Early_RewardALamp = uilamp(obj.EarlyIndicatorPanel,...
                'Position',[130,20,20,20],'Color',[0 1 0]);

            uilabel(obj.EarlyIndicatorPanel,'Text','Lick B','Position',[180,45,50,15]);
            obj.Early_LickBLamp = uilamp(obj.EarlyIndicatorPanel,...
                'Position',[180,20,20,20],'Color',[0 1 0]);

            uilabel(obj.EarlyIndicatorPanel,'Text','Reward B','Position',[230,45,60,15]);
            obj.Early_RewardBLamp = uilamp(obj.EarlyIndicatorPanel,...
                'Position',[230,20,20,20],'Color',[0 1 0]);

            obj.Early_SniffPlotButton = uibutton(obj.EarlyIndicatorPanel,'push',...
                'Text','Hide Sniff Plot','BackgroundColor','green',...
                'Position',[360,25,90,20],...
                'ButtonPushedFcn',@(btn,~) onSniffPlotButton(obj,btn));

            obj.Early_CameraButton = uibutton(obj.EarlyIndicatorPanel,'push',...
                'Text','Camera','BackgroundColor','blue',...
                'Position',[480,25,80,30],...
                'ButtonPushedFcn',@(btn,~) onCameraButton(obj));
        end

        function createEarlyGeneralSettings(obj)
            obj.EarlyGeneralPanel = uipanel(obj.EarlyTab,...
                'Title','Early Training: General Settings',...
                'Position',[20,550,610,140]);

            uilabel(obj.EarlyGeneralPanel,'Position',[10,100,120,20],'Text','Save Path:');
            obj.EarlyPathLabel = uilabel(obj.EarlyGeneralPanel,...
                'Position',[120,100,300,20],'Text','(Path)','FontColor','blue');
            obj.EarlyPathButton = uibutton(obj.EarlyGeneralPanel,'push',...
                'Position',[430,100,120,22],'Text','Select Path',...
                'ButtonPushedFcn',@(btn,~) onSelectPathEarly(obj));

            uilabel(obj.EarlyGeneralPanel,'Position',[10,60,120,20],'Text','Mouse ID:');
            obj.EarlyMouseIDField = uieditfield(obj.EarlyGeneralPanel,'text',...
                'Position',[120,60,100,20],'Value','M001',...
                'ValueChangedFcn',@(ef,~) onEarlyMouseIDChanged(obj, ef.Value));

            uilabel(obj.EarlyGeneralPanel,'Position',[10,10,120,20],'Text','Experiment Notes:');
            obj.EarlyNotesField = uitextarea(obj.EarlyGeneralPanel,...
                'Position',[120,10,300,50],'Value',{''},...
                'ValueChangedFcn',@(ef,~) onEarlyNotesChanged(obj, ef.Value));
        end

        function createEarlyControls(obj)
            obj.EarlyControlsPanel = uipanel(obj.EarlyTab,'Title','Early Training: Controls',...
                'Position',[20,370,610,160]);

            uilabel(obj.EarlyControlsPanel,'Position',[10,120,200,20],'Text','Trial-to-Trial Time (s):');
            obj.EarlyTrialTimeField = uieditfield(obj.EarlyControlsPanel,'numeric',...
                'Position',[150,120,100,20],'Value',10,...
                'ValueChangedFcn',@(ef,~) onEarlyTrialTimeChanged(obj, ef.Value));

            uilabel(obj.EarlyControlsPanel,'Position',[10,90,200,20],'Text','Reward Duration (ms):');
            obj.EarlyRewardDurationField = uieditfield(obj.EarlyControlsPanel,'numeric',...
                'Position',[150,90,100,20],'Value',5,...
                'ValueChangedFcn',@(ef,~) onEarlyRewardDurationChanged(obj, ef.Value));

            uilabel(obj.EarlyControlsPanel,'Position',[10,60,200,20],'Text','Odor Duration (s):');
            obj.EarlyOdorDurationField = uieditfield(obj.EarlyControlsPanel,'numeric',...
                'Position',[150,60,100,20],'Value',1,...
                'ValueChangedFcn',@(ef,~) onEarlyOdorDurationChanged(obj, ef.Value));

            uilabel(obj.EarlyControlsPanel,'Position',[10,30,200,20],'Text','Lick Latency (ms):');
            obj.EarlyLatencyField = uieditfield(obj.EarlyControlsPanel,'numeric',...
                'Position',[150,30,100,20],'Value',100,...
                'ValueChangedFcn',@(ef,~) onEarlyLickLatencyChanged(obj, ef.Value));

            uilabel(obj.EarlyControlsPanel,'Position',[270,120,200,20],'Text','Reward Window (ms):');
            obj.EarlyRewardWinField = uieditfield(obj.EarlyControlsPanel,'numeric',...
                'Position',[410,120,100,20],'Value',100,...
                'ValueChangedFcn',@(ef,~) onEarlyRewardWindowChanged(obj, ef.Value));

            uilabel(obj.EarlyControlsPanel,'Position',[270,90,200,20],'Text','Go Odor Frequency (%):');
            obj.EarlyGoFreqField = uieditfield(obj.EarlyControlsPanel,'numeric',...
                'Position',[410,90,100,20],'Value',50,'Limits',[0,100],...
                'ValueChangedFcn',@(ef,~) onEarlyGoFreqChanged(obj, ef.Value));
        end

        function createEarlyRewardOption(obj)
            % Reward Option (Early)
            obj.EarlyRewardMethodGroup = uibuttongroup(obj.EarlyTab,...
                'Title','Reward Option (Early)',...
                'Position',[20,300,300,60],...
                'SelectionChangedFcn',@(bg,evt) onEarlyRewardMethodChanged(obj, evt.NewValue.Tag));

            obj.EarlyWithOdorRadio = uiradiobutton(obj.EarlyRewardMethodGroup,...
                'Text','Reward w/ Odor','Position',[10,10,120,20],...
                'Tag','WithOdor','Value',true);
            obj.EarlyNoOdorRadio = uiradiobutton(obj.EarlyRewardMethodGroup,...
                'Text','Reward w/o Odor','Position',[120,10,120,20],...
                'Tag','WithoutOdor');

            % Reward w Odor Panel
            obj.EarlyRewardWithOdorPanel = uipanel(obj.EarlyTab,...
                'Title','Reward w/ Odor',...
                'Position',[20,180,300,120]);

            uilabel(obj.EarlyRewardWithOdorPanel,'Position',[10,80,230,20],'Text','Reward Mode:');
            obj.EarlyRewardModeGroup = uibuttongroup(obj.EarlyRewardWithOdorPanel,...
                'Position',[10,20,250,60],...
                'SelectionChangedFcn',@(bg,evt) onEarlyRewardModeChanged(obj, evt.NewValue.Tag));

            obj.EarlyAlwaysRadio = uiradiobutton(obj.EarlyRewardModeGroup,...
                'Text','Always Reward','Position',[10,30,150,20],...
                'Tag','always','Value',true);
            obj.EarlyCondNoLatRadio = uiradiobutton(obj.EarlyRewardModeGroup,...
                'Text','Conditional No Lat','Position',[10,10,180,20],...
                'Tag','condNoLat');
            obj.EarlyStandardCondRadio = uiradiobutton(obj.EarlyRewardModeGroup,...
                'Text','Standard Conditional','Position',[130,30,150,20],...
                'Tag','standard');

            % Reward w/o Odor Panel
            obj.EarlyRewardNoOdorPanel = uipanel(obj.EarlyTab,'Title','Reward w/o Odor',...
                'Position',[330,180,300,120]);

            uilabel(obj.EarlyRewardNoOdorPanel,'Position',[10,80,200,20],'Text','Port Selection:');
            obj.EarlyNoOdorPortGroup = uibuttongroup(obj.EarlyRewardNoOdorPanel,...
                'Position',[130,60,150,40],...
                'SelectionChangedFcn',@(bg,evt) onNoOdorPortChanged(obj, evt.NewValue.Tag));
            obj.EarlyPortARadio = uiradiobutton(obj.EarlyNoOdorPortGroup,...
                'Text','Port A','Position',[10,10,80,20],...
                'Tag','A','Value',true);
            obj.EarlyPortBRadio = uiradiobutton(obj.EarlyNoOdorPortGroup,...
                'Text','Port B','Position',[70,10,80,20],...
                'Tag','B');

            uilabel(obj.EarlyRewardNoOdorPanel,'Position',[20,40,150,20],...
                'Text','No-Odor Trial Time (s):');
            obj.EarlyNoOdorTimeField = uieditfield(obj.EarlyRewardNoOdorPanel,'numeric',...
                'Position',[170,40,100,20],'Value',5,...
                'ValueChangedFcn',@(ef,~) onNoOdorTimeChanged(obj, ef.Value));

            uilabel(obj.EarlyRewardNoOdorPanel,'Position',[20,20,150,20],...
                'Text','No-Odor Trials:');
            obj.EarlyNoOdorTrialsField = uieditfield(obj.EarlyRewardNoOdorPanel,'numeric',...
                'Position',[170,20,100,20],'Value',5,...
                'ValueChangedFcn',@(ef,~) onNoOdorTrialsChanged(obj, ef.Value));
        end

        function createEarlyButtons(obj)
            obj.Early_ButtonsPanel = uipanel(obj.EarlyTab,'Title','Start/Stop/Pause (Early)',...
                'Position',[20,105,610,70]);

            obj.Early_StartButton = uibutton(obj.Early_ButtonsPanel,'push',...
                'Text','Start(ET)','Position',[20,20,100,30],...
                'ButtonPushedFcn',@(btn,~) onStart(obj));
            obj.Early_StopButton  = uibutton(obj.Early_ButtonsPanel,'push',...
                'Text','Stop(ET)','Position',[130,20,100,30],...
                'ButtonPushedFcn',@(btn,~) onStop(obj));
            obj.Early_PauseButton = uibutton(obj.Early_ButtonsPanel,'state',...
                'Text','Pause(ET)','Position',[240,20,100,30],...
                'ValueChangedFcn',@(btn,~) onPause(obj,btn.Value));
        end

        function createEarlyManualReward(obj)
            obj.Early_ManualRewardPanel = uipanel(obj.EarlyTab,'Title','Manual Reward',...
                'Position',[20,30,610,70]);

            obj.ManualRewardAButton = uibutton(obj.Early_ManualRewardPanel,'push',...
                'Text','Reward Port A','Position',[20,20,120,30],...
                'ButtonPushedFcn',@(btn,~) obj.Controller.sendManualRewardA());
            obj.ManualRewardBButton = uibutton(obj.Early_ManualRewardPanel,'push',...
                'Text','Reward Port B','Position',[150,20,120,30],...
                'ButtonPushedFcn',@(btn,~) obj.Controller.sendManualRewardB());
        end
    end

    %% ======================= Callbacks ==========================
    methods
        %------------------------------ Start/Stop/Pause ------------------------------
        function onStart(obj)
            if ~isempty(obj.Controller) && isvalid(obj.Controller)
                obj.Controller.startExperiment();
            end
        end
        function onStop(obj)
            if ~isempty(obj.Controller) && isvalid(obj.Controller)
                obj.Controller.stopExperiment();
            end
        end
        function onPause(obj, val)
            if ~isempty(obj.Controller) && isvalid(obj.Controller)
                obj.Controller.pauseExperiment(val);
            end
        end

        %------------------------------ SniffPlot / Camera ----------------------------
        function onSniffPlotButton(obj, btn)
            % Toggle the sniff plot and update button text and background color accordingly.
            if ~isempty(obj.Controller) && isvalid(obj.Controller)
                obj.Controller.toggleSniffPlot();
                if obj.Controller.PlotMgr.ShowSniffPlot
                    btn.Text = 'Hide Sniff Plot';
                    btn.BackgroundColor = [0.3 1 0.3];
                else
                    btn.Text = 'Show Sniff Plot';
                    btn.BackgroundColor = [1 0.6 0.6];
                end
            end
        end
        function onCameraButton(obj)
            % Toggle the camera on or off.
            if ~isempty(obj.Controller) && isvalid(obj.Controller)
                obj.Controller.toggleCamera();
            end
        end

        %------------------------------ LickMode --------------------------------------
        function onLickModeChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.lickMode = newVal;
            end
        end

        %------------------------------ Group Panels ----------------------------------
        function onGroupEnableChanged(obj, gNum, isEnabled)
            if ~isempty(obj.Controller)
                obj.Controller.groupData(gNum).enabled = isEnabled;
                % obj.Controller.StimMgr.groupData = obj.Controller.groupData;
            end
            if isEnabled
                obj.GroupTrialInput(gNum).Enable = 'on';
                obj.GoOdorDropdown(gNum).Enable = 'on';
                for i=1:10
                    obj.NoGoCheckBox(gNum,i).Enable = 'on';
                end
            else
                obj.GroupTrialInput(gNum).Enable = 'off';
                obj.GoOdorDropdown(gNum).Enable = 'off';
                for i=1:10
                    obj.NoGoCheckBox(gNum,i).Value = false;
                    obj.NoGoCheckBox(gNum,i).Enable = 'off';
                end
                if ~isempty(obj.Controller)
                    obj.Controller.groupData(gNum).noGoList = [];
                end
            end
        end

        function onGroupTrialNumberChanged(obj, gNum, val)
            % Update the trial number for a group in both the controller and the stimulation manager.
            if ~isempty(obj.Controller)
                %1) Controller.groupData 
                obj.Controller.groupData(gNum).nTrials = val;
                % 2) StimulationManager 
                %obj.Controller.StimMgr.groupData = obj.Controller.groupData;

            end
        end

        function onGoOdorChanged(obj, gNum, val)
            goOdor = str2double(val);
            if ~isempty(obj.Controller)
                obj.Controller.groupData(gNum).goOdor = goOdor;
                % 2) StimulationManager 
                %obj.Controller.StimMgr.groupData = obj.Controller.groupData;

            end
            for i=1:10
                if i==goOdor
                    obj.NoGoCheckBox(gNum,i).Value = false;
                    obj.NoGoCheckBox(gNum,i).Enable= 'off';
                else
                    if obj.GroupEnableCheck(gNum).Value
                        obj.NoGoCheckBox(gNum,i).Enable= 'on';
                    end
                end
            end
        end

        function onNoGoChanged(obj, gNum, odorIdx, isChecked)
            if ~isempty(obj.Controller)
                if isChecked
                    obj.Controller.groupData(gNum).noGoList = unique([obj.Controller.groupData(gNum).noGoList, odorIdx]);
                    % 2) StimulationManager 
                    %obj.Controller.StimMgr.groupData = obj.Controller.groupData;

                    fprintf('[DEBUG] NoGo List Updated: Group %d -> %s\n', gNum, num2str(obj.Controller.groupData(gNum).noGoList));

                else
                    tmp = obj.Controller.groupData(gNum).noGoList;
                    tmp(tmp==odorIdx) = [];
                    obj.Controller.groupData(gNum).noGoList = tmp;
                    % 2) StimulationManager 
                    %obj.Controller.StimMgr.groupData = obj.Controller.groupData;

                end
            end
        end

        %------------------------------ Sampling --------------------------------------
        function onSniffEnableChanged(obj, isOn)
            if ~isempty(obj.Controller)
                obj.Controller.params.sniffEnable = isOn;
            end
        end
        function onSniffRateChanged(obj, newVal)
            rateNum = str2double(newVal(1:end-1)); % '5k' -> 5
            if ~isempty(obj.Controller)
                obj.Controller.params.sniffRate = rateNum;
            end
        end
        function onLickEnableChanged(obj, isOn)
            if ~isempty(obj.Controller)
                obj.Controller.params.lickEnable = isOn;
            end
        end
        function onLickRateChanged(obj, newVal)
            rateNum = str2double(newVal(1:end-1)); % '1k' -> 1
            if ~isempty(obj.Controller)
                obj.Controller.params.lickRate = rateNum;
            end
        end

        %------------------------------ Control tap -------------------------------------
        function onSelectPath(obj)
            if ~isempty(obj.Controller)
                folderPath = uigetdir('C:\temp','Select Save Directory');
                if folderPath~=0
                    obj.Ctrl_PathLabel.Text = folderPath;
                    obj.Controller.params.filePath = folderPath;
                end
            end
        end
        function onMouseIDChanged(obj, newID)
            if ~isempty(obj.Controller)
                obj.Controller.params.mouseID = newID;
            end
        end
        function onNotesChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.notes = strjoin(newVal, '\n');
            end
        end
        function onTrialTimeChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.trialToTrialTime = newVal;
            end
        end
        function onRewardDurationChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.rewardDuration = newVal;
            end
        end
        function onOdorDurationChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.odorDuration = newVal;
            end
        end
        function onLickLatencyChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.lickLatency = newVal;
            end
        end
        function onRewardWindowChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.rewardWindow = newVal;
            end
        end
        function onDetectionModeChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.detectionMode = newVal;
            end
        end

        function onGoFreqChanged(obj, newVal)
            if ~isempty(obj.Controller)
                gNum = obj.Controller.StimMgr.getCurrentGroup();
                currentTrial = obj.Controller.groupData(gNum).currentTrial;
                fprintf('[GUIManager] Before update, currentTrial = %d\n', currentTrial);

                obj.Controller.params.goOdorFreq = newVal;
                % obj.Controller.StimMgr.params = obj.Controller.params;
                % obj.Controller.StimMgr.groupData = obj.Controller.groupData;
                % 
                obj.Controller.StimMgr.updateGoOdorFrequency();
            end
        end

        %------------------------------ Early (General + Controls + Reward) ------------
        %function createEarlyIndicators(obj) 
        %    % (이건 위에서 createEarlyIndicators 호출)
        %end

        function onSelectPathEarly(obj)
            obj.onSelectPath();
            obj.EarlyPathLabel.Text = obj.Ctrl_PathLabel.Text;
        end

        function onEarlyMouseIDChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.mouseID = newVal;
                obj.EarlyMouseIDField.Value = obj.Ctrl_MouseIDField.Value;
            end
        end

        function onEarlyNotesChanged(obj, newVal)
            obj.onNotesChanged(newVal);
            obj.EarlyNotesField.Value = obj.Ctrl_NotesField.Value;
        end

        function onEarlyTrialTimeChanged(obj, newVal)
            obj.onTrialTimeChanged(newVal);
            obj.EarlyTrialTimeField.Value = obj.Ctrl_TrialTimeField.Value;
        end

        function onEarlyRewardDurationChanged(obj, newVal)
            obj.onRewardDurationChanged(newVal);
            obj.EarlyRewardDurationField.Value = obj.Ctrl_RewardDurationField.Value;
        end

        function onEarlyOdorDurationChanged(obj, newVal)
            obj.onOdorDurationChanged(newVal);
            obj.EarlyOdorDurationField.Value = obj.Ctrl_OdorDurationField.Value;
        end

        function onEarlyLickLatencyChanged(obj, newVal)
            obj.onLickLatencyChanged(newVal);
            obj.EarlyLatencyField.Value = obj.Ctrl_LickLatencyField.Value;
        end

        function onEarlyRewardWindowChanged(obj, newVal)
            obj.onRewardWindowChanged(newVal);
            obj.EarlyRewardWinField.Value = obj.Ctrl_RewardWindowField.Value;
        end

        function onEarlyGoFreqChanged(obj, newVal)
            obj.onGoFreqChanged(newVal);
            obj.EarlyGoFreqField.Value = obj.Ctrl_GoFreqField.Value;
        end

        function onEarlyRewardMethodChanged(obj, tagVal)
            obj.Controller.params.rewardOption = tagVal;
        end
        
        function onEarlyRewardModeChanged(obj, tagVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.rewardMode = tagVal;
            end
        end
        function onNoOdorPortChanged(obj, tagVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.noOdorPort = tagVal;
            end
        end
        function onNoOdorTimeChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.noOdorTrialTime = newVal;
            end
        end
        function onNoOdorTrialsChanged(obj, newVal)
            if ~isempty(obj.Controller)
                obj.Controller.params.noOdorTrials = newVal;
            end
        end
    end
end
