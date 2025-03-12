classdef PlotManager < handle
    properties
        ShowSniffPlot logical
        SniffFig   
        SniffAxes  
        OldLine    % past data
        NewLine    % recent data
        SniffData double

        % Main Dashboard
        MainFig
        RawDataAxes
        SuccessRateAxes
        GoNoGoAxes
        OdorAxes

        % data storage
        prevGroupIdx            % Previously plotted group index (for detecting changes)
        PlotData struct         % Structure to store plotting data:
                                %   - globalTrials: global trial numbers (array)
                                %   - groups: group numbers (array)
                                %   - groupTrials: trial numbers within each group (array)
                                %   - thisOdors: odor value assigned for each trial (array)
                                %   - isGoOdors: flag array (1: Go, 0: No-Go)
                                %   - corrects: correctness of each trial (array, 1: correct, 0: incorrect)
                                %   - odorList: the full, updated odor list (array)
                                %   - groupGoOdor: the Go odor for the current group
    end

    methods
        function obj = PlotManager()
            obj.ShowSniffPlot = false;
            obj.SniffFig = [];  
            obj.SniffAxes = [];
            obj.OldLine = [];
            obj.NewLine = [];
            obj.SniffData = [];
            
            obj.MainFig = [];
            obj.RawDataAxes = [];
            obj.SuccessRateAxes = [];
            obj.GoNoGoAxes = [];
            obj.OdorAxes = [];
            
            obj.PlotData = struct(...
                'globalTrials', [], ...   % Global trial numbers
                'groups',         [], ...   % Group numbers
                'groupTrials',    [], ...   % Trial numbers within groups
                'thisOdors',      [], ...   % Odor values assigned per trial
                'isGoOdors',      [], ...   % Go/No-Go flags (1: Go, 0: No-Go)
                'corrects',       [], ...   % Correctness for each trial (1: correct, 0: incorrect)
                'odorList',       [],...
                'groupGoOdor',      []);       
        end

        function delete(obj)
            obj.closeSniffFig();
            obj.closeMainFig();
        end

        % Sniff Plot Functions 
        function toggleSniffPlot(obj)
            % Toggles the display of the sniff plot on/off.
            obj.ShowSniffPlot = ~obj.ShowSniffPlot;
            if obj.ShowSniffPlot
                obj.openSniffFig();
            else
                obj.closeSniffFig();
            end
        end

        function resetSniffData(obj)
            % Resets the sniff data and updates the plot if visible.
            obj.SniffData = [];
            if obj.ShowSniffPlot
                obj.drawSniff();
            end
        end

        function updateSniffData(obj, newSamples)
            % Appends new samples to the sniff data and redraws the plot.
            if ~obj.ShowSniffPlot
                return;
            end
            obj.SniffData = [obj.SniffData; double(newSamples(:))];
            obj.drawSniff();
            pause(0.005);
        end

        % Main Dashboard --------------------
        function openMainPlots(obj)
            if isempty(obj.MainFig) || ~isvalid(obj.MainFig)
                % Create a uifigure with pixel dimensions.
                obj.MainFig = uifigure('Name','Plot', 'Position',[670, 70, 500, 800]);

                %  2x2 uigridlayout.
                gl = uigridlayout(obj.MainFig, [2, 2]);
                % Set the first row to be half the height of the second row (relative ratio).
                gl.RowHeight = {'1x', '2x'};
                gl.ColumnWidth = {'1x', '1x'};

                % Plot 1: Raw Data uses both columns in the first row
                obj.RawDataAxes = uiaxes(gl);
                obj.RawDataAxes.Layout.Row = 1;
                obj.RawDataAxes.Layout.Column = [1 2];
                xlabel(obj.RawDataAxes, 'Trial Number');
                ylabel(obj.RawDataAxes, 'Odor Type');
                grid(obj.RawDataAxes, 'on');

                % Plot 2 & Plot 3: Place in a nested panel in the second row, first column.
                panelNested = uipanel(gl);
                panelNested.Layout.Row = 2;
                panelNested.Layout.Column = 1;
                nestedGL = uigridlayout(panelNested, [2,1]);
                nestedGL.RowHeight = {'1x', '1x'};

                % Plot 2: Cumulative Success Rate
                obj.SuccessRateAxes = uiaxes(nestedGL);
                obj.SuccessRateAxes.Layout.Row = 1;
                title(obj.SuccessRateAxes, 'Plot 2: Cumulative Success Rate');
                xlabel(obj.SuccessRateAxes, 'Trial Number');
                grid(obj.SuccessRateAxes, 'on');

                % Plot 3: Go vs No-Go Success Rate
                obj.GoNoGoAxes = uiaxes(nestedGL);
                obj.GoNoGoAxes.Layout.Row = 2;
                title(obj.GoNoGoAxes, 'Plot 3: Success Rate (Go vs No-Go)');
                xlabel(obj.GoNoGoAxes, 'Trial Number');

                % Plot 4: Success Rate by Odor placed in the second row, second column.
                obj.OdorAxes = uiaxes(gl);
                obj.OdorAxes.Layout.Row = 2;
                obj.OdorAxes.Layout.Column = 2;
                title(obj.OdorAxes, 'Plot 4: Success Rate by Odor');
                xlabel(obj.OdorAxes, 'Trial Number');
                ylabel(obj.OdorAxes, 'Success Rate (%)');
                grid(obj.OdorAxes, 'on');
            end
        end

        % Old version of raw data plotting, using global trial data
        function plotRawData_old(obj)
            if isempty(obj.RawDataAxes) || ~isvalid(obj.RawDataAxes)
                return;
            end

            % Extract required data from PlotData
            globalTrials = obj.PlotData.globalTrials;    
            groups       = obj.PlotData.groups;           
            groupTrials  = obj.PlotData.groupTrials;        
            isGoOdors    = obj.PlotData.isGoOdors;
            corrects     = obj.PlotData.corrects;
            odorListArr  = obj.PlotData.odorList;            
            groupGoOdor  = obj.PlotData.groupGoOdor;


            if isempty(globalTrials)
                return;
            end

            numTrials = length(globalTrials);
            currentTrialIdx = numTrials;  % Assume current trial is the last index

            % Set the range for x-axis:
            if numTrials < 21
                startIdx = 1;
                endIdx = 40;  % Fixed x-axis range from 1 to 40
                xLimits = [1, 40];
            else
                startIdx = max(1, currentTrialIdx - 20);
                predictedEnd = currentTrialIdx + 20;
                if length(odorListArr) < predictedEnd
                    endIdx = length(odorListArr);
                else
                    endIdx = predictedEnd;
                end
                xLimits = [globalTrials(startIdx), globalTrials(numTrials) + (endIdx - numTrials)];
            end

            pastIdx = startIdx : (currentTrialIdx - 1);
            currentIdx = currentTrialIdx;
            futureIdx = (currentTrialIdx + 1) : endIdx;

            cla(obj.RawDataAxes);
            hold(obj.RawDataAxes, 'on');

            % disp('DEBUG: odorListArr contents:');
            % disp(odorListArr);

            % Plot future trials (predicted values from odorListArr)
            for idx = futureIdx
                x = globalTrials(numTrials) + (idx - numTrials);
                if idx > length(odorListArr)
                    continue;  
                end
                odorVal = odorListArr(idx);
                if odorVal == groupGoOdor
                    y = 2;
                    color = 'b';
                else
                    y = 1;
                    color = 'r';
                end
                markerSize = 60;
                scatter(obj.RawDataAxes, x, y, markerSize, color, 'o', 'LineWidth', 1);
            end

            % current trial
            if currentIdx <= numTrials
                x = globalTrials(currentIdx);
                if isGoOdors(currentIdx) == 1
                    y = 2;
                    color = 'b';
                else
                    y = 1;
                    color = 'r';
                end
                markerSize = 100;
                if corrects(currentIdx) == 1
                    markerFaceColor = color;
                else
                    markerFaceColor = 'none';
                end
                scatter(obj.RawDataAxes, x, y, markerSize, color, 'o', 'LineWidth', 3, 'MarkerFaceColor', markerFaceColor);
                % text(x, y, sprintf('G:%d', groupTrials(currentIdx)), 'FontSize',10, 'FontWeight','bold', 'HorizontalAlignment','center', 'VerticalAlignment','bottom');
            end

            % Plot past trials
            for idx = pastIdx
                if idx > numTrials, continue; end
                x = globalTrials(idx);
                if isGoOdors(idx) == 1
                    y = 2;
                    color = 'b';
                else
                    y = 1;
                    color = 'r';
                end
                markerSize = 80;
                if corrects(idx) == 1
                    markerFaceColor = color;
                else
                    markerFaceColor = 'none';
                end
                scatter(obj.RawDataAxes, x, y, markerSize, color, 'o', 'LineWidth', 2, 'MarkerFaceColor', markerFaceColor);
                % text(x, y, sprintf('G:%d', groupTrials(idx)), 'FontSize',8, 'HorizontalAlignment','center', 'VerticalAlignment','bottom');
            end





            %xlabel(obj.RawDataAxes, 'Global Trial Number');
            ylabel(obj.RawDataAxes, 'Odor Type');
            grid(obj.RawDataAxes, 'on');
            xlim(obj.RawDataAxes, xLimits);
            ylim(obj.RawDataAxes, [0.5, 2.5]);
            yticks(obj.RawDataAxes, [1, 2]);
            yticklabels(obj.RawDataAxes, {'No-Go', 'Go'});

            hold(obj.RawDataAxes, 'off');
            drawnow;
        end

        function plotRawData(obj) 
            if isempty(obj.RawDataAxes) || ~isvalid(obj.RawDataAxes)
                return;
            end

            if ~isempty(obj.PlotData.groups)
                currentGroupIdx = obj.PlotData.groups(end);  % Get most recent group index
            else
                return;  % 
            end

            if isempty(currentGroupIdx)
                return;
            end


            % Check if the group has changed since the last plot
            if isempty(obj.prevGroupIdx) || obj.prevGroupIdx ~= currentGroupIdx
                cla(obj.RawDataAxes); % Clear axes when switching groups
                obj.prevGroupIdx = currentGroupIdx; % Update stored group index
            end

            % Filter data for the current group only
            groupMask = obj.PlotData.groups == currentGroupIdx;
            groupTrials = obj.PlotData.groupTrials(groupMask);
            groupIsGoOdors = obj.PlotData.isGoOdors(groupMask);
            groupCorrects = obj.PlotData.corrects(groupMask);
            odorListArr = obj.PlotData.odorList;
            groupGoOdor = obj.PlotData.groupGoOdor;

            if isempty(groupTrials)
                return;
            end

            % Get the number of trials for the current group
            numTrials = length(groupTrials);
            currentTrialIdx = numTrials;  

            % Set the trial range to display:
            % - If there are fewer than 40 data points, fix the x-axis from 1 to 40.
            % - Otherwise, set the start index to currentTrialIdx - 20, and the predicted end index to currentTrialIdx + 20 (depending on the length of odorListArr).
            if numTrials < 21
                startIdx = 1;
                endIdx = 40;  % x축은 1~40 고정
                xLimits = [1, 40];
            else
                startIdx = max(1, currentTrialIdx - 20);
                predictedEnd = currentTrialIdx + 20;
                if length(odorListArr) < predictedEnd
                    endIdx = length(odorListArr);
                else
                    endIdx = predictedEnd;
                end
                xLimits = [groupTrials(startIdx), groupTrials(numTrials) + (endIdx - numTrials)];
            end

            % past (startIdx ~ currentTrialIdx-1), current (currentTrialIdx), future  (currentTrialIdx+1 ~ endIdx)
            pastIdx = startIdx : (currentTrialIdx - 1);
            currentIdx = currentTrialIdx;
            futureIdx = (currentTrialIdx + 1) : endIdx;

            cla(obj.RawDataAxes);
            hold(obj.RawDataAxes, 'on');

            % disp('DEBUG: odorListArr contents:');
            % disp(odorListArr);

            % Plot future trials (predicted data)
            for idx = futureIdx
                x = groupTrials(numTrials) + (idx - numTrials);
                if idx > length(odorListArr)
                    continue;  
                end
                odorVal = odorListArr(idx);
                if odorVal == groupGoOdor
                    y = 2;
                    color = 'b';
                else
                    y = 1;
                    color = 'r';
                end
                markerSize = 60;
                scatter(obj.RawDataAxes, x, y, markerSize, color, 'o', 'LineWidth', 1);
            end

            % current trial
            if currentIdx <= numTrials
                x = groupTrials(currentIdx);
                if groupIsGoOdors(currentIdx) == 1
                    y = 2;
                    color = 'b';
                else
                    y = 1;
                    color = 'r';
                end
                markerSize = 100;
                if groupCorrects(currentIdx) == 1
                    markerFaceColor = color;
                else
                    markerFaceColor = 'none';
                end
                scatter(obj.RawDataAxes, x, y, markerSize, color, 'o', 'LineWidth', 3, 'MarkerFaceColor', markerFaceColor);
                % text(x, y, sprintf('G:%d', groupTrials(currentIdx)), 'FontSize',10, 'FontWeight','bold', 'HorizontalAlignment','center', 'VerticalAlignment','bottom');
            end

            % past
            for idx = pastIdx
                if idx > numTrials, continue; end
                x = groupTrials(idx);
                if groupIsGoOdors(idx) == 1
                    y = 2;
                    color = 'b';
                else
                    y = 1;
                    color = 'r';
                end
                markerSize = 80;
                if groupCorrects(idx) == 1
                    markerFaceColor = color;
                else
                    markerFaceColor = 'none';
                end
                scatter(obj.RawDataAxes, x, y, markerSize, color, 'o', 'LineWidth', 2, 'MarkerFaceColor', markerFaceColor);
                % text(x, y, sprintf('G:%d', groupTrials(idx)), 'FontSize',8, 'HorizontalAlignment','center', 'VerticalAlignment','bottom');
            end





            %xlabel(obj.RawDataAxes, 'Global Trial Number');
            ylabel(obj.RawDataAxes, 'Odor Type');
            grid(obj.RawDataAxes, 'on');
            xlim(obj.RawDataAxes, xLimits);
            ylim(obj.RawDataAxes, [0.5, 2.5]);
            yticks(obj.RawDataAxes, [1, 2]);
            yticklabels(obj.RawDataAxes, {'No-Go', 'Go'});

            hold(obj.RawDataAxes, 'off');
            drawnow;
        end


        function plotCumulativeSuccessRate(obj)
            if isempty(obj.SuccessRateAxes) || ~isvalid(obj.SuccessRateAxes)
                return;
            end

            if isempty(obj.PlotData.globalTrials)
                cla(obj.SuccessRateAxes);
                xlim(obj.SuccessRateAxes, [0, 1]);
                return;
            end

            % current group index
            currentGroupIdx = obj.PlotData.groups(end);

            % Filter data for the current group
            groupMask = obj.PlotData.groups == currentGroupIdx;
            groupTrials = obj.PlotData.globalTrials(groupMask);  
            groupCorrects = obj.PlotData.corrects(groupMask);    
            if isempty(groupTrials)
                return;
            end

            % Compute cumulative success rate for the current group
            groupSuccessRate = cumsum(groupCorrects) ./ (1:length(groupCorrects));

            cla(obj.SuccessRateAxes);
            hold(obj.SuccessRateAxes, 'on');

            % Plot success rates for all groups with different colors
            uniqueGroups = unique(obj.PlotData.groups);
            colors = lines(length(uniqueGroups));  

            for i = 1:length(uniqueGroups)
                grp = uniqueGroups(i);
                mask = obj.PlotData.groups == grp;

                if any(mask)
                    xData = obj.PlotData.globalTrials(mask);
                    yData = cumsum(obj.PlotData.corrects(mask)) ./ (1:sum(mask));
                    plot(obj.SuccessRateAxes, xData, yData, '-', 'Color', colors(i, :), 'LineWidth', 1.5);
                end
            end

            % a thicker line
            plot(obj.SuccessRateAxes, groupTrials, groupSuccessRate, '-o', 'Color', colors(end, :), 'LineWidth', 2);

            xlabel(obj.SuccessRateAxes, 'Global Trial Number');
            ylabel(obj.SuccessRateAxes, 'Cumulative Success Rate');
            title(obj.SuccessRateAxes, 'Cumulative Success Rate Over Trials');

            xMin = min(obj.PlotData.globalTrials);
            xMax = max(obj.PlotData.globalTrials);

            if xMin == xMax
                xMax = xMin + 1;
            end

            xlim(obj.SuccessRateAxes, [xMin, xMax]);
            ylim(obj.SuccessRateAxes, [0 1]);
            grid(obj.SuccessRateAxes, 'on');

            hold(obj.SuccessRateAxes, 'off');
        end

        function plotGoNoGoSuccessRate(obj)
            if isempty(obj.GoNoGoAxes) || ~isvalid(obj.GoNoGoAxes)
                return;
            end

            % Extract updated data fields
            trials   = obj.PlotData.globalTrials;
            corrects = obj.PlotData.corrects;
            isGoOdors = obj.PlotData.isGoOdors;

            if isempty(trials)
                return;
            end

            % Determine indices for Go and No-Go trials
            goIdx   = (isGoOdors == 1);
            noGoIdx = (isGoOdors == 0);

            if any(goIdx)
                goTrials = trials(goIdx);
                goSuccess = cumsum(corrects(goIdx)) ./ (1:sum(goIdx));
            else
                goTrials = [];
                goSuccess = [];
            end

            if any(noGoIdx)
                noGoTrials = trials(noGoIdx);
                noGoSuccess = cumsum(corrects(noGoIdx)) ./ (1:sum(noGoIdx));
            else
                noGoTrials = [];
                noGoSuccess = [];
            end

            cla(obj.GoNoGoAxes);
            hold(obj.GoNoGoAxes, 'on');

            if ~isempty(goTrials)
                plot(obj.GoNoGoAxes, goTrials, goSuccess, '-b', 'LineWidth', 1.5);
            end
            if ~isempty(noGoTrials)
                plot(obj.GoNoGoAxes, noGoTrials, noGoSuccess, '-r', 'LineWidth', 1.5);
            end

            %legend(obj.GoNoGoAxes, {'Go Odor','No-Go Odor'}, 'Location','best');
            %xlabel(obj.GoNoGoAxes, 'Global Trial Number');
            %ylabel(obj.GoNoGoAxes, 'Cumulative Success Rate');
            title(obj.GoNoGoAxes, 'Success Rate (Go vs No-Go)');
            grid(obj.GoNoGoAxes, 'on');
            hold(obj.GoNoGoAxes, 'off');
        end

        % Update all dashboard plots.
        function updatePlots(obj)
            obj.plotRawData();
            obj.plotCumulativeSuccessRate();
            %obj.plotGoNoGoSuccessRate();
            %obj.plotSuccessRateByOdor();
            drawnow;
        end



        function plotSuccessRateByOdor(obj)
            if isempty(obj.OdorAxes) || ~isvalid(obj.OdorAxes)
                return;
            end

            % Extract necessary data from PlotData
            trials = obj.PlotData.globalTrials;   % global trial number
            odorIDs = obj.PlotData.thisOdors;       % Odor values assigned to each trial
            corrects = obj.PlotData.corrects;       % Correctness for each trial

            if isempty(trials) || isempty(odorIDs)
                cla(obj.OdorAxes);
                title(obj.OdorAxes, 'Success Rate by Odor');
                xlabel(obj.OdorAxes, 'Trial Number');
                ylabel(obj.OdorAxes, 'Success Rate (%)');
                grid(obj.OdorAxes, 'on');
                return;
            end

            % Get unique odor IDs
            uniqueOdors = unique(odorIDs);

            cla(obj.OdorAxes);
            hold(obj.OdorAxes, 'on');

            colors = lines(length(uniqueOdors));        % Assign a color for each odor
            legendEntries = cell(1, length(uniqueOdors));

            % For each odor, compute and plot the cumulative success rate.
            for i = 1:length(uniqueOdors)
                odor = uniqueOdors(i);
                idx = (odorIDs == odor);
                if any(idx)
                    odorTrials = trials(idx);
                    odorCorrects = corrects(idx);
                    [odorTrials, sortIdx] = sort(odorTrials);
                    odorCorrects = odorCorrects(sortIdx);
                    cumSuccess = cumsum(odorCorrects) ./ (1:length(odorCorrects));
                    plot(obj.OdorAxes, odorTrials, cumSuccess, '-o', 'Color', colors(i,:), 'LineWidth', 1.5);
                    legendEntries{i} = sprintf('Odor %d', odor);
                end
            end

            legend(obj.OdorAxes, legendEntries, 'Location', 'best');
            xlabel(obj.OdorAxes, 'Global Trial Number');
            ylabel(obj.OdorAxes, 'Cumulative Success Rate');
            title(obj.OdorAxes, 'Success Rate by Odor');
            grid(obj.OdorAxes, 'on');
            hold(obj.OdorAxes, 'off');
        end

    

        % 데이터 업데이트 --------------------
        function updatePlotData(obj, globalTrialNum, groupNum, groupTrialNum, thisOdorNum, isGoOdor, correct, odorList, groupGoOdor)
            % updatePlotData:
            %   globalTrialNum: Global trial number (scalar)
            %   groupNum: Group number (scalar)
            %   groupTrialNum: Trial number within the group (scalar)
            %   thisOdorNum: Odor value assigned to this trial (scalar)
            %   isGoOdor: Flag indicating if the odor is a Go odor (1 for Go, 0 for No-Go)
            %   correct: Trial result (1 for correct, 0 for incorrect)
            %   odorList: The complete, updated odor list (array)
            %
            % The index for updating PlotData is determined by globalTrialNum.
            idx = globalTrialNum;


            if groupNum == 0
                % For WithoutOdor mode, if odorList is empty, initialize it with a default length.
                if isempty(odorList) || all(odorList == 0)
                    defaultLength = max(globalTrialNum, 40);
                    odorList = zeros(defaultLength, 1);
                end
                groupGoOdor = 0;  % WithoutOdor : no Go odor, set to 0.
            end


            if ~isfield(obj.PlotData, 'globalTrials')
                obj.PlotData.globalTrials = [];
            end
            if ~isfield(obj.PlotData, 'groups')
                obj.PlotData.groups = [];
            end
            if ~isfield(obj.PlotData, 'groupTrials')
                obj.PlotData.groupTrials = [];
            end
            if ~isfield(obj.PlotData, 'thisOdors')
                obj.PlotData.thisOdors = [];
            end
            if ~isfield(obj.PlotData, 'isGoOdors')
                obj.PlotData.isGoOdors = [];
            end
            if ~isfield(obj.PlotData, 'corrects')
                obj.PlotData.corrects = [];
            end
            if ~isfield(obj.PlotData, 'odorList')
                obj.PlotData.odorList = [];
            end

            % Expand arrays to index idx if needed
            if length(obj.PlotData.globalTrials) < idx
                obj.PlotData.globalTrials(idx) = 0;
            end
            if length(obj.PlotData.groups) < idx
                obj.PlotData.groups(idx) = 0;
            end
            if length(obj.PlotData.groupTrials) < idx
                obj.PlotData.groupTrials(idx) = 0;
            end
            if length(obj.PlotData.thisOdors) < idx
                obj.PlotData.thisOdors(idx) = 0;
            end
            if length(obj.PlotData.isGoOdors) < idx
                obj.PlotData.isGoOdors(idx) = 0;
            end
            if length(obj.PlotData.corrects) < idx
                obj.PlotData.corrects(idx) = 0;
            end

            % save the values at index idx
            obj.PlotData.globalTrials(idx) = globalTrialNum;
            obj.PlotData.groups(idx) = groupNum;
            obj.PlotData.groupTrials(idx) = groupTrialNum;
            obj.PlotData.thisOdors(idx) = thisOdorNum;
            obj.PlotData.isGoOdors(idx) = isGoOdor;
            obj.PlotData.corrects(idx) = correct;

            % Update the entire odorList and groupGoOdor fields
            obj.PlotData.odorList = odorList;
            obj.PlotData.groupGoOdor=groupGoOdor;

            % update all plots
            obj.updatePlots();
        end

    end

    methods (Access=private)
        % -------------------- Sniff Plot --------------------
        function openSniffFig(obj)
            if isempty(obj.SniffFig) || ~isvalid(obj.SniffFig)
                obj.SniffFig = figure('Name', 'Sniff Plot', 'NumberTitle', 'off', ...
                                      'Position', [1200, 500, 400, 300]);
                obj.SniffAxes = axes('Parent', obj.SniffFig);
                hold(obj.SniffAxes, 'on');
                obj.OldLine = plot(obj.SniffAxes, nan, nan, 'b-', 'LineWidth', 1.5);
                obj.NewLine = plot(obj.SniffAxes, nan, nan, 'r-', 'LineWidth', 1.5);
                title(obj.SniffAxes, 'Sniff Data (Current Trial)');
                xlabel(obj.SniffAxes, 'Time (ms)');
                ylabel(obj.SniffAxes, 'Signal');
                grid(obj.SniffAxes, 'on');
                xlim(obj.SniffAxes, [0, 7500]);
            end
        end

        function closeSniffFig(obj)
            if ~isempty(obj.SniffFig) && isvalid(obj.SniffFig)
                close(obj.SniffFig);
            end
            obj.SniffFig = [];
            obj.SniffAxes = [];
            obj.OldLine = [];
            obj.NewLine = [];
        end

        function drawSniff(obj)
            try
                if isempty(obj.SniffAxes) || ~isvalid(obj.SniffAxes)
                    return;
                end
                dsFactor = 5;
                if length(obj.SniffData) < dsFactor
                    return;
                end

                dsData = downsample(obj.SniffData, dsFactor);
                xData = (0:length(dsData)-1)';
                cutInterval = 500;
                maxX = xData(end);
                oldMask = (xData < maxX - cutInterval);
                newMask = ~oldMask;
                set(obj.OldLine, 'XData', xData(oldMask), 'YData', dsData(oldMask));
                set(obj.NewLine, 'XData', xData(newMask), 'YData', dsData(newMask));

                xlim(obj.SniffAxes, [0, 7500]);
                drawnow limitrate;
            catch ME
                warning('[PlotManager] drawSniff() failed: %s', ME.message);
            end
        end

        function closeMainFig(obj)
            if ~isempty(obj.MainFig) && isvalid(obj.MainFig)
                close(obj.MainFig);
            end
            obj.MainFig = [];
            obj.RawDataAxes = [];
            obj.SuccessRateAxes = [];
            obj.GoNoGoAxes = [];
            obj.OdorAxes = [];
        end
    end
end
