% moving vs. static
clear all
close all
clc
%%
debugTrigger = 0;
display = 1; % 1-AD % 2-laptop % 3-NY
addpath(genpath('HelperToolbox'));
filename = get_info('motion');
%% Setup parameters and viewing geometry
skipSync = 1; % skip Sync to deal with sync issues (should be for debugging only)
VP = setup_display(skipSync, display ,debugTrigger);
priorityLevel=MaxPriority(VP.window);
Priority(priorityLevel);
kb = SetupKeyboard();
[VP, pa] = setup_param_motion(VP);
[VP, kb] = wait_trigger(display,kb,VP,pa);
%% Exp start
dontClear = 0; % don't clear screen flip 
OnGoing = 1; % continue running the experiment if OnGoing == 1
pa.expStart = GetSecs; % start time for the experiment 
whichLoc = 0; % which motion localizer to run 
whichColor = 1; % which fixation color
taskLastChange = pa.expStart;  % how much time has passed since the last fixation change
whichFrame = 1; % start with frame 1
while OnGoing == 1
    for block = 1:pa.nRepBlock

        startTime = GetSecs; % time the block starts
        
        if mod(block,2) ~= 0 % if motion block
            whichLoc = whichLoc + 1; % go to the next motion type
            if whichLoc == 5 % if 5th go back to 1st
                whichLoc = 1;
            end
            if whichLoc ==1 % if 1st initiate dotMat
                dotMat = zeros(pa.nDots,pa.blockDuration*120,2);
            end
        end
        
        pa.theta = (2*pi .* rand(1,pa.nDots))-2*pi;
        pa.r = sort((((pa.rmax - pa.rmin) .* (rand(1,pa.nDots).^(1/2))) + pa.rmin));
        whichFrameInBlock = 1;
        while GetSecs-startTime < pa.blockDuration
            
            if mod(block,2) ~= 0
                
                if pa.dotdies == 1                  
                        % check who died
                        pa.lifetime = pa.lifetime + 1/VP.frameRate;
                        dotsOut = pa.lifetime >= pa.totalLife;
                        pa.lifetime(dotsOut) = 0;
                        % update with new dots                      
                        pa.r(dotsOut) = (pa.rmax - pa.rmin) .* (rand(1,sum(dotsOut)).^(1/2)) + pa.rmin;                        
                        pa.theta(dotsOut) = (2*pi .* rand(1,sum(dotsOut)))-2*pi;                     
                end
                
                if whichLoc == 1  % out                 
                    % move dots based on time past and check which dots is out
                    pa.r = pa.r + pa.pps / VP.frameRate * pa.r.^(1/2)./max(pa.r.^(1/2));
                    dotsOut = pa.r >= pa.rmax;
                    % update with new dots
                    pa.r(dotsOut) = (pa.rmax - pa.rmin) .* (rand(1,sum(dotsOut)).^(1/2)) + pa.rmin;
                    pa.theta(dotsOut) = (2*pi .* rand(1,sum(dotsOut)))-2*pi;
                    % save the dot coordinates to play it back for inward
                    dotMat(:,min([whichFrameInBlock size(dotMat,2)]),1) = pa.r';
                    dotMat(:,min([whichFrameInBlock size(dotMat,2)]),2) = pa.theta'; 

                elseif whichLoc == 2 % in                     
                    pa.r = dotMat(:,max([1 size(dotMat,2)-whichFrameInBlock+1]),1)';
                    pa.theta = dotMat(:,max([1 size(dotMat,2)-whichFrameInBlock+1]),2)';
                  
                elseif whichLoc == 3 % CW 
                    pa.theta = pa.theta + pa.thetaspeed * pa.r.^(1/8)./max(pa.r.^(1/8));
                elseif whichLoc == 4 % CCW 
                    pa.theta = pa.theta - pa.thetaspeed * pa.r.^(1/8)./max(pa.r.^(1/8));
                end
                                
                [x y] = pol2cart(pa.theta, pa.r);
                
            else % static
                
                x = x;
                y = y;
                
            end
                    
            % change the fixation color at a random time
            if GetSecs-taskLastChange > (3+rand(1)*10)
                whichColor = whichColor+1;
                taskLastChange = GetSecs;
            else                
            end
            
            Screen('DrawDots',VP.window, [x+VP.Rect(3)/2;y+VP.Rect(4)/2], pa.dotDiameter, pa.dotColor, [], 2);
            Screen('DrawTexture', VP.window, VP.bg);
            Screen('DrawDots',VP.window, pa.fixationDot, pa.dotDiameter*2, [VP.gray VP.gray VP.gray], [], 2);
            Screen('DrawLines', VP.window, pa.fixationCross, 2, pa.fixationColor(iseven(whichColor)+1,:), [VP.Rect(3)/2, VP.Rect(4)/2]);
            
            VP.vbl = Screen('Flip', VP.window, [] , dontClear);
            whichFrameInBlock = whichFrameInBlock + 1; % go to the next frame for this block
            whichFrame = whichFrame + 1; % go to the next frame for the whole exp
            
            % check button, record response, check whether to stop the exp
            [pa, kb, OnGoing] = check_resp(whichFrame,pa,debugTrigger,kb,OnGoing);
            if OnGoing == 0
                break
            end
            
        end
    end
    
    if OnGoing == 0
        break
    end
    %% finishing up
    Screen('DrawTexture', VP.window, VP.bg);
    Screen('DrawDots',VP.window, pa.fixationDot, pa.dotDiameter*2, [VP.gray VP.gray VP.gray], [], 2);
    Screen('DrawLines', VP.window, pa.fixationCross, 2, pa.fixationColor(iseven(whichColor)+1,:), [VP.Rect(3)/2, VP.Rect(4)/2]);
    Screen('Flip', VP.window, [] , dontClear);
    
    % blank screen at the end
    while (GetSecs-pa.expStart) < pa.totalTime
    end
    OnGoing = 0;
end
finish_up
