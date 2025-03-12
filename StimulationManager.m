classdef StimulationManager < handle
    % STIMULATIONMANAGER
    % Generates and manages the odor (or other stimulus) lists.
    % Can regenerate a portion of the list if needed (e.g., updating GoOdorFreq mid-experiment).
    

    properties
        groupData   GroupData     % Stimuli information for each group (goOdor, noGoList, nTrials, etc.)
        params      ExperimentParams   % Experiment parameters (e.g., goOdorFreq)    
        Controller
    end

    methods
        function obj = StimulationManager(groupData, params, controller)
            %   groupData: 1xN structure array (set in MouseBehaviorController)
            %              containing fields like enabled, goOdor, noGoList, nTrials, odorList, etc.
            %   params: Experiment parameters (such as goOdorFreq)
            obj.groupData = groupData;      
            obj.params = params;            
            obj.Controller = controller;    
        end

        function generateOdorListForGroup(obj, gNum, startTrial, goFreq)
            % generateOdorListForGroup(obj, gNum, startTrial, goFreq)
            %
            % - For a specific group (gNum),
            % - Generates a new odor list from 'startTrial' to 'nTrials' based on random numbers.
            % - If startTrial = 1, generates the entire list (from 1 to nTrials).
            % - If there are multiple No-Go odors, allocates the (100 - goFreq)% probability uniformly.
            % - The portion from trial 1 to (startTrial - 1) is preserved from the existing odorList.
            %
            % Example:
            %   obj.generateOdorListForGroup(2, 1, 50); % Regenerate the entire list for Group 2 with Go frequency 50%
            %   obj.generateOdorListForGroup(1, 10, 80); % Regenerate from trial 10 to end for Group 1 with Go frequency 80%
            

            if gNum < 1 || gNum > numel(obj.groupData)
                warning('Invalid group index: %d', gNum);
                return;
            end


            if obj.groupData(gNum).nTrials < 1
                warning('Group %d has no valid "nTrials".', gNum);
                return;
            end

            nTrials = obj.groupData(gNum).nTrials;
            fprintf('[StimulationManager] Trial number = %d\n', nTrials);


            % Initialize odorList if empty
            if isempty(obj.groupData(gNum).odorList)
                obj.groupData(gNum).odorList = zeros(nTrials,1); 
            end

            if startTrial < 1
                startTrial = 1;
            end
            if startTrial > nTrials
                % If startTrial is greater than nTrials, there is no section to update
                warning('startTrial (%d) > nTrials (%d). No update performed.', ...
                    startTrial, nTrials);
                return;
            end

            % Get Go/No-Go related information
            goOdor   = obj.groupData(gNum).goOdor;    % Although assumed to always be 1, error handling is preserved
            noGoList = obj.groupData(gNum).noGoList;  % example: [2, 3], etc.
            N        = length(noGoList);
            fprintf('[StimulationManager] NoGo number = %s\n', N);
            % goProb = goFreq% => 0.0 ~ 1.0
            goProb   = goFreq / 100; 
            % noGoProb:  (1 - goProb)
            % If there are multiple NoGo odors, assign each a probability of (1 - goProb)/N
            

                
            for i = startTrial : nTrials
                r = rand();
                if r < goProb
                    % Go odor selected
                    obj.groupData(gNum).odorList(i) = goOdor;
                else
                    % NoGo
                    if N > 0
                        % Randomly pick one from the NoGo list
                        idx = ceil(rand() * N);  
                        obj.groupData(gNum).odorList(i) = noGoList(idx);
                    else
                        % If NoGoList is empty, fall back to using the Go odor
                        obj.groupData(gNum).odorList(i) = goOdor;
                    end
                end
            end

            % for debuging 
            if startTrial == 1
                fprintf('[StimulationManager] Group %d odorList updated (1~%d) with goFreq=%d%%\n', ...
                    gNum, nTrials, goFreq);
                fprintf('[StimulationManager] Group%d OdorList = %s\n', gNum, num2str(obj.groupData(gNum).odorList'));

            else
                fprintf('[StimulationManager] New OdorList updated = %s\n', gNum, num2str(obj.groupData(gNum).odorList'));
                    
            end

            % Update session folder and metadata in DataMgr (if needed)
            obj.Controller.DataMgr.createSessionFolderAndMetadata(obj.Controller.params, obj.Controller.groupData, obj.Controller.currentMode);
        end

        function odorVal = getOdor(obj, gNum, tNum)
            % getOdor: Returns the odor ID for a specific group (gNum) and trial (tNum)
            % - If not available, returns -1 (for error handling)
            if gNum < 1 || gNum > numel(obj.groupData)
                odorVal = -1;
                return;
            end
            
            if tNum < 1 || tNum > obj.groupData(gNum).nTrials
                odorVal = -1;
                return;
            end
            if isempty(obj.groupData(gNum).odorList)
                odorVal = -1;
                return;
            end
            odorVal = obj.groupData(gNum).odorList(tNum);
        end

        function updateGoOdorFrequency(obj)
            % Updates the odor list for the current group based on the new Go odor frequency.

            gNum = obj.getCurrentGroup();
            
            currentTrial = obj.groupData(gNum).currentTrial;
            startTrial = currentTrial + 2;                      % Regenerate from trial currentTrial+2 onward
            newFreq = obj.params.goOdorFreq;
            fprintf('[StimulationManager] currentTrial = %d\n', currentTrial);

            
            if startTrial > obj.groupData(gNum).nTrials
                return;
            end

            obj.generateOdorListForGroup(gNum, startTrial, newFreq);

        end

        function gNum=getCurrentGroup(obj)
            % Returns the current group number from the parent controller.
            gNum=obj.Controller.currentGroup;
        end
    end
end
