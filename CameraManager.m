classdef CameraManager < handle
    % CAMERAMANAGER
    % Manages the USB camera preview (On/Off and live view).
    % Important:
    % -Select the correct camera index from webcamlist() if multiple cameras are available.
    % -Adjust the resolution setting as needed.

    properties
        CamObj
        CamFig
        ImageHandle         % Handle for displaying the image
        IsActive logical = false            % Indicates whether the camera preview is active
    end

    methods
        
        function startCamera(obj)
            try
                camList = webcamlist;   % Get list of available webcams
                if isempty(camList)
                    error('No webcam found.');
                end

                % Select the appropriate camera index from the available list.
                % Set camera resolution. Modify if a different resolution is needed.
                obj.CamObj = webcam(camList{2});
                obj.CamObj.Resolution = '640x480';

                % Create a figure for the camera preview with resizing enabled.
                obj.CamFig = figure('Name','Camera', 'NumberTitle','off', ...
                    'MenuBar','none', 'ToolBar','none', 'Resize','on', ...
                    'Position',[1200, 100, 512, 384], ...
                    'ResizeFcn', @(src, event) obj.adjustCameraAxes(src));
                datacursormode(obj.CamFig, 'off');         % Disable data cursor mode
                ax = axes('Parent', obj.CamFig);
                disableDefaultInteractivity(ax);          % Disable default interactivity for axes
                frame = snapshot(obj.CamObj);
                obj.ImageHandle = imshow(frame, 'Parent', ax);
                preview(obj.CamObj, obj.ImageHandle);
                obj.IsActive = true;
                disp('[CameraManager] Started camera preview');
            catch ME
                warning('[CameraManager] startCamera failed: %s', ME.message);
            end
        end

        function adjustCameraAxes(obj, figHandle)
            %  Adjusts the camera preview axes to occupy the entire figure window.
            if ~isempty(obj.CamFig) && isvalid(obj.CamFig)
                ax = get(obj.ImageHandle, 'Parent');
                set(ax, 'Units', 'normalized', 'Position', [0 0 1 1]);
            end
        end

        function stopCamera(obj)
            if obj.IsActive
                closePreview(obj.CamObj);
                if isvalid(obj.CamFig)
                    close(obj.CamFig);
                end
                clear obj.CamObj;
                obj.CamObj = [];
                obj.CamFig = [];
                obj.IsActive = false;
                disp('[CameraManager] Stopped camera');
            end
        end

        function delete(obj)
            obj.stopCamera();
        end
    end
end
