classdef DataManager < handle
    % Handles session data management, trial data logging, and event/analog data recording.
    % Important:
    % - `logEvent`: Logs specific trial events based on the opcode. (e.g., lick event, rweard, etc..) "pktType=0"
    % - `logAnalogData`: Stores analog data (e.g., sniffing, licking) based on pktType ( 1, 2, 3...).
    % - Modify or add new cases in `logEvent` and `logAnalogData` as needed.

    properties
        Controller
        BasePath string = "C:\temp"
        SessionPath string = ""
        SessionActive logical = false

        SessionMeta struct
        CurrentTrialData struct  % current trial data buffer
        globalTrialCount double = 0 
        params ExperimentParams  

        PlotData struct
    end

    methods
        function obj = DataManager(params,controller)
            obj.params = params;
            obj.Controller = controller;
            obj.PlotData = struct('trialNum',{}, 'group',{}, 'odor',{}, 'isGoOdor',{}, 'correct',{});
            
            if ~isfolder(obj.BasePath)
                mkdir(obj.BasePath);
            end
        end

        function createSessionFolderAndMetadata(obj, params, groupData, currentMode)

            if obj.Controller.globalTrialCount == 1

                timeStr = datestr(now, 'yyyy-mm-dd_HH-MM-SS');
                prefix = 'EXP_';
                if currentMode == 1
                    prefix = 'TRA_';
                end
                folderName = [prefix, timeStr];
                obj.SessionPath = fullfile(obj.BasePath, folderName);
                if ~isfolder(obj.SessionPath)
                    mkdir(obj.SessionPath);
                end
                fprintf('[DataManager] New session folder created: %s\n', obj.SessionPath);

            else
                fprintf('[DataManager] Retaining existing session folder: %s\n', obj.SessionPath);
            end

            obj.SessionActive = true;

            % saving metadata
            obj.SessionMeta = struct();
            obj.SessionMeta.startTime = datestr(now);
            obj.SessionMeta.params = params.convertParamsToStruct();
            obj.SessionMeta.groupData = groupData;
            obj.SessionMeta.mode = currentMode;

            metaName = ['metadata.mat'];
            metaPath = fullfile(obj.SessionPath, metaName);
            sessionMeta = obj.SessionMeta; %#ok<NASGU>
            save(metaPath, 'sessionMeta');

            fprintf('[DataManager] Session folder = %s\n', obj.SessionPath);
        end



        function startNewTrial(obj, trialIdx, groupIdx, groupTrial, odor)
            if nargin < 4
                error('[DataManager] startNewTrial requires trialIdx, groupIdx, and odor!');
            end

            obj.globalTrialCount = trialIdx;

            obj.CurrentTrialData = struct( ...
                'globaltrialIdx', trialIdx, ...
                'groupIdx', groupIdx, ...
                'groupTrialIdx', groupTrial, ...
                'odor',     odor, ...
                'events',   struct( ...
                'StartTrial',      [], ...
                'LickAStart',      [], ...
                'LickAEnd',        [], ...
                'LickADuration',   [], ...
                'LickBStart',      [], ...
                'LickBEnd',        [], ...
                'LickBDuration',   [], ...
                'EndTrial',        [] ...
                ), ...
                'analog',   struct( ...
                'Sniff',                 [], ...
                'SniffTimestamps',       [], ...
                'LickPortA',             [], ...
                'LickPortA_Timestamps',  [], ...
                'LickPortB',             [], ...
                'LickPortB_Timestamps',  [] ...
                ) ...
                );


            fprintf('[DataManager] Initialized new trial: %d (Group: %d, Odor: %d)\n', trialIdx, groupIdx, odor);
        end


        function logEvent(obj, opcode, timestamp, duration)
            switch opcode
                case 1  % TRIAL_START

                    obj.CurrentTrialData.events.StartTrial = timestamp;
                    fprintf('[DataManager] Trial %d started at %d\n', obj.globalTrialCount, timestamp);

                case 4  % LICK_A_ON
                    obj.CurrentTrialData.events.LickAStart = [obj.CurrentTrialData.events.LickAStart, timestamp];

                case 5  % LICK_A_OFF
                    obj.CurrentTrialData.events.LickAEnd = [obj.CurrentTrialData.events.LickAEnd, timestamp];
                    obj.CurrentTrialData.events.LickADuration = [obj.CurrentTrialData.events.LickADuration, duration];
                    %fprintf('[DataManager] Trial %d LickA at %d\n', obj.globalTrialCount, timestamp);

                case 6  % LICK_B_ON 
                    obj.CurrentTrialData.events.LickBStart = [obj.CurrentTrialData.events.LickBStart, timestamp];

                case 7  % LICK_B_OFF
                    obj.CurrentTrialData.events.LickBEnd = [obj.CurrentTrialData.events.LickBEnd, timestamp];
                    obj.CurrentTrialData.events.LickBDuration = [obj.CurrentTrialData.events.LickBDuration, duration];

                case 11 % TRIAL_END 
                    obj.CurrentTrialData.events.EndTrial = timestamp;
                    %fprintf('[DataManager] Trial %d ended at %d. Data saved.\n', obj.globalTrialCount, timestamp);
                    obj.saveTrialData(); % 

            end
        end



        function logAnalogData(obj, pktType, timestamp, samples)
            switch pktType
                case 1 % Sniff 
                    sniffSamplingRate = obj.params.sniffRate * 1000; % Hz 
                    sniffTimeStep = 1e6 / sniffSamplingRate; 
                    samples = samples(:);
                    numSamples = length(samples);
                    newTimestamps = timestamp + (0:numSamples-1)' * sniffTimeStep;

                    if isempty(obj.CurrentTrialData.analog.Sniff)
                        obj.CurrentTrialData.analog.Sniff = samples;
                        obj.CurrentTrialData.analog.SniffTimestamps = newTimestamps;
                    else
                        %newTimestamps = timestamp + (0:length(samples)-1)' * sniffTimeStep;
                        obj.CurrentTrialData.analog.Sniff = [obj.CurrentTrialData.analog.Sniff; samples];
                        obj.CurrentTrialData.analog.SniffTimestamps = [obj.CurrentTrialData.analog.SniffTimestamps; newTimestamps];
                    end

                case 2 % Lick Port A 
                    lickSamplingRate = obj.params.lickRate * 1000; % Hz 
                    lickTimeStep = 1e6 / lickSamplingRate; 

                    if isempty(obj.CurrentTrialData.analog.LickPortA)
                        obj.CurrentTrialData.analog.LickPortA = samples;
                        obj.CurrentTrialData.analog.LickPortA_Timestamps = timestamp + (0:length(samples)-1)' * lickTimeStep;
                    else
                        newTimestamps = timestamp + (0:length(samples)-1)' * lickTimeStep;
                        obj.CurrentTrialData.analog.LickPortA = [obj.CurrentTrialData.analog.LickPortA; samples];
                        obj.CurrentTrialData.analog.LickPortA_Timestamps = [obj.CurrentTrialData.analog.LickPortA_Timestamps; newTimestamps];
                    end

                case 3 % Lick Port B 

                    lickSamplingRate = obj.params.lickRate * 1000; % Hz 
                    lickTimeStep = 1e6 / lickSamplingRate; 

                    if isempty(obj.CurrentTrialData.analog.LickPortB)
                        obj.CurrentTrialData.analog.LickPortB = samples;
                        obj.CurrentTrialData.analog.LickPortB_Timestamps = timestamp + (0:length(samples)-1)' * lickTimeStep;
                    else
                        newTimestamps = timestamp + (0:length(samples)-1)' * lickTimeStep;
                        obj.CurrentTrialData.analog.LickPortB = [obj.CurrentTrialData.analog.LickPortB; samples];
                        obj.CurrentTrialData.analog.LickPortB_Timestamps = [obj.CurrentTrialData.analog.LickPortB_Timestamps; newTimestamps];
                    end

            end
        end


        function saveTrialData(obj)
            if isempty(obj.CurrentTrialData)
                warning('[DataManager] No trial data to save.');
                return;
            end

            % file path
            fileName = sprintf('Trial_%03d.mat', obj.globalTrialCount);
            savePath = fullfile(obj.SessionPath, fileName);

            % current data path
            trialData = obj.CurrentTrialData;
            save(savePath, 'trialData');

            fprintf('[DataManager] Trial %d saved: %s\n', obj.globalTrialCount, savePath)

            % PlotData
            newTrial.trialNum = obj.globalTrialCount;
            newTrial.group = obj.CurrentTrialData.groupIdx;  
            newTrial.odor = obj.CurrentTrialData.odor;

            currentOdor = obj.CurrentTrialData.odor;
            if obj.CurrentTrialData.groupIdx < 1 || obj.CurrentTrialData.groupIdx > numel(obj.SessionMeta.groupData)
                goOdor = 0;  
                isGoOdor = ismember(currentOdor, goOdor);
            else
                currentGroupIdx = obj.CurrentTrialData.groupIdx;
                goOdor = obj.SessionMeta.groupData(currentGroupIdx).goOdor;
                isGoOdor = ismember(currentOdor, goOdor);
            end

            newTrial.isGoOdor = isGoOdor; % Go Odor 
            
            %fprintf('[DataManager] goOdor=%d\n', goOdor);
            if ~isfield(obj.CurrentTrialData, 'correct') || isempty(obj.CurrentTrialData.correct)
                newTrial.correct = 0;
            else
                newTrial.correct = obj.CurrentTrialData.correct;
            end
            obj.addPlotData(newTrial);

        end

        function addPlotData(obj, newTrial)
            
            obj.PlotData(end+1) = newTrial;
        end


        function mergeTrialFiles(obj)
            if ~obj.SessionActive || obj.SessionPath == ""
                return;
            end
            trialFiles = dir(fullfile(obj.SessionPath, '*Trial_*.mat'));
            if isempty(trialFiles)
                fprintf('[DataManager] No trial files to merge.\n');
                return;
            end
            sessionData = obj.SessionMeta;
            sessionData.trials = cell(numel(trialFiles), 1);

            
            for i = 1:numel(trialFiles)
                fPath = fullfile(obj.SessionPath, trialFiles(i).name);
                S = load(fPath, 'trialData');
                sessionData.trials{i} = S.trialData;
            end

            outFile = sprintf('Session_%s_%s.mat', obj.SessionMeta.params.mouseID, datestr(now, 'yyyy-mm-dd_HH-MM-SS'));
            outPath = fullfile(obj.SessionPath, outFile);
            save(outPath, 'sessionData');
            fprintf('[DataManager] Merged => %s\n', outPath);
        end
    end
end
