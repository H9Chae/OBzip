classdef GroupData < handle
    % GROUPDATA
    % This class is used to easily share and update data across different files
    % using handles, ensuring consistency across multiple components.
    %
    % Properties:
    % - enabled: Indicates whether the stimulation group is active.
    % - goOdor: "Go" odor for the trials.
    % - noGoList: List of "No-Go" odors.
    % - nTrials: Total number of trials for the group.
    % - odorList: Stores the list of odors (initialized as empty).
    % - currentTrial: Keeps track of the current trial number.


    properties
        enabled logical
        goOdor double
        noGoList double
        nTrials double
        odorList double
        currentTrial double
    end

    methods
        function obj = GroupData(enabled, goOdor, noGoList, nTrials)
            obj.enabled = enabled;
            obj.goOdor = goOdor;
            obj.noGoList = noGoList;
            obj.nTrials = nTrials;
            obj.odorList = [];
            obj.currentTrial = 1;
        end
    end
end
