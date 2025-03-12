classdef ExperimentParams < handle
    properties
        filePath = "C:\temp"
        mouseID = "M001"
        notes = ""
        trialToTrialTime = 10  % sec
        rewardDuration = 5   % ms
        odorDuration = 1   % sec
        lickLatency = 100 % ms
        rewardWindow = 100 % ms
        goOdorFreq = 50  % %
        currentMode = 0   % 0=Std,1=Early
        detectionMode = "w/ Latency"
        rewardPort = 0   % 0=PortA,1=PortB
        lickMode = "Single Port Lick"
        sniffEnable = true
        sniffRate = 5   % kHz
        lickEnable = true
        lickRate = 1   % kHz
        rewardMode = "Always Reward"
        rewardOption = "Reward w/ Odor"  % or 'Reward w/o Odor'
        noOdorPort = "A"
        noOdorTrialTime = 5  % sec
        noOdorTrials = 5
        rewardWithOdorTrialTime = 10
        rewardWithOdorTrials = 10

        odorNames = { 'AAA', 'BBB', 'CCC', 'DDD', 'EEE', ...
                      'FFF', 'GGG', 'HHH', 'III', 'JJJ' };

    end

    methods
        function paramStruct = convertParamsToStruct(obj)
            paramStruct = struct();
            propNames = properties(obj);
            for i = 1:numel(propNames)
                paramStruct.(propNames{i}) = obj.(propNames{i});
            end
        end
    end
end
