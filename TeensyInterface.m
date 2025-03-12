classdef TeensyInterface < handle
    % 2/26/2025 BytesAvailableFcnMode added
    % TEENSYINTERFACE
    % - Manages serial port connection, parameter packet transmission, and data parsing.
    % - When events occur, calls ParentController.onEventPacket(...), onAnalogPacket(...)

    properties
        PortName (1,:) char % serial port name
        BaudRate (1,1) double
        SerialObj
        IsConnected logical = false

        ParentController MouseBehaviorController
    end

    properties (Access = private)
        accumBuf uint8 = uint8([]);  % reference to the parent controller
    end

    methods
        function obj = TeensyInterface(port,baud,controller)
            if nargin<1, port='COM8'; end
            if nargin<2, baud=2000000; end
            obj.PortName = port;
            obj.BaudRate = baud;
            obj.ParentController = controller;
            obj.connectToTeensy();
        end

        function delete(obj)
            obj.disconnect();
        end

        function connectToTeensy(obj)
            try
                obj.SerialObj = serialport(obj.PortName, obj.BaudRate, "Timeout",5);
                configureTerminator(obj.SerialObj,"CR/LF");
                flush(obj.SerialObj);
                pause(2);

                % Essential: Set up the BytesAvailableFcn callback 
                configureCallback(obj.SerialObj, "byte", 25, @(src, event) obj.parseDataCallback(src, event));

                obj.IsConnected = true;
                fprintf('[TeensyInterface] Connected to %s @ %d\n', obj.PortName, obj.BaudRate);
            catch ME
                warning('Failed to connect Teensy: %s', ME.message);
            end
        end

        function disconnect(obj)
            if ~isempty(obj.SerialObj) && isvalid(obj.SerialObj)
                clear obj.SerialObj;
            end
            obj.IsConnected = false;
        end

        function sendTrialParameters(obj)
            if ~obj.IsConnected
                return;
            end
            pc = obj.ParentController;

            % Parameter Encoding
            % Original code computes byte1 = modeBit + detectionMode + etc.
            MODE_CONTROL = 0;
            MODE_EARLY   = 1;
            if pc.currentMode==0
                mode_bit = MODE_CONTROL;
            else
                mode_bit = MODE_EARLY;
            end

            detection_mode = 0; % "with latency" by default
            if strcmp(pc.params.detectionMode,'w/o Latency')
                detection_mode = 1;
            end

            % rewardOption, rewardMethod 등도 earlyParams에 따라
            reward_option_bit=0; % 0=w/odor,1=w/o odor
            reward_method=0;     % 0=always,1=condNoLat,2=standard
            if pc.currentMode==1
                if strcmp(pc.params.rewardOption,'Reward w/o Odor')
                    reward_option_bit=1;
                end
                switch pc.params.rewardMode
                    case 'Always Reward'
                        reward_method=0;
                    case 'Conditional No Latency'
                        reward_method=1;
                    case 'Standard Conditional'
                        reward_method=2;
                end
            end

            byte1 = bitor(uint16(mode_bit), bitshift(uint16(detection_mode),1));
            byte1 = bitor(byte1, bitshift(uint16(reward_option_bit),3));
            byte1 = bitor(byte1, bitshift(uint16(reward_method),4));

            byte2 = uint16(pc.params.rewardDuration);
            byte3 = uint16(pc.params.odorDuration*1000);
            byte4 = uint16(pc.params.lickLatency);
            byte5 = uint16(pc.params.rewardWindow);

            currentOdor = 0; % default
            if isfield(pc,'currentOdor')
                currentOdor = pc.currentOdor;
            end
            byte6 = uint16(currentOdor);

            byte7 = uint16(strcmp(pc.params.lickMode,'Dual Port Lick'));
            byte8 = uint16(pc.params.sniffEnable);
            byte9 = uint16(pc.params.sniffRate);
            byte10= uint16(pc.params.lickEnable);
            byte11= uint16(pc.params.lickRate);
            byte12= uint16(pc.params.rewardPort);

            byte13=0; byte14=0;
            if pc.currentMode==1
                if strcmp(pc.params.rewardOption,'Reward w/o Odor')
                    byte13 = uint16(pc.params.noOdorTrialTime);
                    byte14 = uint16(pc.params.noOdorTrials);
                else
                    byte13 = uint16(pc.params.rewardWithOdorTrialTime);
                    byte14 = uint16(pc.params.rewardWithOdorTrials);
                end
            end

            manualA = uint16(pc.manualRewardA);
            manualB = uint16(pc.manualRewardB);

            byte17=0; byte18=0;

            dataMatrix = [byte1, byte2, byte3, byte4, byte5, byte6, byte7, byte8,...
                byte9, byte10, byte11, byte12, byte13, byte14, manualA, manualB, byte17, byte18];
            dataBytes = typecast(dataMatrix,'uint8');
            startByte = uint8(0xAA);
            checksum = uint8(mod(sum(dataBytes),256));
            endByte  = uint8(0x55);

            finalPacket = [startByte, dataBytes, checksum, endByte];
            write(obj.SerialObj, finalPacket, 'uint8');
            fprintf('[TeensyInterface] Sent: ');
            fprintf('%02X ', finalPacket);
            fprintf('\n');
        end

        function parseDataCallback(obj, src, event)
            % Callback for BytesAvailableFcn: automatically executed when
            % the specified number of bytes have been received.
            nBytes = src.NumBytesAvailable;
            if nBytes <= 0
                return;
            end
            newData = read(src, nBytes, 'uint8');
            parseData(obj, newData);
        end


        % function pollTeensyData(obj)
        %     % TimerFcn에서 주기적으로 호출
        %     if ~obj.IsConnected || isempty(obj.SerialObj) || ~isvalid(obj.SerialObj)
        %         return;
        %     end
        %     nBytes = obj.SerialObj.NumBytesAvailable;
        %     if nBytes<=0
        %         return;
        %     end
        %     newData = read(obj.SerialObj, nBytes, 'uint8');
        %     parseData(obj, newData);
        % end

        function flushBuffer(obj)
            % clear the accumBuf
            obj.accumBuf = uint8([]);
            disp('[TeensyInterface] accumBuf flushed.');
        end
    end

    
    
    
    %% Internal Parsing Logic
    
    methods (Access=private)


        function parseData(obj, data)

            persistent accumBuf;
            if isempty(accumBuf)
                accumBuf = uint8([]);
            end

            accumBuf = [accumBuf data];


            % [255,255,255,255,255,255,255, pktType, ... ]
            % opcode=1..등등
            idx = 1;
            n = length(accumBuf);
            while idx <= n
                if accumBuf(idx)==255
                    %  Check for header: 7 bytes of 255
                    if (n-idx+1)<9
                        return;
                    end
                    if all(accumBuf(idx:idx+6)==255)
                        pktType = accumBuf(idx+7);
                        if pktType==0
                            expectedLen=25;
                        else
                            expectedLen=525; % for sniff packets
                        end
                        if (n-idx+1)<expectedLen
                            return; % not enough data yet
                        end
                        packet = accumBuf(idx:idx+expectedLen-1);
                        idx = idx + expectedLen;

                        % Check endByte; here we check if the second to last byte equals 0x5A
                        if packet(end-1)==0x5A
                            if pktType==0
                                parseEventPacket(obj, packet);
                            else
                                parseAnalogPacket(obj, packet);
                            end
                        else
                            % mismatch
                        end
                    else
                        idx = idx+1;
                    end
                else
                    idx = idx+1;
                end
            end

            if idx > 1
                accumBuf = accumBuf(idx:end);
            end
        end

        function parseEventPacket(obj, packet)
            % packet(1:7)=255, packet(8)=pktType=0, ...
            % dataForChecksum= packet(8:endBytePos-2)
            opCode = packet(9);   % 9th: opcode
            timestampOn = typecast(uint8(packet(10:13)),'uint32');
            durationVal = typecast(uint8(packet(14:17)),'uint32');
            if ~isempty(obj.ParentController)
                obj.ParentController.onEventPacket(opCode, double(timestampOn), double(durationVal));
            end
        end

        function parseAnalogPacket(obj, packet)
            % pktType=1 => sniff(5k)
            pktType = packet(8); % 1 or 2 or 3
            % sniff data= 500 bytes(16bit=250samples?), etc.
            % For example, assume sniff data consists of 500 bytes (e.g., 250 samples of 16-bit data)
            samples16 = packet(9:9+500-1);
            samples = typecast(uint8(samples16),'uint16');
            timestamp = typecast(uint8(packet(509:512)), 'uint32');
            if ~isempty(obj.ParentController)
                obj.ParentController.onAnalogPacket(pktType, double(timestamp), double(samples));
            end
        end

    end
end
