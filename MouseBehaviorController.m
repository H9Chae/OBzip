classdef MouseBehaviorController < handle
    % MOUSEBEHAVIORCONTROLLER
    % Controls the overall experiment logic (Timer, Teensy, Data, Plot, Camera)
    % Manages trial progression for different modes (Standard/Early Training)
    % Odor list generation/management is handled by StimulationManager


    properties
        % ===== Manager/Interface Objects =====
        GUI         GUIManager
        Teensy      TeensyInterface
        DataMgr     DataManager
        PlotMgr     PlotManager
        CamMgr      CameraManager

        StimMgr     StimulationManager   %Handles odor lists

        % ===== Experiment Parameters/State =====
        stopFlag    logical = false
        pauseFlag   logical = false
        isRunning   logical = false

        isCallbackSet logical = false;

        params      ExperimentParams
        groupData   GroupData  

        % currentMode (0=Standard, 1=Early Training)
        currentMode (1,1) double = 0

        currentGroup double = 0
        currentTrial double = 1
        globalTrialCount double = 1
        totalTrialCount  double = 1
        currentOdor double = 0

        % % Early Training Specific
        earlyStopFlag  logical = false
        earlyPauseFlag logical = false
        earlyTrial     double = 0
        earlyTotal     double = 0

        % Manual Reward Flags
        manualRewardA  logical = false  % Manual reward flag for port A
        manualRewardB  logical = false

        % TrialTimer, PollingTimer
        TrialTimer    timer
        % PollingTimer  timer

        % Data Buffers
        currentEvents struct    %% store current events
        analog        struct

        % Session Folder Path
        sessionPath   string = ""
    end

    methods
        function obj = MouseBehaviorController()
            % Initializes experiment settings and objects
            obj.groupData = [
                GroupData(false, 1, [], 10);
                GroupData(false, 1, [], 10);
                GroupData(false, 1, [], 10);
                GroupData(false, 1, [], 10)
                ];
            obj.params = ExperimentParams();



            % Initialize interfaces and managers
            obj.Teensy  = TeensyInterface("COM8", 2000000, obj);
            obj.DataMgr = DataManager(obj.params, obj);
            obj.PlotMgr = PlotManager();
            obj.CamMgr  = CameraManager();

            obj.StimMgr = StimulationManager(obj.groupData, obj.params, obj);

            obj.GUI = GUIManager(obj);

            disp('[MouseBehaviorController] Initialized.');
        end

        function delete(obj)
            % Safely deletes objects to avoid memory leaks
            try
                disp('[MouseBehaviorController] Deleting...');

                obj.deleteIfValid(obj.TrialTimer);
                %obj.deleteIfValid(obj.PollingTimer);
                obj.deleteIfValid(obj.Teensy);
                obj.deleteIfValid(obj.GUI);
                obj.deleteIfValid(obj.PlotMgr);
                obj.deleteIfValid(obj.CamMgr);
                obj.deleteIfValid(obj.StimMgr);

                disp('[MouseBehaviorController] Successfully deleted.');

            catch ME
                warning('[MouseBehaviorController] delete() failed: %s', ME.message);
            end
        end

        %% -------------------Start/Stop/Pause --------------------------
        function startExperiment(obj)
            if obj.isRunning
                return;  % % Prevents starting if already running
            end
            obj.isRunning = true;
            obj.stopFlag  = false;
            obj.pauseFlag = false;

            % 0=Standard, 1=Early
            obj.currentMode = obj.GUI.getCurrentMode();
            disp(['[Controller] Start Experiment. Mode=', num2str(obj.currentMode)]);

            obj.currentGroup = 1;
            obj.currentTrial = 1;
            obj.globalTrialCount = 1;

            obj.PlotMgr.openMainPlots();    % Open main plots for data visualization

            obj.DataMgr.createSessionFolderAndMetadata(obj.params, obj.groupData, obj.currentMode);
            obj.sessionPath = obj.DataMgr.SessionPath;

            % Compute total number of trials
            if obj.currentMode==1 && strcmp(obj.params.rewardOption, 'WithoutOdor')
                % Early w/o Odor
                obj.earlyTotal = obj.params.noOdorTrials;
                obj.totalTrialCount = obj.earlyTotal;
            else
                % Standard or Early(Reward with Odor)
                totalCount = 0;
                for g=1:4
                    if obj.groupData(g).enabled
                        totalCount = totalCount + obj.groupData(g).nTrials;
                    end
                end
                obj.totalTrialCount = totalCount;

                % % Generate odor lists using StimulationManager
                for g=1:4
                    if obj.groupData(g).enabled
                        % groupData(g).goOdorFreq 대신 obj.params.goOdorFreq 사용
                        obj.StimMgr.generateOdorListForGroup(g, 1, obj.params.goOdorFreq);
                    end
                end

            end
            disp(['[Controller] totalTrialCount=', num2str(obj.totalTrialCount)]);

            % Setup and start Trial Timer
            if ~isempty(obj.TrialTimer) && isvalid(obj.TrialTimer)
                stop(obj.TrialTimer);
                delete(obj.TrialTimer);
            end

            periodVal = obj.params.trialToTrialTime;
            tasksNum  = obj.totalTrialCount;

            if obj.currentMode==1 && strcmp(obj.params.rewardOption,'WithoutOdor')
                periodVal = obj.params.noOdorTrialTime;
                tasksNum  = obj.params.noOdorTrials;
                disp(['[Controller] early w/o = tasksNum', num2str(tasksNum)]);
            end

            obj.TrialTimer = timer('ExecutionMode','fixedDelay',...
                'Period', periodVal,...
                'TimerFcn', @(~,~) runNextTrial(obj),...
                'TasksToExecute', tasksNum+1,...
                'StopFcn', @(~,~) obj.stopExperiment(),...
                'StartDelay',0);
            start(obj.TrialTimer);

            % Update GUI status
            obj.GUI.setExperimentRunning(true);
            obj.GUI.setStatusText('Running',[0 0.7 0]);
        end
        
        function stopExperiment(obj)
            if ~obj.isRunning
                return;
            end
            obj.isRunning = false;
            obj.stopFlag = true;
            disp('[Controller] Stop Experiment');

            if ~isempty(obj.TrialTimer) && isvalid(obj.TrialTimer)
                stop(obj.TrialTimer);
                delete(obj.TrialTimer);
            end

            % if ~isempty(obj.PollingTimer) && isvalid(obj.PollingTimer)
            %     stop(obj.PollingTimer);
            %     delete(obj.PollingTimer);
            % end

            obj.DataMgr.mergeTrialFiles();  % Merge recorded trial data files

            % Update GUI
            obj.GUI.setExperimentRunning(false);
            obj.GUI.setStatusText('Stopped',[1 0 0]);
        end

        function pauseExperiment(obj, val)
            obj.pauseFlag = val;
            if val
                obj.GUI.setStatusText('Paused',[1 0.5 0]);
                disp('[Controller] Experiment Paused');
            else
                obj.GUI.setStatusText('Running',[0 0.7 0]);
                disp('[Controller] Experiment Resumed');
            end
        end

        %% --------------- runNextTrial -----------------------------
        function runNextTrial(obj)
            if obj.globalTrialCount > obj.totalTrialCount
                disp('[Controller] All trials completed.');
                obj.stopExperiment();
                return;
            end
            if obj.stopFlag || ~obj.isRunning || obj.pauseFlag
                return;
            end

            % -------- Early Training (Reward without Odor) --------
            if obj.currentMode == 1 && strcmp(obj.params.rewardOption, 'WithoutOdor')
                nTrials = obj.params.noOdorTrials;
                tNum    = obj.currentTrial;
                if tNum > nTrials
                    disp('[Controller] Early w/o Odor: All done');
                    obj.stopExperiment();
                    return;
                end
                fprintf('[Controller] NoOdorTrial = %d\n', tNum);

                % no odor
                %obj.DataMgr.startNewTrial(obj.globalTrialCount, obj.currentGroup, groupTrial, obj.currentOdor);
                obj.DataMgr.startNewTrial(obj.globalTrialCount, 0, tNum, 0);
                obj.Teensy.sendTrialParameters();

                % obj.currentTrial = obj.currentTrial + 1;
                % obj.globalTrialCount = obj.globalTrialCount + 1;

                % startPollingIfNeeded(obj);
                obj.GUI.updateTrialInfo(nTrials, 0, tNum, 0, 0);
                %obj.GUI.updateTrialInfo(obj.totalTrialCount, gNum, tNum, nTrials, odorVal, nextOdor);

                return;

            else
                % -------- Standard or Early(Reward w/ Odor) --------
                gNum = obj.currentGroup;
                % disp(['DEBUG: runNextTrial => gNum=',num2str(gNum), ...
                %     ', enabled=',num2str(obj.groupData(gNum).enabled), ...
                %     ', nTrials=',num2str(obj.groupData(gNum).nTrials), ...
                %     ', noGoList=', mat2str(obj.groupData(gNum).noGoList)]);
                if gNum < 1 || gNum > numel(obj.groupData)
                    disp('[Controller test] All groups done');
                    fprintf('[Controller] gNum = %d\n', gNum);
                    obj.stopExperiment();
                    return;
                end
                if ~obj.groupData(gNum).enabled
                    obj.currentGroup = gNum + 1;
                    runNextTrial(obj);
                    return;
                end

                % Get trial details for the current group
                tNum = obj.groupData(gNum).currentTrial;
                nTrials = obj.groupData(gNum).nTrials;

                if tNum > nTrials
                    disp(['[Controller] Group ', num2str(gNum), ' done -> next group']);
                    obj.currentGroup = gNum + 1;
                    runNextTrial(obj);
                    return;
                end

                % Retrieve odor value from StimulationManager for this trial
                odorVal = obj.StimMgr.getOdor(gNum, tNum);
                obj.currentOdor = odorVal;  %

                % Set up serial callback if not already set
                if ~obj.isCallbackSet

                    flush(obj.Teensy.SerialObj);        % Flush the serial buffer
                    obj.Teensy.flushBuffer();           % Flush the accumulated buffer
                    configureCallback(obj.Teensy.SerialObj, "byte", 25, @(src, event) obj.Teensy.parseDataCallback(src, event));
                    obj.isCallbackSet = true;
                end


                % send command to Teensy
                obj.Teensy.sendTrialParameters();

                fprintf('[Controller] runNextTrial => Group %d, G-Trial=%d, Global=%d, Odor=%d\n',...
                    gNum, tNum, obj.globalTrialCount, odorVal);

                % startPollingIfNeeded(obj);

                if tNum < nTrials
                    nextOdor = obj.StimMgr.getOdor(gNum, tNum+1);
                else
                    nextOdor = -1;
                end
                obj.GUI.updateTrialInfo(obj.totalTrialCount, gNum, tNum, nTrials, odorVal, nextOdor);

                % Increment trial count
                %obj.groupData(gNum).currentTrial = tNum + 1;
                %fprintf('[DEBUG] After increment: Group %d, CurrentTrial=%d\n', gNum, obj.groupData(gNum).currentTrial);
                %obj.globalTrialCount = obj.globalTrialCount + 1;
            end
        end

        %% ----------- Manual Reward -----------------
        % open the reward A valve
        function sendManualRewardA(obj)
            % Execute manual reward for port A when the corresponding button is clicked
            fprintf('[Controller] Manual Reward A triggered\n');
            obj.manualRewardA = true;
            obj.Teensy.sendTrialParameters();
            obj.manualRewardA = false;
        end

        % open the reward A valve
        function sendManualRewardB(obj)
            fprintf('[Controller] Manual Reward B triggered\n');
            obj.manualRewardB = true;
            obj.Teensy.sendTrialParameters();
            obj.manualRewardB = false;
        end


        %% -------------------- Camera ----------------------
        function toggleCamera(obj)
            if ~obj.CamMgr.IsActive
                obj.CamMgr.startCamera();
            else
                obj.CamMgr.stopCamera();
            end
        end

        %% ------------------ Plot -------------------
        function toggleSniffPlot(obj)
            if obj.PlotMgr.ShowSniffPlot
                obj.PlotMgr.toggleSniffPlot();  % Hide
            else
                obj.PlotMgr.toggleSniffPlot();  % Show
            end
        end

        %% ------------------------ Teensy events handling -------------------
        function onEventPacket(obj, opcode, timestampOn, durationVal)
            % Handles events from Teensy based on opcode values
            switch opcode
                case 1  % TRIAL_START
                    groupTrial = obj.groupData(obj.currentGroup).currentTrial;
                    obj.DataMgr.startNewTrial(obj.globalTrialCount, obj.currentGroup, groupTrial, obj.currentOdor);
                    %fprintf('[DEBUG] Before startNewTrial: groupTrial=%d, globalTrial=%d\n', groupTrial, obj.globalTrialCount);

                    obj.DataMgr.logEvent(opcode, timestampOn, durationVal);
                    fprintf('[Controller] TRIAL_START at %d\n', timestampOn);
                    obj.PlotMgr.resetSniffData();

                    newTrial = obj.DataMgr.CurrentTrialData;
                    isGoOdor = (newTrial.odor == obj.groupData(newTrial.groupIdx).goOdor); % Check if it's a Go odor
                    %fprintf('[Controller] isGoOdor= %d\n', isGoOdor);

                    currentOdorList = obj.groupData(obj.currentGroup).odorList;
                    % fprintf('[AAAdebug] currentOdorList = %s\n', num2str(currentOdorList))
                    groupGoOdor = obj.groupData(obj.currentGroup).goOdor;

                    obj.PlotMgr.updatePlotData(newTrial.globaltrialIdx, newTrial.groupIdx, newTrial.groupTrialIdx, newTrial.odor, isGoOdor, 0, currentOdorList,groupGoOdor);


                case 2  % ODOR_ON
                    obj.GUI.setOdorIndicator(true);
                    obj.DataMgr.logEvent(opcode, timestampOn, durationVal);

                case 3  % ODOR_OFF
                    obj.GUI.setOdorIndicator(false);
                    obj.DataMgr.logEvent(opcode, timestampOn, durationVal);

                case 4  % LICK_A_ON
                    obj.GUI.setLickAIndicator(true);
                    obj.DataMgr.logEvent(opcode, timestampOn, durationVal);

                case 5  % LICK_A_OFF
                    obj.GUI.setLickAIndicator(false);
                    obj.DataMgr.logEvent(opcode, timestampOn, durationVal);


                case 9  % Lick Port A Correct Info
                    % durationVal == 1 => Correct, == 0 => Incorrect
                    if durationVal == 1
                        obj.DataMgr.CurrentTrialData.correct = 1;
                    else
                        obj.DataMgr.CurrentTrialData.correct = 0;
                    end
                    %fprintf('[Controller] case 9= %d\n', durationVal);

                    % Get current trial data
                    newTrial = obj.DataMgr.CurrentTrialData;
                    isGoOdor = (newTrial.odor == obj.groupData(newTrial.groupIdx).goOdor);
                    % Retrieve odor list for the current group
                    currentOdorList = obj.groupData(obj.currentGroup).odorList;
                    groupGoOdor = obj.groupData(obj.currentGroup).goOdor;


                    % Update plot with trial results
                    % (globalTrialNum, groupNum, groupTrialNum, thisOdorNum, isGoOdor, correct, odorList)
                    obj.PlotMgr.updatePlotData(newTrial.globaltrialIdx, ...
                        newTrial.groupIdx, ...
                        newTrial.groupTrialIdx, ...
                        newTrial.odor, ...
                        isGoOdor, ...
                        obj.DataMgr.CurrentTrialData.correct, ...
                        currentOdorList,...
                        groupGoOdor);


                case 11 % TRIAL_END

                    if obj.currentGroup > 0 && obj.currentGroup <= numel(obj.groupData)
                        obj.groupData(obj.currentGroup).currentTrial = obj.groupData(obj.currentGroup).currentTrial + 1;
                    end

                    obj.globalTrialCount = obj.globalTrialCount + 1;

                    %obj.DataMgr.saveTrialData();
                    obj.DataMgr.logEvent(opcode, timestampOn, durationVal);
                    configureCallback(obj.Teensy.SerialObj, "off");
                    pause(0.005);
                    flush(obj.Teensy.SerialObj);        % Flush the serial buffer
                    obj.Teensy.flushBuffer();           % Flush the accumulated buffer
                    obj.isCallbackSet=false;

                otherwise
                    fprintf('[Controller] Unknown opcode=%d\n', opcode);
            end
        end

        function onAnalogPacket(obj, pktType, timestamp, samples)
            obj.DataMgr.logAnalogData(pktType, timestamp, samples);
            if pktType == 1
                obj.PlotMgr.updateSniffData(samples);
            end
        end

        %% -------------------------- Internal Utilities --------------------------
        % function startPollingIfNeeded(obj)
        %     if ~isempty(obj.PollingTimer) && isvalid(obj.PollingTimer)
        %         stop(obj.PollingTimer);
        %         delete(obj.PollingTimer);
        %     end
        %     obj.PollingTimer = timer('ExecutionMode','fixedRate',...
        %         'Period',0.001,...
        %         'TimerFcn',@(~,~) obj.Teensy.pollTeensyData(),...
        %         'BusyMode','drop');
        %     start(obj.PollingTimer);
        % end
    
    end

    methods (Access = private)
        function deleteIfValid(obj, handleObj)
            if ~isempty(handleObj) && isvalid(handleObj)
                delete(handleObj);
            end
        end
    end

end
