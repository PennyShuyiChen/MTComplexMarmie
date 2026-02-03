function [VP, pa] = run_cd_demo

debugTrigger = 0;
PsychDefaultSetup(2);
display = 2; % 1-AD % 2-laptop % 3-NY
whichLoc = 'fst';
addpath(genpath('HelperToolbox'));
addpath(genpath('demo'));
filename = get_info(whichLoc);
%% Setup parameters and viewing geometry
global GL; % GL data structure needed for all OpenGL demos

skipSync = 0; % skip Sync to deal with sync issues (should be for debugging only)
VP = setup_display_cd_demo(skipSync, display);
if VP.stereoMode == 8 && display ~=2
    Datapixx('SetPropixxDlpSequenceProgram',1); % 1 is for RB3D mode, 3 for setting up to 480Hz, 5 for 1440Hz
    Datapixx('RegWr');
    Datapixx('SetPropixx3DCrosstalkLR', 0); % minimize the crosstalk
    Datapixx('SetPropixx3DCrosstalkRL', 0); % minimize the crosstalk
end

priorityLevel=MaxPriority(VP.window);
Priority(priorityLevel);

[VP, pa] = setup_param_cd_demo(VP);

kb = SetupKeyboard();
pa.trialNumber = 0;
fn = 1; %Frame 1
dontClear = 0;

kb = SetupKeyboard();
VP = MakeTextures(pa,VP);
VP.debugTrigger = debugTrigger;
%% Generate new dot matrices for quick drawing rather than doing the calculations between frames

Screen('SelectStereoDrawbuffer', VP.window, 0);
Screen('DrawText', VP.window, 'Preparing Experiment...L',VP.Rect(3)/2-130,VP.Rect(4)/2);
Screen('SelectStereoDrawbuffer', VP.window, 1);
Screen('DrawText', VP.window, 'Preparing Experiment...R',VP.Rect(3)/2-130,VP.Rect(4)/2);
VP.vbl = Screen('Flip', VP.window, [], dontClear);

create_stim_cd(VP,pa,whichLoc);
load('DotBank.mat')
pa.current_stimulus = dotMatrix.(char(whichLoc));

StateID = 0;
OnGoing = 1;
skip = 0;
GetSecs; KbCheck;
pa.expStart = GetSecs; % start time for the experiment
whichFn = 1;
frameCount = 0;
%% Experiment Starts
while ~kb.keyCode(kb.escKey) && OnGoing

    %% States control the experimental flow (e.g., inter trial interval, stimulus, response periods)
    switch StateID
        case 0
            % waiting for trigger
            [VP, kb] = wait_trigger(display,kb,VP,pa);

            fn = 1;
            StateID = 1; % send to fixation point
            tic
        case 1 % Begin drawing stimulus


            colors = pa.current_stimulus(:,5:7,fn);
            for view = 0:1 %VP.stereoViews
                Screen('SelectStereoDrawbuffer', VP.window, view);
                pa.dotPosition = [pa.current_stimulus(:,view+1,fn), pa.current_stimulus(:,3,fn)].*VP.pixelsPerMm;
                Screen('DrawDots',VP.window, pa.dotPosition', pa.current_stimulus(:,4,fn), colors', [VP.Rect(3)/2, VP.Rect(4)/2], 2);
                Screen('DrawTexture', VP.window, VP.bg);

                if pa.timeStamps(whichFn,3) == 1
                    Screen('DrawText', VP.window,'o',VP.Rect(3)./2+VP.centerX-7.1,VP.Rect(4)/2-7,repelem(VP.black,1,3));
                else
                    Screen('DrawText', VP.window,'+',VP.Rect(3)./2+VP.centerX-7.1,VP.Rect(4)/2-7,repelem(VP.black,1,3));
                end

            end
            %%

            VP.vbl = Screen('Flip', VP.window, [], dontClear); % Draw frame

            % after every frame, calculate how much time has passed since the first frame
            % and calculate which frame should next frame be (if it needs to catch up)
            if fn == 1 && skip == 0 % get time of very first frame and use this as an absolute reference
                pa.firstFrame = VP.vbl;
                skip = 1;
                pa.timeStamps(whichFn,1) = GetSecs - pa.firstFrame; % time so far


            else

                pa.timeStamps(whichFn,1) = GetSecs - pa.firstFrame;
                fn = round(pa.timeStamps(whichFn,1)/(1/VP.frameRate)); % which frame should it be now


            end
            whichFn = whichFn +1; %goes to next frame


            % end experiment if time so far is longer than what it's supposed to be
            if (pa.timeStamps(whichFn,1)>=size(pa.current_stimulus,3)*(1/pa.numFlips))||fn>=size(pa.current_stimulus,3)
                timenow = GetSecs;
                while GetSecs-timenow < pa.endDur
                end
                toc
                Screen('Flip', VP.window, [], dontClear);
                OnGoing = 0; % End experiment
                break;
            end


    end

    % record response

    [pa, kb, OnGoing] = check_resp(whichFn,pa,VP.debugTrigger,kb,OnGoing);


end

%% Clean up
save(filename,'pa','VP');

RestrictKeysForKbCheck([]); % Reenable all keys for KbCheck:
ListenChar; % Start listening to GUI keystrokes again
ShowCursor;
clear moglmorpher;
Screen('CloseAll');%sca;
clear moglmorpher;
Priority(0);
if VP.stereoMode == 8 && display ~=2
    Datapixx('SetPropixxDlpSequenceProgram',0);
    Datapixx('RegWrRd');
end
Datapixx('Close');
end

